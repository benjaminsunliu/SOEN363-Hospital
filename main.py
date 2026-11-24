from load_and_clean import load_tables, clean_data


def main():

    america_tables = {}
    europe_tables = {}
    asia_tables = {}
    africa_tables = {}

    load_tables(america_tables, europe_tables, asia_tables, africa_tables)
    
    clean_data(america_tables, europe_tables, asia_tables, africa_tables)

    ## continue here for task 3, 4 ...


if __name__ == "__main__":
    main()
