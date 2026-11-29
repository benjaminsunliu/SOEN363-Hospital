"""
QUICK NOTE BELOW
=======
main.py passes the cleaned DataFrames from sources A to D to this importer.
Apply schema.sql and integration_schema.sql before importing (see main.py): 
integration_schema.sql adds Source_Systems (source and continent) and 
one source mapping table per clinical table. 
Each mapping stores the source, original ID, and integrated ID.
NOTE: See integration_schema.sql for a better idea of the schemas involved.

For each table, the importer combines the four sources, reuses mapped IDs, and
reserves PostgreSQL IDs for new records. It converts FKs using the
same source's mappings, then writes referenced tables before dependent tables
with pandas' to_sql fn.
Note that ICD-9 codes are shared only when their definitions agree.

The import runs in a transaction. Reruns update mapped rows and insert new
ones; they do not delete rows missing from the current input.
"""

import numbers

import pandas as pd
from sqlalchemy import MetaData, Table, text
from sqlalchemy.dialects.postgresql import insert


SOURCES = ("A", "B", "C", "D")

# Tables are listed after the tables they reference.
# Each entry gives the primary key, source mapping table, and foreign keys.
TABLES = {
    "patients": ("patient_id", "patient_source_map", {}),
    "healthcare_professionals": ("professional_id", "professional_source_map", {}),
    "icd9_dictionary": ("icd9_code", "icd9_source_map", {}),
    "admissions": ("admission_id", "admission_source_map", {
        "patient_id": "patients",
        "admitting_professional_id": "healthcare_professionals",
    }),
    "triage_assessments": ("triage_id", "triage_source_map", {
        "admission_id": "admissions",
    }),
    "unit_stays": ("unit_stay_id", "unit_stay_source_map", {
        "admission_id": "admissions",
        "responsible_physician_id": "healthcare_professionals",
    }),
    "diagnoses": ("diagnosis_id", "diagnosis_source_map", {
        "admission_id": "admissions",
        "icd9_code": "icd9_dictionary",
        "diagnosing_physician_id": "healthcare_professionals",
    }),
    "clinical_notes": ("note_id", "note_source_map", {
        "admission_id": "admissions",
        "professional_id": "healthcare_professionals",
    }),
    "diagnostic_orders": ("order_id", "order_source_map", {
        "patient_id": "patients",
        "admission_id": "admissions",
        "requesting_physician_id": "healthcare_professionals",
    }),
    "radiology_examinations": ("exam_id", "exam_source_map", {
        "order_id": "diagnostic_orders",
        "referring_physician_id": "healthcare_professionals",
        "radiology_technician_id": "healthcare_professionals",
    }),
    "radiology_reports": ("report_id", "report_source_map", {
        "exam_id": "radiology_examinations",
        "radiologist_id": "healthcare_professionals",
    }),
    "surgical_procedures": ("procedure_id", "procedure_source_map", {
        "admission_id": "admissions",
        "professional_id": "healthcare_professionals",
    }),
    "discharge_records": ("record_id", "discharge_source_map", {
        "admission_id": "admissions",
        "responsible_physician_id": "healthcare_professionals",
    }),
}

# Convert a source identifier to text, rejecting missing or fractional values.
def _source_id(value):
    if pd.isna(value):
        raise ValueError("A source identifier is missing")
    if isinstance(value, numbers.Real) and not isinstance(value, bool):
        if not float(value).is_integer():
            raise ValueError(f"Invalid source identifier: {value!r}")
        return str(int(value))
    return str(value)

# Create a pandas SQL writer that inserts or updates rows by integrated ID.
def _upsert(primary_key):
    target = None

    # Helper fn to write one batch using the existing table's column types.
    def write(table, connection, columns, rows):
        nonlocal target
        if target is None:
            target = Table(table.name, MetaData(), schema=table.schema, autoload_with=connection)
        statement = insert(target).values([dict(zip(columns, row)) for row in rows])
        updates = {column: statement.excluded[column] for column in columns if column != primary_key}
        statement = statement.on_conflict_do_update(index_elements=[primary_key], set_=updates)
        return connection.execute(statement).rowcount

    return write


# Reserve new integrated IDs (see schema) from the table's PostgreSQL sequence.
def _new_ids(connection, table, key, count):
    if not count:
        return []

    # Keep SERIAL ahead of any Phase 1 rows inserted with explicit IDs.
    connection.execute(text(f'LOCK TABLE "{table}" IN SHARE ROW EXCLUSIVE MODE'))
    connection.execute(text(
        f'SELECT setval(pg_get_serial_sequence(:table, :key), '
        f'GREATEST(COALESCE(MAX("{key}"), 0), '
        f'nextval(pg_get_serial_sequence(:table, :key)))) FROM "{table}"'
    ), {"table": table, "key": key})
    return list(connection.execute(text(
        "SELECT nextval(pg_get_serial_sequence(:table, :key)) "
        "FROM generate_series(1, :count)"
    ), {"table": table, "key": key, "count": count}).scalars())


