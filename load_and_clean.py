import pandas as pd
import json
import os
import lxml
import warnings

warnings.filterwarnings("ignore", category=pd.errors.Pandas4Warning)

# Using pandas 3.1.1 and lxml 6.1.3

dir = os.path.dirname(os.path.abspath(__file__))

tables = ["admissions", "clinical_notes", "diagnoses", "diagnostic_orders", "discharge_records", "healthcare_professionals", "icd9_dictionary", "patients", "radiology_examinations", "radiology_reports", "surgical_procedures", "triage_assessments", "unit_stays"]

def load_tables(america_tables, europe_tables, asia_tables, africa_tables):

    tables_dicts = [america_tables, europe_tables, asia_tables, africa_tables]

    america = f"{dir}/phase-2-data/source_A"
    europe = f"{dir}/phase-2-data/source_B"
    asia = f"{dir}/phase-2-data/source_C"
    africa = f"{dir}/phase-2-data/source_D"

    source_a_format = "txt"
    source_b_format = "csv"
    source_c_format = "xml"
    source_d_format = "json"

    locations = [america, europe, asia, africa]
    formats = [source_a_format, source_b_format, source_c_format, source_d_format]
    continents = ["America", "Europe", "Asia", "Africa"]

    for location, table_dict, format, continent, i in zip(locations, tables_dicts, formats, continents, range(len(locations))):

        if format == "txt":
            read_fn = lambda file_path, **kwargs: pd.read_csv(file_path, sep="|", **kwargs)
        elif format == "csv":
            read_fn = lambda file_path, **kwargs: pd.read_csv(file_path, **kwargs)
        elif format == "xml":
            read_fn = lambda file_path, **kwargs: pd.read_xml(file_path, **kwargs)
        elif format == "json":
            read_fn = lambda file_path, **kwargs: pd.read_json(file_path, **kwargs)

        print(f"Loading data set {i+1} ({continent}). Format: {format}")

        for table in tables:
            text_types = {}
            if table in ("diagnoses", "icd9_dictionary"):
                text_types = {"icd9_code": "string"}
            elif table == "unit_stays":
                text_types = {"room_number": "string", "bed_number": "string"}
            table_dict[table] = read_fn(f"{location}/{table}.{format}", dtype=text_types or None)

    for table in tables:

        for table_dict, continent in zip(tables_dicts, continents):

            print(f"\n{'=' * 60}")
            print(f"Continent: {continent}")
            print(f"{'=' * 60}")

            for table in tables:
                df = table_dict[table]

                print(f"\n{table}")
                print(f"\tRecord count: {len(df)}")
                print(f"\tDuplicate count: {df.duplicated().sum()}")
                for column, type, missing_value in zip(df.columns, df.dtypes.astype(str), df.isna().sum()):
                    print(f"\t\t{column} ({type}), missing values: {missing_value}")

    return tables_dicts


