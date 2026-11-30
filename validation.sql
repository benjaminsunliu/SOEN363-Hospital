-- Task 5: validation queries.
-- Run after main.py. Every violations column should be 0.
--
--   psql -h 127.0.0.1 -d hospital_phase2 -f validation.sql > validation_output.txt
--
-- These queries only read data, they don't change anything.


\echo '=== 1. Primary keys are unique and not null ==='

SELECT 'patients' AS table_name, COUNT(*) AS row_count,
       COUNT(*) - COUNT(DISTINCT patient_id) AS duplicate_keys,
       COUNT(*) - COUNT(patient_id) AS null_keys
FROM patients
UNION ALL
SELECT 'healthcare_professionals', COUNT(*), COUNT(*) - COUNT(DISTINCT professional_id), COUNT(*) - COUNT(professional_id)
FROM healthcare_professionals
UNION ALL
SELECT 'icd9_dictionary', COUNT(*), COUNT(*) - COUNT(DISTINCT icd9_code), COUNT(*) - COUNT(icd9_code)
FROM icd9_dictionary
UNION ALL
SELECT 'admissions', COUNT(*), COUNT(*) - COUNT(DISTINCT admission_id), COUNT(*) - COUNT(admission_id)
FROM admissions
UNION ALL
SELECT 'triage_assessments', COUNT(*), COUNT(*) - COUNT(DISTINCT triage_id), COUNT(*) - COUNT(triage_id)
FROM triage_assessments
UNION ALL
SELECT 'unit_stays', COUNT(*), COUNT(*) - COUNT(DISTINCT unit_stay_id), COUNT(*) - COUNT(unit_stay_id)
FROM unit_stays
UNION ALL
SELECT 'diagnoses', COUNT(*), COUNT(*) - COUNT(DISTINCT diagnosis_id), COUNT(*) - COUNT(diagnosis_id)
FROM diagnoses
UNION ALL
SELECT 'clinical_notes', COUNT(*), COUNT(*) - COUNT(DISTINCT note_id), COUNT(*) - COUNT(note_id)
FROM clinical_notes
UNION ALL
SELECT 'diagnostic_orders', COUNT(*), COUNT(*) - COUNT(DISTINCT order_id), COUNT(*) - COUNT(order_id)
FROM diagnostic_orders
UNION ALL
SELECT 'radiology_examinations', COUNT(*), COUNT(*) - COUNT(DISTINCT exam_id), COUNT(*) - COUNT(exam_id)
FROM radiology_examinations
UNION ALL
SELECT 'radiology_reports', COUNT(*), COUNT(*) - COUNT(DISTINCT report_id), COUNT(*) - COUNT(report_id)
FROM radiology_reports
UNION ALL
SELECT 'surgical_procedures', COUNT(*), COUNT(*) - COUNT(DISTINCT procedure_id), COUNT(*) - COUNT(procedure_id)
FROM surgical_procedures
UNION ALL
SELECT 'discharge_records', COUNT(*), COUNT(*) - COUNT(DISTINCT record_id), COUNT(*) - COUNT(record_id)
FROM discharge_records
ORDER BY table_name;


\echo '=== 2. Foreign keys point to existing rows ==='

