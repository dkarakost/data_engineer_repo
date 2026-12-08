import os
from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.engine import URL

load_dotenv()

def get_database_engine():
    url = URL.create(
        "postgresql+psycopg2",
        username=os.getenv("SQL_USER"),
        password=os.getenv("SQL_PASSWORD"),
        host=os.getenv("SQL_HOST", "localhost"),
        port=int(os.getenv("SQL_PORT", 5432)),
        database=os.getenv("SQL_DB"),
    )
    return create_engine(url)