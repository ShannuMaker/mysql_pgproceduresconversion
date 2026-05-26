# procedure_migrator.py
import re
from parameter_extractor import extract_parameters
from body_extractor import extract_body, extract_declares, extract_exceptions
from sql_transpiler import convert_sql
from rule_engine import apply_rules
from refcursor_detector import convert_to_refcursor
from block_normalizer import normalize_blocks
from handler_converter import convert_handlers
from sqllines import run_sqlines
from exception import expection_handling


class ProcedureMigrator:

    def __init__(self, conn):
        self.conn = conn
        self.cursor = conn.cursor()

    def get_procedure_list(self):
        q = """
        SELECT ROUTINE_NAME
        FROM information_schema.routines
        WHERE ROUTINE_TYPE='PROCEDURE'
        AND ROUTINE_SCHEMA = 'civixo_dump'  ORDER BY CREATED 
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
        # Convert CONCAT(a,b,c) -> a || b || c (simple)
        def repl(m):
            inner = m.group(1)
            parts = [p.strip() for p in re.split(r'\s*,\s*', inner)]
            return ' || '.join(parts)
        return re.sub(r'CONCAT\s*\(\s*(.*?)\s*\)', repl, sql, flags=re.IGNORECASE | re.DOTALL)

    @staticmethod
    def _fix_limit(sql: str) -> str:
        # Convert LIMIT offset,count -> LIMIT count OFFSET offset
        sql = re.sub(r'LIMIT\s+(\w+)\s*,\s*(\w+)', r'LIMIT \2 OFFSET \1', sql, flags=re.IGNORECASE)
        return sql

    @staticmethod
    def _cleanup_flow_and_punctuation(sql: str) -> str:
        # ELSE IF -> ELSIF, remove duplicate semicolons and stray spacing
        sql = re.sub(r'\bELSE\s+IF\b', 'ELSIF', sql, flags=re.IGNORECASE)
        sql = re.sub(r';\s*;', ';', sql)
        # normalize END IF duplicates
        sql = re.sub(r'END\s+IF\s*;\s*;', 'END IF;', sql, flags=re.I)
        return sql

    # -------------------------
    # Identifier helpers
    # -------------------------
    @staticmethod
    def _unquote_identifier(token: str) -> str:
        token = token.strip()
        if token.startswith('"') and token.endswith('"'):
            return token[1:-1]
        return token

    @staticmethod
    def _normalize_param(param_text: str) -> str:
        """
        Normalize a single parameter string:
          - preserve IN/OUT/INOUT
          - remove double-quotes around param name
        """
        p = param_text.strip()
        p = re.sub(r'^\bIN\s+OUT\b', 'INOUT', p, flags=re.I)
        m = re.match(r'^(?:(INOUT|IN|OUT)\s+)?("?[\w\d_]+"?|[\w\d_]+)\s*(.*)$', p, flags=re.I)
        if not m:
            return p
        direction = (m.group(1) or "").upper()
        name = m.group(2)
        rest = m.group(3).strip()
        name_unq = ProcedureMigrator._unquote_identifier(name)
        parts = []
        if direction:
            parts.append(direction)
        parts.append(name_unq)
        if rest:
            parts.append(rest)
        return " ".join(parts)

    @staticmethod
    def _unquote_declared_vars_in_body(body: str, declares: list) -> str:
        """
        Replace occurrences of "VarName" with VarName for declared variables.
        """
        var_names = []
        for d in declares:
            m = re.match(r'("?[\w\d_]+"?|[\w\d_]+)', d.strip())
            if m:
                vn = m.group(1)
                vn_unq = ProcedureMigrator._unquote_identifier(vn)
                var_names.append(vn_unq)
        for vn in var_names:
            # Replace quoted occurrences "Var" with Var
            body = re.sub(rf'\"{re.escape(vn)}\"', vn, body)
        return body

    # -------------------------
    # Main conversion pipeline
    # -------------------------
    def mysql_to_postgres(self, ddl: str,name: str) -> str:
        """
        Convert a single MySQL stored-procedure DDL to PostgreSQL PL/pgSQL.
        """
        try:
            # 1) run SQLines
            ddl_after_sqlines = run_sqlines(ddl)
            print('sqllines ddl: ')
            print(ddl_after_sqlines)

            ddl_after_sqlines= expection_handling(ddl_after_sqlines,name)
            print('after expection_handling:')
            print(ddl_after_sqlines)

            # 2) proc name extraction (supports quoted names)
            m = re.search(r'CREATE\s+(?:OR\s+REPLACE\s+)?PROCEDURE\s+"?([A-Za-z0-9_]+)"?', ddl_after_sqlines, re.I)
            if not m:
                raise ValueError("Procedure name not found in SQL (first 200 chars):\n" + ddl_after_sqlines[:200])
            name = m.group(1)

            # 3) parameters (robust extractor)
            params = extract_parameters(ddl_after_sqlines) or []
            # normalize param strings (remove quoting around param names)
            params = [self._normalize_param(p) for p in params]

            # 4) extract body & declarations (body_extractor handles removing DECLAREs)
            body = extract_body(ddl_after_sqlines)
            declares, body = extract_declares(body)

            # 5) normalize blocks
            body = normalize_blocks(body)

            # 6) detect/convert refcursor patterns (merge cursor params if any)
            try:
                cursor_params, body = convert_to_refcursor(body)
            except Exception:
                cursor_params = []
            # normalize cursor params and merge without duplicates
            cursor_params = [self._normalize_param(cp) for cp in (cursor_params or [])]
            all_params = []
            for p in (params + cursor_params):
                if p not in all_params:
                    all_params.append(p)

            # 7) convert handlers: expects convert_handlers -> (body_without_handlers, exception_body_or_None)
            try:
                handler_result = convert_handlers(body)
                #print('handler_result:')
                #print(handler_result)
                if isinstance(handler_result, tuple):
                    body, handler_exception = handler_result[0], handler_result[1]
                    #print('body:')
                    #print(body)
                    #print('handler_exception:')
                    #print(handler_exception)
                else:
                    # backward-compatible: single-string return
                    body = handler_result
                    handler_exception = None
            except Exception:
                handler_exception = None

            # 8) extract any existing PL/pgSQL EXCEPTION blocks (if present)
            try:
                body, extracted_exception = extract_exceptions(body)
            except Exception:
                extracted_exception = None

            # 9) convert SQL dialect (sqlglot)
            body = convert_sql(body)

            # 10) small targeted fixes
            body = self._fix_mysql_functions(body)
            body = self._fix_concat(body)
            body = self._fix_limit(body)
            body = self._cleanup_flow_and_punctuation(body)

            # 11) unquote declared variables in body so they match DECLAREs
            body = self._unquote_declared_vars_in_body(body, declares)

            # 12) apply custom rules
            body = apply_rules(body)

            # 13) build DECLARE section (ensure v_err_msg if we will have an EXCEPTION block)
            declare_block = "\n".join(declares).strip()
            need_v_err = any([handler_exception, extracted_exception])
            # if v_err_msg not in declares and needed, add it
            if need_v_err and 'v_err_msg' not in re.sub(r'\s+', ' ', declare_block):
                if declare_block:
                    declare_block = declare_block + "\n" + "v_err_msg TEXT;"
                else:
                    declare_block = "v_err_msg TEXT;"

            declare_section = f"DECLARE\n{declare_block}" if declare_block else ""

            # 14) build combined exception section (handler_exception has priority, then extracted_exception)
            exception_parts = []
            if handler_exception:
                exception_parts.append(handler_exception.strip())
            if extracted_exception:
                exception_parts.append(extracted_exception.strip())
            exception_section = ""
            if exception_parts:
                combined = "\n\n-- converted MySQL handlers/exceptions start\n" + "\n\n".join(exception_parts) + "\n-- converted MySQL handlers/exceptions end\n"
                # ensure v_err_msg is referenced consistently (handler converter already used v_err_msg)
                exception_section = f"""
EXCEPTION
WHEN OTHERS THEN
{combined}
"""

            # 15) Final param string
            param_str = ",\n".join(all_params)

            # 16) Assemble final PL/pgSQL procedure
            proc_sql = f"""
CREATE OR REPLACE PROCEDURE "{name}"(
{param_str}
)
LANGUAGE plpgsql
AS $$
{declare_section}
BEGIN
{body}
{exception_section if exception_section else ''}
END;
$$;
"""
            return ddl_after_sqlines

        except Exception as e:
            raise RuntimeError(f"Failed to convert procedure (error: {e})\n---source DDL start---\n{ddl[:1000]}\n---source DDL end---") from e

    def migrate(self):
        procedures = self.get_procedure_list()
        result = []
        for p in procedures:
            ddl = self.get_procedure_ddl(p)
            result.append(self.mysql_to_postgres(ddl,p))
        return "\n\n".join(result)
