import argparse

from sqlalchemy import URL, create_engine

from import_data import import_data
from load_and_clean import load_tables, clean_data


def main():
    # First create the local database and run schema.sql, then integration_schema.sql.
    # Run each SQL script once on that database before running this program.
    # Pass its name on the command line. 
    # For eg. if the db is named 'hospital', run python main.py --database hospital
    parser = argparse.ArgumentParser(description="Import cleaned hospital data into PostgreSQL")
    parser.add_argument("--database", required=True, help="Local PostgreSQL database name")
    args = parser.parse_args()

    america_tables = {}
    europe_tables = {}
    asia_tables = {}
    africa_tables = {}

    # Task 1
    load_tables(america_tables, europe_tables, asia_tables, africa_tables)
    # Task 2
    cleaned_tables = clean_data(america_tables, europe_tables, asia_tables, africa_tables)
    # Tasks 3-4
    engine = create_engine(URL.create(
        "postgresql+psycopg", host="127.0.0.1", database=args.database
    ))
    try:
        with engine.begin() as connection:
            import_data(connection, cleaned_tables)
    finally:
        engine.dispose()

    # Continue below (For Future Greg or Rest of Team)
    ## Write helper fns in separate file & include here. B)


if __name__ == "__main__":
    main()
