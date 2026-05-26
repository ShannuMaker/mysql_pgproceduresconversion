from db_connection import get_connection
from procedure_migrator import ProcedureMigrator


def main():

    conn = get_connection()

    migrator = ProcedureMigrator(conn)

    result = migrator.migrate()

    with open("civixopostgres_procedures.sql", "w", encoding="utf-8") as f:
        f.write(result)

    print("All procedures converted")

    conn.close()


if __name__ == "__main__":
    main()
