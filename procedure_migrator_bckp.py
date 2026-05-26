import re
from parameter_extractor import extract_parameters
from body_extractor import extract_body,extract_declares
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

        self.cursor.execute(f"SHOW CREATE PROCEDURE `{name}`")

        return self.cursor.fetchone()[2]

    def mysql_to_postgres(self, ddl):

        # Step 1: run SQLines
        ddl = run_sqlines(ddl)
        print('sqllines ddl: ')
        print(ddl)

        #name = re.search(r"CREATE\s+PROCEDURE\s+(\w+)", ddl, re.I).group(1)

        match = re.search(r"CREATE\s+(?:OR\s+REPLACE\s+)?PROCEDURE\s+([A-Za-z0-9_]+)", ddl, re.I)

        if not match:
            raise ValueError("Procedure name not found in SQL:\n" + ddl[:200])

        name = match.group(1)

        params = extract_parameters(ddl)

        body = extract_body(ddl)

        declares, body = extract_declares(body)

        body = normalize_blocks(body)

        cursor_params, body = convert_to_refcursor(body)

        body = convert_sql(body)

        body = apply_rules(body)

        all_params = params + cursor_params

        param_str = ",\n".join(all_params)

        declare_block = "\n".join(declares)

        return f"""
CREATE OR REPLACE PROCEDURE {name}(
{param_str}
)
LANGUAGE plpgsql
AS $$
DECLARE
{declare_block}
BEGIN
{body}
END;
$$;
"""

    def migrate(self):

        procedures = self.get_procedure_list()

        result = []

        for p in procedures:

            ddl = self.get_procedure_ddl(p)

            result.append(self.mysql_to_postgres(ddl))

        return "\n\n".join(result)
