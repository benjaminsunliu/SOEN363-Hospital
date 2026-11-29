-- Apply after schema.sql. The clinical tables and their constraints are unchanged.
CREATE TABLE Source_Systems (
    source_id TEXT PRIMARY KEY,
    continent TEXT NOT NULL
);

INSERT INTO Source_Systems (source_id, continent) VALUES
    ('A', 'America'),
    ('B', 'Europe'),
    ('C', 'Asia'),
    ('D', 'Africa');

-- Each source identifier maps to an integrated key in its clinical table.
DO $$
DECLARE
    mapping RECORD;
BEGIN
    FOR mapping IN
        SELECT * FROM (VALUES
            ('patient_source_map',      'patients',                 'patient_id',      'INTEGER'),
            ('professional_source_map', 'healthcare_professionals', 'professional_id', 'INTEGER'),
            ('admission_source_map',    'admissions',               'admission_id',    'INTEGER'),
            ('triage_source_map',       'triage_assessments',       'triage_id',       'INTEGER'),
            ('unit_stay_source_map',    'unit_stays',               'unit_stay_id',    'INTEGER'),
            ('diagnosis_source_map',    'diagnoses',                 'diagnosis_id',    'INTEGER'),
            ('note_source_map',         'clinical_notes',           'note_id',         'INTEGER'),
            ('order_source_map',        'diagnostic_orders',        'order_id',        'INTEGER'),
            ('exam_source_map',         'radiology_examinations',   'exam_id',         'INTEGER'),
            ('report_source_map',       'radiology_reports',        'report_id',       'INTEGER'),
            ('procedure_source_map',    'surgical_procedures',      'procedure_id',    'INTEGER'),
            ('discharge_source_map',    'discharge_records',        'record_id',       'INTEGER'),
            ('icd9_source_map',         'icd9_dictionary',          'icd9_code',       'VARCHAR(10)')
        ) AS m(map_table, parent_table, parent_key, id_type)
    LOOP
        EXECUTE format(
            'CREATE TABLE %I (
                source_id TEXT NOT NULL REFERENCES Source_Systems(source_id),
                source_identifier TEXT NOT NULL,
                integrated_id %s NOT NULL REFERENCES %I(%I),
                PRIMARY KEY (source_id, source_identifier)
            )',
            mapping.map_table, mapping.id_type, mapping.parent_table, mapping.parent_key
        );
        EXECUTE format(
            'CREATE INDEX %I ON %I (integrated_id)',
            mapping.map_table || '_integrated_id_idx', mapping.map_table
        );
    END LOOP;
END $$;