SELECT 'admissions.patient_id -> patients' AS foreign_key, COUNT(*) AS violations
FROM admissions c LEFT JOIN patients p ON p.patient_id = c.patient_id
WHERE p.patient_id IS NULL
UNION ALL
SELECT 'admissions.admitting_professional_id -> healthcare_professionals', COUNT(*)
FROM admissions c LEFT JOIN healthcare_professionals p ON p.professional_id = c.admitting_professional_id
WHERE p.professional_id IS NULL
UNION ALL
SELECT 'triage_assessments.admission_id -> admissions', COUNT(*)
FROM triage_assessments c LEFT JOIN admissions p ON p.admission_id = c.admission_id
WHERE p.admission_id IS NULL
UNION ALL
SELECT 'unit_stays.admission_id -> admissions', COUNT(*)
FROM unit_stays c LEFT JOIN admissions p ON p.admission_id = c.admission_id
WHERE p.admission_id IS NULL
UNION ALL
SELECT 'unit_stays.responsible_physician_id -> healthcare_professionals', COUNT(*)
FROM unit_stays c LEFT JOIN healthcare_professionals p ON p.professional_id = c.responsible_physician_id
WHERE p.professional_id IS NULL
UNION ALL
SELECT 'diagnoses.admission_id -> admissions', COUNT(*)
FROM diagnoses c LEFT JOIN admissions p ON p.admission_id = c.admission_id
WHERE p.admission_id IS NULL
UNION ALL
SELECT 'diagnoses.icd9_code -> icd9_dictionary', COUNT(*)
FROM diagnoses c LEFT JOIN icd9_dictionary p ON p.icd9_code = c.icd9_code
WHERE p.icd9_code IS NULL
UNION ALL
SELECT 'diagnoses.diagnosing_physician_id -> healthcare_professionals', COUNT(*)
FROM diagnoses c LEFT JOIN healthcare_professionals p ON p.professional_id = c.diagnosing_physician_id
WHERE p.professional_id IS NULL
UNION ALL
SELECT 'clinical_notes.admission_id -> admissions', COUNT(*)
FROM clinical_notes c LEFT JOIN admissions p ON p.admission_id = c.admission_id
WHERE p.admission_id IS NULL
UNION ALL
SELECT 'clinical_notes.professional_id -> healthcare_professionals', COUNT(*)
FROM clinical_notes c LEFT JOIN healthcare_professionals p ON p.professional_id = c.professional_id
WHERE p.professional_id IS NULL
UNION ALL
SELECT 'diagnostic_orders.patient_id -> patients', COUNT(*)
FROM diagnostic_orders c LEFT JOIN patients p ON p.patient_id = c.patient_id
WHERE p.patient_id IS NULL
UNION ALL
SELECT 'diagnostic_orders.admission_id -> admissions', COUNT(*)
FROM diagnostic_orders c LEFT JOIN admissions p ON p.admission_id = c.admission_id
WHERE p.admission_id IS NULL
UNION ALL
SELECT 'diagnostic_orders.requesting_physician_id -> healthcare_professionals', COUNT(*)
FROM diagnostic_orders c LEFT JOIN healthcare_professionals p ON p.professional_id = c.requesting_physician_id
WHERE p.professional_id IS NULL
UNION ALL
SELECT 'radiology_examinations.order_id -> diagnostic_orders', COUNT(*)
FROM radiology_examinations c LEFT JOIN diagnostic_orders p ON p.order_id = c.order_id
WHERE p.order_id IS NULL
UNION ALL
SELECT 'radiology_examinations.referring_physician_id -> healthcare_professionals', COUNT(*)
FROM radiology_examinations c LEFT JOIN healthcare_professionals p ON p.professional_id = c.referring_physician_id
WHERE p.professional_id IS NULL
UNION ALL
-- radiology_technician_id is allowed to be empty
SELECT 'radiology_examinations.radiology_technician_id -> healthcare_professionals', COUNT(*)
FROM radiology_examinations c LEFT JOIN healthcare_professionals p ON p.professional_id = c.radiology_technician_id
WHERE c.radiology_technician_id IS NOT NULL AND p.professional_id IS NULL
UNION ALL
SELECT 'radiology_reports.exam_id -> radiology_examinations', COUNT(*)
FROM radiology_reports c LEFT JOIN radiology_examinations p ON p.exam_id = c.exam_id
WHERE p.exam_id IS NULL
UNION ALL
SELECT 'radiology_reports.radiologist_id -> healthcare_professionals', COUNT(*)
FROM radiology_reports c LEFT JOIN healthcare_professionals p ON p.professional_id = c.radiologist_id
WHERE p.professional_id IS NULL
UNION ALL
SELECT 'surgical_procedures.admission_id -> admissions', COUNT(*)
FROM surgical_procedures c LEFT JOIN admissions p ON p.admission_id = c.admission_id
WHERE p.admission_id IS NULL
UNION ALL
SELECT 'surgical_procedures.professional_id -> healthcare_professionals', COUNT(*)
FROM surgical_procedures c LEFT JOIN healthcare_professionals p ON p.professional_id = c.professional_id
WHERE p.professional_id IS NULL
UNION ALL
SELECT 'discharge_records.admission_id -> admissions', COUNT(*)
FROM discharge_records c LEFT JOIN admissions p ON p.admission_id = c.admission_id
WHERE p.admission_id IS NULL
UNION ALL
SELECT 'discharge_records.responsible_physician_id -> healthcare_professionals', COUNT(*)
FROM discharge_records c LEFT JOIN healthcare_professionals p ON p.professional_id = c.responsible_physician_id
WHERE p.professional_id IS NULL
ORDER BY foreign_key;


