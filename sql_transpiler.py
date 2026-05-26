import sqlglot

def convert_sql(sql):

    try:
        return sqlglot.transpile(sql, read="mysql", write="postgres")[0]

    except:
        return sql
