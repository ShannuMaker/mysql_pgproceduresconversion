import mysql.connector

db_config = {
    "host": "localhost",
    "user": "Shannu",
    "password": "Shannu12345",
    "database": "civixo_dump"
}

def get_connection():
    return mysql.connector.connect(**db_config)