\echo '=== 3. Every row came from a source (has a row in its source map table) ==='

SELECT 'patients' AS table_name, COUNT(*) AS rows_without_source
FROM patients t WHERE NOT EXISTS (SELECT 1 FROM patient_source_map m WHERE m.integrated_id = t.patient_id)
UNION ALL
SELECT 'healthcare_professionals', COUNT(*)
FROM healthcare_professionals t WHERE NOT EXISTS (SELECT 1 FROM professional_source_map m WHERE m.integrated_id = t.professional_id)
UNION ALL
SELECT 'icd9_dictionary', COUNT(*)
FROM icd9_dictionary t WHERE NOT EXISTS (SELECT 1 FROM icd9_source_map m WHERE m.integrated_id = t.icd9_code)
UNION ALL
SELECT 'admissions', COUNT(*)
FROM admissions t WHERE NOT EXISTS (SELECT 1 FROM admission_source_map m WHERE m.integrated_id = t.admission_id)
UNION ALL
SELECT 'triage_assessments', COUNT(*)
FROM triage_assessments t WHERE NOT EXISTS (SELECT 1 FROM triage_source_map m WHERE m.integrated_id = t.triage_id)
UNION ALL
SELECT 'unit_stays', COUNT(*)
FROM unit_stays t WHERE NOT EXISTS (SELECT 1 FROM unit_stay_source_map m WHERE m.integrated_id = t.unit_stay_id)
UNION ALL
SELECT 'diagnoses', COUNT(*)
FROM diagnoses t WHERE NOT EXISTS (SELECT 1 FROM diagnosis_source_map m WHERE m.integrated_id = t.diagnosis_id)
UNION ALL
SELECT 'clinical_notes', COUNT(*)
FROM clinical_notes t WHERE NOT EXISTS (SELECT 1 FROM note_source_map m WHERE m.integrated_id = t.note_id)
UNION ALL
SELECT 'diagnostic_orders', COUNT(*)
FROM diagnostic_orders t WHERE NOT EXISTS (SELECT 1 FROM order_source_map m WHERE m.integrated_id = t.order_id)
UNION ALL
SELECT 'radiology_examinations', COUNT(*)
FROM radiology_examinations t WHERE NOT EXISTS (SELECT 1 FROM exam_source_map m WHERE m.integrated_id = t.exam_id)
UNION ALL
SELECT 'radiology_reports', COUNT(*)
FROM radiology_reports t WHERE NOT EXISTS (SELECT 1 FROM report_source_map m WHERE m.integrated_id = t.report_id)
UNION ALL
SELECT 'surgical_procedures', COUNT(*)
FROM surgical_procedures t WHERE NOT EXISTS (SELECT 1 FROM procedure_source_map m WHERE m.integrated_id = t.procedure_id)
UNION ALL
SELECT 'discharge_records', COUNT(*)
FROM discharge_records t WHERE NOT EXISTS (SELECT 1 FROM discharge_source_map m WHERE m.integrated_id = t.record_id)
ORDER BY table_name;


\echo '=== 4. Clinical and time rules ==='

SELECT 1 AS check_no, 'Admission without an existing patient' AS rule, COUNT(*) AS violations
FROM admissions a
WHERE NOT EXISTS (SELECT 1 FROM patients p WHERE p.patient_id = a.patient_id)

UNION ALL
SELECT 2, 'Diagnosis without an existing admission', COUNT(*)
FROM diagnoses d
WHERE NOT EXISTS (SELECT 1 FROM admissions a WHERE a.admission_id = d.admission_id)

UNION ALL
SELECT 3, 'Diagnosis without an existing ICD-9 code', COUNT(*)
FROM diagnoses d
WHERE NOT EXISTS (SELECT 1 FROM icd9_dictionary i WHERE i.icd9_code = d.icd9_code)

UNION ALL
SELECT 4, 'Order patient is not the admission''s patient', COUNT(*)
FROM diagnostic_orders o
JOIN admissions a ON a.admission_id = o.admission_id
WHERE o.patient_id <> a.patient_id

UNION ALL
-- the import should never link rows from two different sources
SELECT 5, 'Admission and its patient come from different sources', COUNT(*)
FROM admissions a
JOIN admission_source_map am ON am.integrated_id = a.admission_id
JOIN patient_source_map pm ON pm.integrated_id = a.patient_id
WHERE am.source_id <> pm.source_id