def clean_data(america_tables, europe_tables, asia_tables, africa_tables):

    tables_dicts = [america_tables, europe_tables, asia_tables, africa_tables]

    admissions = [table_dict["admissions"] for table_dict in tables_dicts]
    clinical_notes = [table_dict["clinical_notes"] for table_dict in tables_dicts]
    diagnoses = [table_dict["diagnoses"] for table_dict in tables_dicts]
    diagnostic_orders = [table_dict["diagnostic_orders"] for table_dict in tables_dicts]
    discharge_records = [table_dict["discharge_records"] for table_dict in tables_dicts]
    healthcare_professionals = [table_dict["healthcare_professionals"] for table_dict in tables_dicts]
    icd9_dictionary = [table_dict["icd9_dictionary"] for table_dict in tables_dicts]
    patients = [table_dict["patients"] for table_dict in tables_dicts]
    radiology_examinations = [table_dict["radiology_examinations"] for table_dict in tables_dicts]
    radiology_reports = [table_dict["radiology_reports"] for table_dict in tables_dicts]
    surgical_procedures = [table_dict["surgical_procedures"] for table_dict in tables_dicts]
    triage_assessments = [table_dict["triage_assessments"] for table_dict in tables_dicts]
    unit_stays = [table_dict["unit_stays"] for table_dict in tables_dicts]

    # removing missing values

    for df in admissions:
        required = [
            "admission_id",
            "patient_id",
            "admitting_professional_id",
            "admission_datetime",
            "admission_type",
            "reason_for_admission",
            "final_admission_status"
        ]
        
        df.dropna(subset=required, inplace=True)

    for df in clinical_notes:
        required = [
            "note_id",
            "admission_id",
            "professional_id"
        ]

        df.dropna(subset=required, inplace=True)

    for df in diagnoses:
        required = [
            "diagnosis_id",
            "admission_id",
            "icd9_code",
            "diagnosing_physician_id",
            "diagnosis_datetime",
            "diagnosis_type"
        ]

        df.dropna(subset=required, inplace=True)

    for df in diagnostic_orders:
        required = [
            "order_id",
            "patient_id",
            "admission_id",
            "requesting_physician_id",
            "requested_examination",
            "request_datetime",
            "order_status"
        ]

        df.dropna(subset=required, inplace=True)

    for df in discharge_records:
        required = [
            "record_id",
            "admission_id",
            "responsible_physician_id",
            "discharge_datetime"
        ]

        df.dropna(subset=required, inplace=True)

    for df in healthcare_professionals:
        required = [
            "professional_id",
            "full_name",
            "role"
        ]

        df.dropna(subset=required, inplace=True)

    for df in icd9_dictionary:
        required = [
            "icd9_code",
            "diagnosis_title"
        ]

        df.dropna(subset=required, inplace=True)

    for df in patients:
        required = [
            "patient_id",
            "name",
            "date_of_birth",
            "gender",
            "life_status",
            "health_insurance_number"
        ]

        df.dropna(subset=required, inplace=True)

    for df in radiology_examinations:
        required = [
            "exam_id",
            "order_id",
            "referring_physician_id",
            "exam_type",
            "exam_datetime",
            "exam_status"
        ]

        df.dropna(subset=required, inplace=True)

    for df in radiology_reports:
        required = [
            "report_id",
            "exam_id",
            "radiologist_id"
        ]

        df.dropna(subset=required, inplace=True)

    for df in surgical_procedures:
        required = [
            "procedure_id",
            "admission_id",
            "professional_id",
            "procedure_type",
            "procedure_datetime"
        ]

        df.dropna(subset=required, inplace=True)

    for df in triage_assessments:
        required = [
            "triage_id",
            "admission_id",
            "assessment_datetime",
            "priority_level"
        ]

        df.dropna(subset=required, inplace=True)

    for df in unit_stays:
        required = [
            "unit_stay_id",
            "admission_id",
            "responsible_physician_id",
            "unit_type",
            "entry_datetime"
        ]

        df.dropna(subset=required, inplace=True)

    # removing duplicates

    for df in admissions:
        df.drop_duplicates(inplace=True)

    for df in clinical_notes:
        df.drop_duplicates(inplace=True)

    for df in diagnoses:
        df.drop_duplicates(inplace=True)

    for df in diagnostic_orders:
        df.drop_duplicates(inplace=True)

    for df in discharge_records:
        df.drop_duplicates(inplace=True)

    for df in healthcare_professionals:
        df.drop_duplicates(inplace=True)

    for df in icd9_dictionary:
        df.drop_duplicates(inplace=True)

    for df in patients:
        df.drop_duplicates(inplace=True)

    for df in radiology_examinations:
        df.drop_duplicates(inplace=True)

    for df in radiology_reports:
        df.drop_duplicates(inplace=True)

    for df in surgical_procedures:
        df.drop_duplicates(inplace=True)

    for df in triage_assessments:
        df.drop_duplicates(inplace=True)

    for df in unit_stays:
        df.drop_duplicates(inplace=True)


    # standardizing text

    for df in admissions:
        for column in ["reason_for_admission", "admission_type", "admission_source",
                       "insurance_information", "final_admission_status"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

        for column in ["admission_type", "admission_source", "insurance_information",
                       "final_admission_status"]:
            df[column] = df[column].map(str.title, na_action="ignore")

    for df in patients:
        for column in ["name", "gender", "address", "phone_number", "emergency_contact",
                       "life_status", "health_insurance_number"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

        for column in ["gender", "life_status"]:
            df[column] = df[column].map(str.title, na_action="ignore")

    for df in healthcare_professionals:
        for column in ["full_name", "role", "specialty"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

        for column in ["role"]:
            df[column] = df[column].map(str.title, na_action="ignore")

    for df in icd9_dictionary:
        for column in ["icd9_code", "diagnosis_title", "description", "disease_category"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

    for df in triage_assessments:
        for column in ["reported_symptoms", "known_allergies", "current_medications", "priority_level", "blood_pressure"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

        for column in ["priority_level"]:
            df[column] = df[column].map(str.title, na_action="ignore")

    for df in unit_stays:
        for column in ["unit_type", "hospital_ward", "room_number", "bed_number", "reason_for_transfer"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

        df["unit_type"] = df["unit_type"].map(
            lambda x: "General Ward" if x.upper() == "GENERAL WARD" else x.upper(), na_action="ignore"
        )

    for df in diagnoses:
        for column in ["icd9_code", "diagnosis_type"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

        for column in ["diagnosis_type"]:
            df[column] = df[column].map(str.title, na_action="ignore")

    for df in clinical_notes:
        for column in ["treatment_plan", "suspected_condition", "physical_exam_description", "patient_symptoms", "initial_clinical_findings", "planned_diagnostic_examinations", "note_type", "note_contents"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

        for column in ["note_type"]:
            df[column] = df[column].map(str.title, na_action="ignore")

    for df in diagnostic_orders:
        for column in ["requested_examination", "clinical_reason", "priority", "order_status"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

        for column in ["priority", "order_status"]:
            df[column] = df[column].map(str.title, na_action="ignore")

    for df in radiology_examinations:
        for column in ["exam_type", "examined_body_area", "exam_status", "medical_images_link"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

        for column in ["exam_status"]:
            df[column] = df[column].map(str.title, na_action="ignore")

    for df in radiology_reports:
        for column in ["finding", "interpretation", "conclusion"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

    for df in surgical_procedures:
        for column in ["procedure_type"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

    for df in discharge_records:
        for column in ["discharge_destination", "patient_condition", "prescribed_medications", "follow_up_instructions", "scheduled_appointments"]:
            df[column] = df[column].map(str.strip, na_action="ignore")

    # standardizing timestamps

    timestamp_formats = [
        "%Y-%m-%d %H:%M:%S",
        "%d/%m/%Y %H:%M:%S",
        "%Y-%m-%dT%H:%M:%S%z",
    ]

    # Admissions
    for df in admissions:
        for column in ["admission_datetime", "discharge_datetime"]:

            converted = []
            
            for row in df[column]:
                value = pd.NaT

                for format in timestamp_formats:
                    parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                    if pd.notna(parsed):
                        value = parsed
                        break

                converted.append(value)

            valid = df[column].notna()

            df[column] = pd.to_datetime(converted, utc=True)

            invalid = valid & df[column].isna()

            df.drop(index=df.index[invalid], inplace=True)
            df[column] = df[column].dt.tz_localize(None)

    # Clinical notes
    for df in clinical_notes:
        column = "note_datetime"

        converted = []

        for row in df[column]:
            value = pd.NaT

            for format in timestamp_formats:
                parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                if pd.notna(parsed):
                    value = parsed
                    break

            converted.append(value)

        valid = df[column].notna()

        df[column] = pd.to_datetime(converted, utc=True)

        invalid = valid & df[column].isna()

        df.drop(index=df.index[invalid], inplace=True)
        df[column] = df[column].dt.tz_localize(None)


    # Diagnoses
    for df in diagnoses:
        column = "diagnosis_datetime"

        converted = []

        for row in df[column]:
            value = pd.NaT

            for format in timestamp_formats:
                parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                if pd.notna(parsed):
                    value = parsed
                    break

            converted.append(value)

        valid = df[column].notna()

        df[column] = pd.to_datetime(converted, utc=True)

        invalid = valid & df[column].isna()

        df.drop(index=df.index[invalid], inplace=True)
        df[column] = df[column].dt.tz_localize(None)


    # Diagnostic orders
    for df in diagnostic_orders:
        column = "request_datetime"

        converted = []

        for row in df[column]:
            value = pd.NaT

            for format in timestamp_formats:
                parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                if pd.notna(parsed):
                    value = parsed
                    break

            converted.append(value)

        valid = df[column].notna()

        df[column] = pd.to_datetime(converted, utc=True)

        invalid = valid & df[column].isna()

        df.drop(index=df.index[invalid], inplace=True)
        df[column] = df[column].dt.tz_localize(None)


    # Discharge records
    for df in discharge_records:
        column = "discharge_datetime"

        converted = []

        for row in df[column]:
            value = pd.NaT

            for format in timestamp_formats:
                parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                if pd.notna(parsed):
                    value = parsed
                    break

            converted.append(value)

        valid = df[column].notna()

        df[column] = pd.to_datetime(converted, utc=True)

        invalid = valid & df[column].isna()

        df.drop(index=df.index[invalid], inplace=True)
        df[column] = df[column].dt.tz_localize(None)


    # Radiology examinations
    for df in radiology_examinations:
        column = "exam_datetime"

        converted = []

        for row in df[column]:
            value = pd.NaT

            for format in timestamp_formats:
                parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                if pd.notna(parsed):
                    value = parsed
                    break

            converted.append(value)

        valid = df[column].notna()

        df[column] = pd.to_datetime(converted, utc=True)

        invalid = valid & df[column].isna()

        df.drop(index=df.index[invalid], inplace=True)
        df[column] = df[column].dt.tz_localize(None)


    # Surgical procedures
    for df in surgical_procedures:
        column = "procedure_datetime"

        converted = []

        for row in df[column]:
            value = pd.NaT

            for format in timestamp_formats:
                parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                if pd.notna(parsed):
                    value = parsed
                    break

            converted.append(value)

        valid = df[column].notna()

        df[column] = pd.to_datetime(converted, utc=True)

        invalid = valid & df[column].isna()

        df.drop(index=df.index[invalid], inplace=True)
        df[column] = df[column].dt.tz_localize(None)


    # Triage assessments
    for df in triage_assessments:
        column = "assessment_datetime"

        converted = []

        for row in df[column]:
            value = pd.NaT

            for format in timestamp_formats:
                parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                if pd.notna(parsed):
                    value = parsed
                    break

            converted.append(value)

        valid = df[column].notna()

        df[column] = pd.to_datetime(converted, utc=True)

        invalid = valid & df[column].isna()

        df.drop(index=df.index[invalid], inplace=True)
        df[column] = df[column].dt.tz_localize(None)


    # Unit stays
    for df in unit_stays:
        for column in ["entry_datetime", "exit_datetime"]:

            converted = []

            for row in df[column]:
                value = pd.NaT

                for format in timestamp_formats:
                    parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                    if pd.notna(parsed):
                        value = parsed
                        break

                converted.append(value)

            valid = df[column].notna()

            df[column] = pd.to_datetime(converted, utc=True)

            invalid = valid & df[column].isna()

            df.drop(index=df.index[invalid], inplace=True)
            df[column] = df[column].dt.tz_localize(None)


    # Patients
    date_formats = [
        "%Y-%m-%d",
        "%d/%m/%Y",
    ]

    for df in patients:
        column = "date_of_birth"

        converted = []

        for row in df[column]:
            value = pd.NaT

            for format in date_formats:
                parsed = pd.to_datetime(row, format=format, errors="coerce")
                if pd.notna(parsed):
                    value = parsed
                    break

            converted.append(value)

        valid = df[column].notna()

        df[column] = pd.to_datetime(converted)

        invalid = valid & df[column].isna()

        df.drop(index=df.index[invalid], inplace=True)
        df[column] = df[column].dt.date


    # Discharge records
    for df in discharge_records:
        column = "scheduled_appointments"

        converted = []

        for row in df[column]:
            value = pd.NaT

            for format in timestamp_formats:
                parsed = pd.to_datetime(row, format=format, errors="coerce", utc=True)
                if pd.notna(parsed):
                    value = parsed
                    break

            converted.append(value)

        valid = df[column].notna()

        df[column] = pd.to_datetime(converted, utc=True)

        invalid = valid & df[column].isna()

        df.drop(index=df.index[invalid], inplace=True)
        df[column] = df[column].dt.tz_localize(None)
        df[column] = df[column].dt.strftime("%Y-%m-%d %H:%M:%S")



    # numeric values (parse, standardize)

    for df in triage_assessments:
        for column in ["heart_rate", "pain_level", "respiratory_rate"]:

            valid = df[column].notna()

            df[column] = pd.to_numeric(df[column], errors="coerce")
            df[column] = df[column].where(df[column] % 1 == 0)

            invalid = valid & df[column].isna()
            df.drop(index=df.index[invalid], inplace=True)

            df[column] = df[column].astype("Int64")

        invalid = df["heart_rate"] < 0
        df.drop(index=df.index[invalid], inplace=True)

        invalid = (df["pain_level"] < 0) | (df["pain_level"] > 10)
        df.drop(index=df.index[invalid], inplace=True)

    # Convert America's temperature values from F to C
    df = america_tables["triage_assessments"]
    df["body_temperature"] = df["body_temperature"].map(
        lambda x: round((x - 32) * 5 / 9, 1),
        na_action="ignore"
    )


    # validating clinical categories

    for df in patients:
        invalid = df["life_status"].isin(["Alive", "Deceased"]) == False
        df.drop(index=df.index[invalid], inplace=True)

    for df in patients:
        invalid = df["life_status"].isin(["Alive", "Deceased"]) == False
        df.drop(index=df.index[invalid], inplace=True)

        invalid = df["gender"].isin(["Male", "Female", "Other"]) == False
        df.drop(index=df.index[invalid], inplace=True)


    for df in admissions:
        invalid = df["admission_type"].isin(["Emergency", "Urgent", "Elective", "Outpatient"]) == False
        df.drop(index=df.index[invalid], inplace=True)

        invalid = df["final_admission_status"].isin(["Admitted", "Discharged", "Deceased"]) == False
        df.drop(index=df.index[invalid], inplace=True)


    for df in triage_assessments:
        invalid = df["priority_level"].isin(["High", "Medium", "Low"]) == False
        df.drop(index=df.index[invalid], inplace=True)


    for df in unit_stays:
        invalid = df["unit_type"].isin(["ED", "ICU", "CCU", "General Ward"]) == False
        df.drop(index=df.index[invalid], inplace=True)


    for df in diagnoses:
        invalid = df["diagnosis_type"].isin(["Primary", "Secondary"]) == False
        df.drop(index=df.index[invalid], inplace=True)


    for df in clinical_notes:
        invalid = df["note_type"].notna() & (df["note_type"].isin(["Admission Note", "Progress Note", "Discharge Summary"]) == False)
        df.drop(index=df.index[invalid], inplace=True)


    for df in diagnostic_orders:
        invalid = df["priority"].notna() & (df["priority"].isin(["Urgent", "Routine"]) == False)
        df.drop(index=df.index[invalid], inplace=True)

        invalid = df["order_status"].isin(["Completed"]) == False
        df.drop(index=df.index[invalid], inplace=True)


    for df in radiology_examinations:
        invalid = df["exam_status"].isin(["Completed"]) == False
        df.drop(index=df.index[invalid], inplace=True)


    for df in healthcare_professionals:
        invalid = df["role"].isin(["Physician", "Nurse", "Technician"]) == False
        df.drop(index=df.index[invalid], inplace=True)


    for df in discharge_records:
        invalid = df["discharge_destination"].notna() & (df["discharge_destination"].isin(["Home", "Rehabilitation", "Mortuary"]) == False)
        df.drop(index=df.index[invalid], inplace=True)


    # checking chronology

    for df in admissions:
        invalid = df["discharge_datetime"].notna() & (df["discharge_datetime"] <= df["admission_datetime"])
        df.drop(index=df.index[invalid], inplace=True)

    for df in unit_stays:
        invalid = df["exit_datetime"].notna() & (df["exit_datetime"] <= df["entry_datetime"])
        df.drop(index=df.index[invalid], inplace=True)

    # only admissions that are still "Admitted" can be missing a discharge time
    for df in admissions:
        invalid = (df["final_admission_status"] == "Admitted") != df["discharge_datetime"].isna()
        df.drop(index=df.index[invalid], inplace=True)


    # Task 5: rules that need more than one table (integrity.sql has triggers for
    # these too, except the primary diagnosis rule, which is only checked here and in validation.sql)

    def drop_inconsistent_rows():

        # procedures have to happen during the admission
        # (if the patient is still admitted, there is no discharge time to compare with)
        for procedures_df, admissions_df in zip(surgical_procedures, admissions):
            joined = procedures_df.merge(
                admissions_df[["admission_id", "admission_datetime", "discharge_datetime"]],
                on="admission_id",
                how="inner"
            )

            outside = (
                (joined["procedure_datetime"] < joined["admission_datetime"])
                | (joined["procedure_datetime"] > joined["discharge_datetime"])
            )

            # Choosing to remove invalid procedures and preserve admissions
            invalid = procedures_df["procedure_id"].isin(joined.loc[outside, "procedure_id"])
            procedures_df.drop(index=procedures_df.index[invalid], inplace=True)

        # the patient on the order has to be the same patient as on the admission
        for orders_df, admissions_df in zip(diagnostic_orders, admissions):
            joined = orders_df.merge(
                admissions_df[["admission_id", "patient_id"]],
                on="admission_id",
                how="inner",
                suffixes=("", "_admission")
            )

            mismatch = joined["patient_id"] != joined["patient_id_admission"]

            invalid = orders_df["order_id"].isin(joined.loc[mismatch, "order_id"])
            orders_df.drop(index=orders_df.index[invalid], inplace=True)

        # exams have to happen after the order was made and during the admission
        for exams_df, orders_df, admissions_df in zip(radiology_examinations, diagnostic_orders, admissions):
            joined = exams_df.merge(
                orders_df[["order_id", "admission_id", "request_datetime"]],
                on="order_id",
                how="inner"
            ).merge(
                admissions_df[["admission_id", "admission_datetime", "discharge_datetime"]],
                on="admission_id",
                how="inner"
            )

            outside = (
                (joined["exam_datetime"] < joined["request_datetime"])
                | (joined["exam_datetime"] < joined["admission_datetime"])
                | (joined["exam_datetime"] > joined["discharge_datetime"])
            )

            # Choosing to remove invalid examinations and preserve diagnostic orders
            invalid = exams_df["exam_id"].isin(joined.loc[outside, "exam_id"])
            exams_df.drop(index=exams_df.index[invalid], inplace=True)

        # the discharge record has to match the admission: the admission is finished,
        # the discharge times are the same, and the destination is Mortuary only if the patient died
        for discharge_df, admissions_df in zip(discharge_records, admissions):
            joined = discharge_df.merge(
                admissions_df[["admission_id", "final_admission_status", "discharge_datetime"]],
                on="admission_id",
                how="inner",
                suffixes=("", "_admission")
            )

            disagrees = (
                (joined["final_admission_status"] == "Admitted")
                | (joined["discharge_datetime"] != joined["discharge_datetime_admission"])
                | (
                    joined["discharge_destination"].notna()
                    & ((joined["discharge_destination"] == "Mortuary")
                       != (joined["final_admission_status"] == "Deceased"))
                )
            )

            invalid = discharge_df["record_id"].isin(joined.loc[disagrees, "record_id"])
            discharge_df.drop(index=discharge_df.index[invalid], inplace=True)

        # if the admission says Deceased, the patient has to be Deceased too,
        # and the patient can't have another admission that starts after they died
        for admissions_df, patient_df in zip(admissions, patients):
            joined = admissions_df[["admission_id", "patient_id", "final_admission_status"]].merge(
                patient_df[["patient_id", "life_status"]],
                on="patient_id",
                how="inner"
            )

            invalid_ids = joined.loc[
                (joined["final_admission_status"] == "Deceased") & (joined["life_status"] != "Deceased"),
                "admission_id"
            ]

            deaths = admissions_df.loc[
                admissions_df["final_admission_status"] == "Deceased", ["patient_id", "discharge_datetime"]
            ].rename(columns={"discharge_datetime": "death_datetime"})

            after_death = admissions_df[["admission_id", "patient_id", "admission_datetime"]].merge(
                deaths, on="patient_id", how="inner"
            )

            invalid_ids = pd.concat([invalid_ids, after_death.loc[
                after_death["admission_datetime"] >= after_death["death_datetime"], "admission_id"
            ]])

            invalid = admissions_df["admission_id"].isin(invalid_ids)
            admissions_df.drop(index=admissions_df.index[invalid], inplace=True)

        # removing completed admissions with no primary diagnosis
        # (there's no trigger for this one since admissions are inserted before their diagnoses)
        for admissions_df, diagnoses_df in zip(admissions, diagnoses):

            primary_diagnoses_id = diagnoses_df.loc[
                diagnoses_df["diagnosis_type"] == "Primary", "admission_id"
            ]

            invalid = (admissions_df
                ["final_admission_status"].isin(
                    ["Discharged", "Deceased"]
                )
                & ~admissions_df["admission_id"].isin(primary_diagnoses_id)
            )

            admissions_df.drop(index=admissions_df.index[invalid], inplace=True)


    # validating relationships

    def drop_orphans():

        # Admissions
        for admissions_df, patient_df in zip(admissions, patients):
            invalid = admissions_df["patient_id"].isin(patient_df["patient_id"]) == False
            admissions_df.drop(index=admissions_df.index[invalid], inplace=True)

        for admissions_df, professional_df in zip(admissions, healthcare_professionals):
            invalid = admissions_df["admitting_professional_id"].isin(professional_df["professional_id"]) == False
            admissions_df.drop(index=admissions_df.index[invalid], inplace=True)


        # Triage assessments
        for triage_df, admissions_df in zip(triage_assessments, admissions):
            invalid = triage_df["admission_id"].isin(admissions_df["admission_id"]) == False
            triage_df.drop(index=triage_df.index[invalid], inplace=True)


        # Unit stays
        for unit_df, admissions_df in zip(unit_stays, admissions):
            invalid = unit_df["admission_id"].isin(admissions_df["admission_id"]) == False
            unit_df.drop(index=unit_df.index[invalid], inplace=True)

        for unit_df, professional_df in zip(unit_stays, healthcare_professionals):
            invalid = unit_df["responsible_physician_id"].isin(professional_df["professional_id"]) == False
            unit_df.drop(index=unit_df.index[invalid], inplace=True)


        # Diagnoses
        for diagnoses_df, admissions_df in zip(diagnoses, admissions):
            invalid = diagnoses_df["admission_id"].isin(admissions_df["admission_id"]) == False
            diagnoses_df.drop(index=diagnoses_df.index[invalid], inplace=True)

        for diagnoses_df, icd9_df in zip(diagnoses, icd9_dictionary):
            invalid = diagnoses_df["icd9_code"].isin(icd9_df["icd9_code"]) == False
            diagnoses_df.drop(index=diagnoses_df.index[invalid], inplace=True)

        for diagnoses_df, professional_df in zip(diagnoses, healthcare_professionals):
            invalid = diagnoses_df["diagnosing_physician_id"].isin(professional_df["professional_id"]) == False
            diagnoses_df.drop(index=diagnoses_df.index[invalid], inplace=True)


        # Clinical notes
        for notes_df, admissions_df in zip(clinical_notes, admissions):
            invalid = notes_df["admission_id"].isin(admissions_df["admission_id"]) == False
            notes_df.drop(index=notes_df.index[invalid], inplace=True)

        for notes_df, professional_df in zip(clinical_notes, healthcare_professionals):
            invalid = notes_df["professional_id"].isin(professional_df["professional_id"]) == False
            notes_df.drop(index=notes_df.index[invalid], inplace=True)


        # Diagnostic orders
        for orders_df, patient_df in zip(diagnostic_orders, patients):
            invalid = orders_df["patient_id"].isin(patient_df["patient_id"]) == False
            orders_df.drop(index=orders_df.index[invalid], inplace=True)

        for orders_df, admissions_df in zip(diagnostic_orders, admissions):
            invalid = orders_df["admission_id"].isin(admissions_df["admission_id"]) == False
            orders_df.drop(index=orders_df.index[invalid], inplace=True)

        for orders_df, professional_df in zip(diagnostic_orders, healthcare_professionals):
            invalid = orders_df["requesting_physician_id"].isin(professional_df["professional_id"]) == False
            orders_df.drop(index=orders_df.index[invalid], inplace=True)


        # Radiology examinations
        for exams_df, orders_df in zip(radiology_examinations, diagnostic_orders):
            invalid = exams_df["order_id"].isin(orders_df["order_id"]) == False
            exams_df.drop(index=exams_df.index[invalid], inplace=True)

        for exams_df, professional_df in zip(radiology_examinations, healthcare_professionals):
            invalid = exams_df["referring_physician_id"].isin(professional_df["professional_id"]) == False
            exams_df.drop(index=exams_df.index[invalid], inplace=True)

        # radiology_technician_id is nullable
        for exams_df, professional_df in zip(radiology_examinations, healthcare_professionals):
            invalid = exams_df["radiology_technician_id"].notna() & (exams_df["radiology_technician_id"].isin(professional_df["professional_id"]) == False)
            exams_df.drop(index=exams_df.index[invalid], inplace=True)


        # Radiology reports
        for reports_df, exams_df in zip(radiology_reports, radiology_examinations):
            invalid = reports_df["exam_id"].isin(exams_df["exam_id"]) == False
            reports_df.drop(index=reports_df.index[invalid], inplace=True)

        for reports_df, professional_df in zip(radiology_reports, healthcare_professionals):
            invalid = reports_df["radiologist_id"].isin(professional_df["professional_id"]) == False
            reports_df.drop(index=reports_df.index[invalid], inplace=True)


        # Surgical procedures
        for procedures_df, admissions_df in zip(surgical_procedures, admissions):
            invalid = procedures_df["admission_id"].isin(admissions_df["admission_id"]) == False
            procedures_df.drop(index=procedures_df.index[invalid], inplace=True)

        for procedures_df, professional_df in zip(surgical_procedures, healthcare_professionals):
            invalid = procedures_df["professional_id"].isin(professional_df["professional_id"]) == False
            procedures_df.drop(index=procedures_df.index[invalid], inplace=True)


        # Discharge records
        for discharge_df, admissions_df in zip(discharge_records, admissions):
            invalid = discharge_df["admission_id"].isin(admissions_df["admission_id"]) == False
            discharge_df.drop(index=discharge_df.index[invalid], inplace=True)

        for discharge_df, professional_df in zip(discharge_records, healthcare_professionals):
            invalid = discharge_df["responsible_physician_id"].isin(professional_df["professional_id"]) == False
            discharge_df.drop(index=discharge_df.index[invalid], inplace=True)


    # dropping a row can leave other rows pointing to a row that is gone, or leave an
    # admission with no primary diagnosis, so we keep running both checks until nothing
    # else gets dropped

    def row_count():
        return sum(len(df) for table_dict in tables_dicts for df in table_dict.values())

    while True:
        before = row_count()
        drop_orphans()
        drop_inconsistent_rows()
        if row_count() == before:
            break


    return tables_dicts