# Reject conflicting ICD-9 definitions and return codes already in the database.
# Using this fn to ensure ICD-9 codes are only shared when their definitions agree.
def _check_icd9(connection, frame):
    columns = ["icd9_code", "diagnosis_title", "description", "disease_category"]
    existing = pd.read_sql_query(text(
        "SELECT icd9_code, diagnosis_title, description, disease_category FROM icd9_dictionary"
    ), connection)
    definitions = pd.concat([existing, frame[columns]], ignore_index=True).drop_duplicates()
    conflicts = definitions.loc[definitions["icd9_code"].duplicated(), "icd9_code"]
    if not conflicts.empty:
        raise ValueError(f"Conflicting ICD-9 definition for {conflicts.iloc[0]}")
    return existing["icd9_code"]

# Import the four cleaned sources using an existing SQLAlchemy transaction.
def import_data(connection, source_tables):
    if len(source_tables) != len(SOURCES):
        raise ValueError("Expected cleaned tables for sources A, B, C and D")

    with connection.begin_nested():
        _import_tables(connection, source_tables)


# Map and import each cleaned table in foreign-key order.
def _import_tables(connection, source_tables):
    # One import at a time; the surrounding transaction commits/rolls back all tables.
    connection.execute(text("SELECT pg_advisory_xact_lock(363, 4)"))
    mappings = {}

    for table, (key, map_table, foreign_keys) in TABLES.items():
        # Combine the four sources while keeping each original identifier.
        frames = []
        for source, tables in zip(SOURCES, source_tables):
            frame = tables[table].copy()
            frame["source_id"] = source
            frame["source_identifier"] = frame[key].map(_source_id)
            frames.append(frame)
        frame = pd.concat(frames, ignore_index=True)

        if frame.duplicated(["source_id", "source_identifier"]).any():
            raise ValueError(f"Duplicate source identifier in {table}")

        # Reuse existing integrated IDs when the pipeline is rerun.
        mapping = pd.read_sql_query(text(
            f'SELECT source_id, source_identifier, integrated_id FROM "{map_table}"'
        ), connection)
        frame = frame.merge(mapping, on=["source_id", "source_identifier"], how="left",
                            validate="one_to_one")
        new = frame["integrated_id"].isna()

        # Share matching ICD-9 codes; allocate new IDs for other new records.
        if table == "icd9_dictionary":
            existing_codes = _check_icd9(connection, frame)
            if (frame.loc[~new, "integrated_id"] != frame.loc[~new, "source_identifier"]).any():
                raise ValueError("Changed ICD-9 mapping")
            if new.any():
                frame.loc[new, "integrated_id"] = frame.loc[new, "source_identifier"]
        else:
            if new.any():
                frame.loc[new, "integrated_id"] = _new_ids(connection, table, key, int(new.sum()))
            frame["integrated_id"] = frame["integrated_id"].astype("int64")

        # Source IDs are scoped to a source. FKs use the corresponding integrated IDs.
        for column, parent in foreign_keys.items():
            original = frame[column]
            translated = [
                None if pd.isna(value) else mappings[parent].get((source, _source_id(value)))
                for source, value in zip(frame["source_id"], original)
            ]
            missing = original.notna() & pd.isna(translated)
            if missing.any():
                raise ValueError(f"Missing {parent} mapping for {table}.{column}: "
                                 f"{frame.loc[missing, 'source_id'].iloc[0]}, "
                                 f"{original.loc[missing].iloc[0]}")
            frame[column] = translated

        # Write clinical rows with integrated primary and foreign keys.
        frame[key] = frame["integrated_id"]
        data = frame.drop(columns=["source_id", "source_identifier", "integrated_id"])
        if table == "icd9_dictionary":
            data = data.loc[~data[key].isin(existing_codes)].drop_duplicates(subset=[key])
            if not data.empty:
                data.to_sql(table, connection, if_exists="append", index=False, chunksize=500)
        elif not data.empty:
            data.to_sql(table, connection, if_exists="append", index=False,
                        chunksize=500, method=_upsert(key))

        # Save new source-to-integrated mappings for future tables and reruns.
        new_mappings = frame.loc[new, ["source_id", "source_identifier", "integrated_id"]]
        if not new_mappings.empty:
            new_mappings.to_sql(map_table, connection, if_exists="append", index=False, chunksize=500)
        mapping = pd.concat([mapping, new_mappings], ignore_index=True)
        mappings[table] = {
            (source, original): integrated
            for source, original, integrated in mapping.itertuples(index=False, name=None)
        }