UNION ALL
SELECT 6, 'Diagnosis and its admission come from different sources', COUNT(*)
FROM diagnoses d
JOIN diagnosis_source_map dm ON dm.integrated_id = d.diagnosis_id
JOIN admission_source_map am ON am.integrated_id = d.admission_id
WHERE dm.source_id <> am.source_id

UNION ALL
SELECT 7, 'Discharge time is not after admission time', COUNT(*)
FROM admissions
WHERE discharge_datetime <= admission_datetime

UNION ALL
SELECT 8, 'Unit exit time is not after unit entry time', COUNT(*)
FROM unit_stays
WHERE exit_datetime <= entry_datetime

UNION ALL
SELECT 9, 'Surgical procedure outside its admission', COUNT(*)
FROM surgical_procedures s
JOIN admissions a ON a.admission_id = s.admission_id
WHERE s.procedure_datetime < a.admission_datetime
   OR s.procedure_datetime > a.discharge_datetime

UNION ALL
SELECT 10, 'Radiology exam outside its admission', COUNT(*)
FROM radiology_examinations e
JOIN diagnostic_orders o ON o.order_id = e.order_id
JOIN admissions a ON a.admission_id = o.admission_id
WHERE e.exam_datetime < a.admission_datetime
   OR e.exam_datetime > a.discharge_datetime

UNION ALL
SELECT 11, 'Radiology exam before its order', COUNT(*)
FROM radiology_examinations e
JOIN diagnostic_orders o ON o.order_id = e.order_id
WHERE e.exam_datetime < o.request_datetime

UNION ALL
SELECT 12, 'Finished admission without a primary ICD-9 diagnosis', COUNT(*)
FROM admissions a
WHERE a.final_admission_status IN ('Discharged', 'Deceased')
  AND NOT EXISTS (
      SELECT 1 FROM diagnoses d
      JOIN icd9_dictionary i ON i.icd9_code = d.icd9_code
      WHERE d.admission_id = a.admission_id AND d.diagnosis_type = 'Primary'
  )

UNION ALL
SELECT 13, 'Admission status does not match discharge time', COUNT(*)
FROM admissions
WHERE (final_admission_status = 'Admitted') <> (discharge_datetime IS NULL)

UNION ALL
SELECT 14, 'Discharge record for a patient who is still admitted', COUNT(*)
FROM discharge_records r
JOIN admissions a ON a.admission_id = r.admission_id
WHERE a.final_admission_status = 'Admitted'

UNION ALL
SELECT 15, 'Discharge record time is not the admission discharge time', COUNT(*)
FROM discharge_records r
JOIN admissions a ON a.admission_id = r.admission_id
WHERE a.discharge_datetime IS NULL OR r.discharge_datetime <> a.discharge_datetime

UNION ALL
SELECT 16, 'Destination is Mortuary but patient did not die (or the opposite)', COUNT(*)
FROM discharge_records r
JOIN admissions a ON a.admission_id = r.admission_id
WHERE (r.discharge_destination = 'Mortuary') <> (a.final_admission_status = 'Deceased')

UNION ALL
SELECT 17, 'Deceased admission but the patient is not Deceased', COUNT(*)
FROM admissions a
JOIN patients p ON p.patient_id = a.patient_id
WHERE a.final_admission_status = 'Deceased' AND p.life_status <> 'Deceased'

UNION ALL
SELECT 18, 'Admission that starts after the patient died', COUNT(*)
FROM admissions death
JOIN admissions later ON later.patient_id = death.patient_id
WHERE death.final_admission_status = 'Deceased'
  AND later.admission_id <> death.admission_id
  AND later.admission_datetime >= death.discharge_datetime

ORDER BY check_no;


\echo '=== 5. Required values are not missing or blank ==='

SELECT 'admissions' AS table_name, COUNT(*) AS rows_missing_required_values
FROM admissions
WHERE patient_id IS NULL OR admitting_professional_id IS NULL OR admission_datetime IS NULL
   OR TRIM(admission_type) = '' OR admission_type IS NULL
   OR TRIM(reason_for_admission) = '' OR reason_for_admission IS NULL
   OR TRIM(final_admission_status) = '' OR final_admission_status IS NULL
