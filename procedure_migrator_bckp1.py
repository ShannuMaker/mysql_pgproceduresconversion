import re
from parameter_extractor import extract_parameters
from body_extractor import extract_body, extract_declares
from body_extractor import extract_exceptions
from sql_transpiler import convert_sql
from rule_engine import apply_rules
from refcursor_detector import convert_to_refcursor
from block_normalizer import normalize_blocks
from handler_converter import convert_handlers
from sqllines import run_sqlines


class ProcedureMigrator:

    def __init__(self, conn):
        self.conn = conn
        self.cursor = conn.cursor()

    def get_procedure_list(self):
        q = """
        SELECT ROUTINE_NAME
        FROM information_schema.routines
        WHERE ROUTINE_TYPE='PROCEDURE'
        AND ROUTINE_SCHEMA = 'jmtk' AND DEFINER LIKE 'JMTK@%' ORDER BY CREATED limit 1
        """
        self.cursor.execute(q)
        return [x[0] for x in self.cursor.fetchall()]

    def get_procedure_ddl(self, name):
        # keep using SHOW CREATE PROCEDURE to fetch original MySQL DDL
        self.cursor.execute(f"SHOW CREATE PROCEDURE `{name}`")
        return self.cursor.fetchone()[2]

    # -------------------------
    # Small dialect-fix helpers
    # -------------------------
    @staticmethod
    def _fix_mysql_functions(sql: str) -> str:
        # Replace common MySQL functions with PostgreSQL equivalents
        # Keep these rules conservative to avoid accidental replacements inside strings
        replacements = [
            (r'\bIFNULL\s*\(', 'COALESCE('),
            (r'\bNOW\s*\(\s*\)', 'CURRENT_TIMESTAMP'),
            (r'\bCURDATE\s*\(\s*\)', 'CURRENT_DATE'),
            (r'\bRAND\s*\(\s*\)', 'RANDOM()'),
        ]
        for pat, rep in replacements:
            sql = re.sub(pat, rep, sql, flags=re.IGNORECASE)
        return sql

    @staticmethod
    def _fix_concat(sql: str) -> str:
        # Convert CONCAT(a,b,c) -> a || b || c  (simple, won't handle nested commas inside funcs)
        def repl(m):
            inner = m.group(1)
            parts = [p.strip() for p in re.split(r'\s*,\s*', inner)]
            return ' || '.join(parts)
        return re.sub(r'CONCAT\s*\(\s*(.*?)\s*\)', repl, sql, flags=re.IGNORECASE | re.DOTALL)

    @staticmethod
    def _fix_limit(sql: str) -> str:
        # Convert LIMIT offset,count (MySQL) -> LIMIT count OFFSET offset
        sql = re.sub(r'LIMIT\s+(\w+)\s*,\s*(\w+)', r'LIMIT \2 OFFSET \1', sql, flags=re.IGNORECASE)
        return sql

    # -------------------------
    # Main conversion pipeline
    # -------------------------
    def mysql_to_postgres(self, ddl: str) -> str:
        """
        Convert a single MySQL stored-procedure DDL to PostgreSQL PL/pgSQL.
        This function:
          - runs SQLines (expects SQLines configured to emit double-quotes for object/column names)
          - extracts proc name, parameters and body
          - normalizes blocks and refcursors
          - converts SQL with sqlglot (convert_sql)
          - applies small dialect fixes (IFNULL/CONCAT/LIMIT)
          - converts MySQL DECLARE HANDLER -> PL/pgSQL EXCEPTION via convert_handlers
          - returns a quoted-proc-name and properly formatted PL/pgSQL procedure
        """
        try:
            # Step 1: run SQLines (should produce quoted identifiers if sqllines is configured)
            ddl_after_sqlines = run_sqlines(ddl)
            print('sqllines ddl: ')
            print(ddl_after_sqlines)

            # Step 2: extract procedure name (supports quoted or unquoted names)
            m = re.search(r'CREATE\s+(?:OR\s+REPLACE\s+)?PROCEDURE\s+"?([A-Za-z0-9_]+)"?', ddl_after_sqlines, re.I)
            if not m:
                raise ValueError("Procedure name not found in SQL (first 200 chars):\n" + ddl_after_sqlines[:200])
            name = m.group(1)

            # Step 3: parameters and body extraction
            params = extract_parameters(ddl_after_sqlines) or []
            body = extract_body(ddl_after_sqlines)

            # Step 4: declarations (local variables) inside body
            declares, body = extract_declares(body)

            # Step 5: normalize control blocks (BEGIN/END / IF / LOOP)
            body = normalize_blocks(body)

            # Step 6: detect/convert refcursor patterns (returns cursor params and modified body)
            #cursor_params, body = convert_to_refcursor(body)

            # Step 7: extract explicit exception/handler declarations (if your extractor returns them)
            # Note: extract_exceptions should ideally return (exceptions, modified_body) — adapt if your signature differs
            try:
                exceptions, body = extract_exceptions(body)
            except Exception:
                # If extract_exceptions isn't implemented or fails, continue without extracted exceptions
                exceptions = None

            # Step 8: convert SQL dialect using sqlglot (converts many expressions)
            body = convert_sql(body)

            # Step 9: small-targeted fixes that sqlglot/sqlines may not cover
            body = self._fix_mysql_functions(body)
            body = self._fix_concat(body)
            body = self._fix_limit(body)

            # Step 10: convert MySQL DECLARE ... HANDLER blocks into PL/pgSQL EXCEPTION blocks
            # This should transform handler blocks inside the body. convert_handlers must be robust.
            body = convert_handlers(body)

            # Step 11: apply final rules from rule_engine (your existing transformation rules)
            body = apply_rules(body)

            # Step 12: finalize params and declarations
            #all_params = params + (cursor_params or [])
            all_params = params
            param_str = ",\n".join(all_params)

            declare_block = "\n".join(declares).strip()
            declare_section = f"DECLARE\n{declare_block}" if declare_block else ""

            # Step 13: if extract_exceptions returned something not handled by convert_handlers,
            # append a generic EXCEPTION block (best-effort). This preserves information.
            exception_section = ""
            if exceptions:
                # If exceptions is a list or string, coerce into a simple EXCEPTION block.
                if isinstance(exceptions, (list, tuple)):
                    exc_body = "\n".join(exceptions)
                else:
                    exc_body = str(exceptions)
                # Wrap into PL/pgSQL EXCEPTION WHEN OTHERS THEN ... (you may want to refine this)
                exception_section = f"""
EXCEPTION
WHEN OTHERS THEN
{exc_body}
"""

            # Build final PL/pgSQL procedure with quoted procedure name
            proc_sql = f"""
CREATE OR REPLACE PROCEDURE "{name}"(
{param_str}
)
LANGUAGE plpgsql
AS $$
{declare_section}
BEGIN
{body}
{exception_section if exception_section else ""}
END;
$$;
"""
            return proc_sql

        except Exception as e:
            # Re-raise with context to help debugging when processing many procs
            raise RuntimeError(f"Failed to convert procedure (error: {e})\n---source DDL start---\n{ddl[:1000]}\n---source DDL end---") from e

    def migrate(self):
        procedures = self.get_procedure_list()
        result = []
        for p in procedures:
            ddl = self.get_procedure_ddl(p)
            result.append(self.mysql_to_postgres(ddl))
        return "\n\n".join(result)
