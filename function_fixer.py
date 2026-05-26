import re

def fix_mysql_functions(sql):

    rules = {
        r'\bIFNULL\s*\(' : 'COALESCE(',
        r'\bNOW\s*\(\s*\)' : 'CURRENT_TIMESTAMP',
        r'\bCURDATE\s*\(\s*\)' : 'CURRENT_DATE',
        r'\bRAND\s*\(\s*\)' : 'RANDOM()'
    }

    for pattern, repl in rules.items():
        sql = re.sub(pattern, repl, sql, flags=re.IGNORECASE)

    return sql