UNION ALL
SELECT 'clinical_notes', COUNT(*)
FROM clinical_notes
WHERE admission_id IS NULL OR professional_id IS NULL
UNION ALL
SELECT 'diagnoses', COUNT(*)
FROM diagnoses
WHERE admission_id IS NULL OR diagnosing_physician_id IS NULL OR diagnosis_datetime IS NULL
   OR TRIM(icd9_code) = '' OR icd9_code IS NULL
   OR TRIM(diagnosis_type) = '' OR diagnosis_type IS NULL
UNION ALL
SELECT 'diagnostic_orders', COUNT(*)
FROM diagnostic_orders
WHERE patient_id IS NULL OR admission_id IS NULL OR requesting_physician_id IS NULL OR request_datetime IS NULL
   OR TRIM(requested_examination) = '' OR requested_examination IS NULL
   OR TRIM(order_status) = '' OR order_status IS NULL
UNION ALL
SELECT 'discharge_records', COUNT(*)
FROM discharge_records
WHERE admission_id IS NULL OR responsible_physician_id IS NULL OR discharge_datetime IS NULL
UNION ALL
SELECT 'healthcare_professionals', COUNT(*)
FROM healthcare_professionals
WHERE TRIM(full_name) = '' OR full_name IS NULL
   OR TRIM(role) = '' OR role IS NULL
UNION ALL
SELECT 'icd9_dictionary', COUNT(*)
FROM icd9_dictionary
WHERE TRIM(diagnosis_title) = '' OR diagnosis_title IS NULL
UNION ALL
SELECT 'patients', COUNT(*)
FROM patients
WHERE date_of_birth IS NULL
   OR TRIM(name) = '' OR name IS NULL
   OR TRIM(gender) = '' OR gender IS NULL
   OR TRIM(life_status) = '' OR life_status IS NULL
   OR TRIM(health_insurance_number) = '' OR health_insurance_number IS NULL
UNION ALL
SELECT 'radiology_examinations', COUNT(*)
FROM radiology_examinations
WHERE order_id IS NULL OR referring_physician_id IS NULL OR exam_datetime IS NULL
   OR TRIM(exam_type) = '' OR exam_type IS NULL
   OR TRIM(exam_status) = '' OR exam_status IS NULL
UNION ALL
SELECT 'radiology_reports', COUNT(*)
FROM radiology_reports
WHERE exam_id IS NULL OR radiologist_id IS NULL
UNION ALL
SELECT 'surgical_procedures', COUNT(*)
FROM surgical_procedures
WHERE admission_id IS NULL OR professional_id IS NULL OR procedure_datetime IS NULL
   OR TRIM(procedure_type) = '' OR procedure_type IS NULL
UNION ALL
SELECT 'triage_assessments', COUNT(*)
FROM triage_assessments
WHERE admission_id IS NULL OR assessment_datetime IS NULL
   OR TRIM(priority_level) = '' OR priority_level IS NULL
UNION ALL
SELECT 'unit_stays', COUNT(*)
FROM unit_stays
WHERE admission_id IS NULL OR responsible_physician_id IS NULL OR entry_datetime IS NULL
   OR TRIM(unit_type) = '' OR unit_type IS NULL
ORDER BY table_name;


\echo '=== 6. Category values and ranges ==='

SELECT 1 AS check_no, 'patients.gender' AS rule, COUNT(*) AS violations
FROM patients WHERE gender NOT IN ('Male', 'Female', 'Other')
UNION ALL
SELECT 2, 'patients.life_status', COUNT(*)
FROM patients WHERE life_status NOT IN ('Alive', 'Deceased')
UNION ALL
SELECT 3, 'healthcare_professionals.role', COUNT(*)
FROM healthcare_professionals WHERE role NOT IN ('Physician', 'Nurse', 'Technician')
UNION ALL
SELECT 4, 'admissions.admission_type', COUNT(*)
FROM admissions WHERE admission_type NOT IN ('Emergency', 'Urgent', 'Elective', 'Outpatient')
UNION ALL
SELECT 5, 'admissions.final_admission_status', COUNT(*)
FROM admissions WHERE final_admission_status NOT IN ('Admitted', 'Discharged', 'Deceased')
UNION ALL
SELECT 6, 'triage_assessments.priority_level', COUNT(*)
FROM triage_assessments WHERE priority_level NOT IN ('High', 'Medium', 'Low')
UNION ALL
SELECT 7, 'triage_assessments.pain_level (0 to 10)', COUNT(*)
FROM triage_assessments WHERE pain_level NOT BETWEEN 0 AND 10
UNION ALL
SELECT 8, 'triage_assessments.oxygen_saturation (0 to 100)', COUNT(*)
FROM triage_assessments WHERE oxygen_saturation NOT BETWEEN 0 AND 100
UNION ALL
SELECT 9, 'triage_assessments.heart_rate (0 or more)', COUNT(*)
FROM triage_assessments WHERE heart_rate < 0
UNION ALL
SELECT 10, 'unit_stays.unit_type', COUNT(*)
FROM unit_stays WHERE unit_type NOT IN ('ED', 'ICU', 'CCU', 'General Ward')
UNION ALL
SELECT 11, 'diagnoses.diagnosis_type', COUNT(*)
FROM diagnoses WHERE diagnosis_type NOT IN ('Primary', 'Secondary')
UNION ALL
SELECT 12, 'clinical_notes.note_type', COUNT(*)
FROM clinical_notes WHERE note_type NOT IN ('Admission Note', 'Progress Note', 'Discharge Summary')
UNION ALL
SELECT 13, 'diagnostic_orders.priority', COUNT(*)
FROM diagnostic_orders WHERE priority NOT IN ('Urgent', 'Routine')
UNION ALL
SELECT 14, 'diagnostic_orders.order_status', COUNT(*)
FROM diagnostic_orders WHERE order_status NOT IN ('Completed')
UNION ALL
SELECT 15, 'radiology_examinations.exam_status', COUNT(*)
FROM radiology_examinations WHERE exam_status NOT IN ('Completed')
UNION ALL
SELECT 16, 'discharge_records.discharge_destination', COUNT(*)
FROM discharge_records WHERE discharge_destination NOT IN ('Home', 'Rehabilitation', 'Mortuary')
ORDER BY check_no;


\echo '=== 7. Patients still have many admissions and admissions still have many diagnoses (for info) ==='

SELECT pm.source_id,
       s.continent,
       COUNT(DISTINCT pm.integrated_id) AS patients,
       COUNT(DISTINCT a.admission_id) AS admissions,
       COUNT(d.diagnosis_id) AS diagnoses
FROM patient_source_map pm
JOIN source_systems s ON s.source_id = pm.source_id
LEFT JOIN admissions a ON a.patient_id = pm.integrated_id
LEFT JOIN diagnoses d ON d.admission_id = a.admission_id
GROUP BY pm.source_id, s.continent
ORDER BY pm.source_id;

SELECT
    (SELECT COUNT(*) FROM (SELECT patient_id FROM admissions GROUP BY patient_id HAVING COUNT(*) > 1) x)
        AS patients_with_many_admissions,
    (SELECT MAX(n) FROM (SELECT COUNT(*) AS n FROM admissions GROUP BY patient_id) x)
        AS most_admissions_for_one_patient,
    (SELECT COUNT(*) FROM (SELECT admission_id FROM diagnoses GROUP BY admission_id HAVING COUNT(*) > 1) x)
        AS admissions_with_many_diagnoses,
    (SELECT MAX(n) FROM (SELECT COUNT(*) AS n FROM diagnoses GROUP BY admission_id) x)
        AS most_diagnoses_for_one_admission;


\echo '=== 8. Known limitations (for info) ==='

SELECT
    (SELECT COUNT(*) FROM admissions a
     WHERE a.final_admission_status IN ('Discharged', 'Deceased')
       AND NOT EXISTS (SELECT 1 FROM discharge_records r WHERE r.admission_id = a.admission_id))
        AS finished_admissions_without_discharge_record,
    (SELECT COUNT(*) FROM admissions WHERE final_admission_status = 'Admitted')
        AS admissions_still_open,
    (SELECT COUNT(*) FROM patients p
     WHERE p.life_status = 'Deceased'
       AND NOT EXISTS (SELECT 1 FROM admissions a
                       WHERE a.patient_id = p.patient_id AND a.final_admission_status = 'Deceased'))
        AS deceased_patients_without_deceased_admission;

-- same name and birth date in more than one source (we keep them as separate patients)
SELECT COUNT(*) AS possible_same_patient_in_two_sources
FROM (
    SELECT p.name, p.date_of_birth
    FROM patients p
    JOIN patient_source_map pm ON pm.integrated_id = p.patient_id
    GROUP BY p.name, p.date_of_birth
    HAVING COUNT(DISTINCT pm.source_id) > 1
) x;
