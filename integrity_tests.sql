-- Task 5: tests that try to break each rule. Every test should print an ERROR.
-- Run after main.py:
--
--   psql -h 127.0.0.1 -d hospital_phase2 -f integrity_tests.sql > integrity_tests_output.txt 2>&1
--
-- Each test is inside BEGIN ... ROLLBACK, so nothing is saved.


\echo '--- T1. Primary key has to be unique (copy an existing admission)'
BEGIN;
INSERT INTO admissions
SELECT * FROM admissions ORDER BY admission_id LIMIT 1;
ROLLBACK;

\echo '--- T2. Admission has to belong to an existing patient'
BEGIN;
-- pick an admission with no orders, so the patients foreign key is the one that fails
UPDATE admissions SET patient_id = -1
WHERE admission_id = (
    SELECT MIN(a.admission_id) FROM admissions a
    WHERE NOT EXISTS (SELECT 1 FROM diagnostic_orders o WHERE o.admission_id = a.admission_id)
);
ROLLBACK;

\echo '--- T3. Diagnosis has to use an existing ICD-9 code'
BEGIN;
UPDATE diagnoses SET icd9_code = 'NOPE'
WHERE diagnosis_id = (SELECT MIN(diagnosis_id) FROM diagnoses);
ROLLBACK;

\echo '--- T4. Order patient has to be the admission patient'
BEGIN;
UPDATE diagnostic_orders
SET patient_id = (SELECT MAX(patient_id) FROM patients)
WHERE order_id = (
    SELECT MIN(order_id) FROM diagnostic_orders
    WHERE patient_id <> (SELECT MAX(patient_id) FROM patients)
);
ROLLBACK;

\echo '--- T5. Discharge has to be after admission'
BEGIN;
-- pick an admission with no procedures, exams or discharge record, so the
-- CHECK constraint is what fails (the trigger runs first and would catch those)
UPDATE admissions SET discharge_datetime = admission_datetime - INTERVAL '1 hour'
WHERE admission_id = (
    SELECT MIN(a.admission_id) FROM admissions a
    WHERE a.final_admission_status = 'Discharged'
      AND NOT EXISTS (SELECT 1 FROM surgical_procedures s WHERE s.admission_id = a.admission_id)
      AND NOT EXISTS (SELECT 1 FROM diagnostic_orders o WHERE o.admission_id = a.admission_id)
      AND NOT EXISTS (SELECT 1 FROM discharge_records r WHERE r.admission_id = a.admission_id)
);
ROLLBACK;

\echo '--- T6. Unit exit has to be after unit entry'
BEGIN;
UPDATE unit_stays SET exit_datetime = entry_datetime - INTERVAL '1 hour'
WHERE unit_stay_id = (SELECT MIN(unit_stay_id) FROM unit_stays);
ROLLBACK;

\echo '--- T7. Procedure has to be during the admission'
BEGIN;
UPDATE surgical_procedures s SET procedure_datetime = a.admission_datetime - INTERVAL '1 day'
FROM admissions a
WHERE a.admission_id = s.admission_id
  AND s.procedure_id = (SELECT MIN(procedure_id) FROM surgical_procedures);
ROLLBACK;

\echo '--- T8. Radiology exam has to be during the admission'
BEGIN;
-- move an exam to one day after its admission ended
UPDATE radiology_examinations e SET exam_datetime = a.discharge_datetime + INTERVAL '1 day'
FROM diagnostic_orders o
JOIN admissions a ON a.admission_id = o.admission_id
WHERE o.order_id = e.order_id
  AND a.discharge_datetime IS NOT NULL
  AND e.exam_id = (
      SELECT MIN(e2.exam_id)
      FROM radiology_examinations e2
      JOIN diagnostic_orders o2 ON o2.order_id = e2.order_id
      JOIN admissions a2 ON a2.admission_id = o2.admission_id
      WHERE a2.discharge_datetime IS NOT NULL
  );
ROLLBACK;

\echo '--- T9. Deceased admission needs a Deceased patient'
BEGIN;
-- pick a finished admission of a patient who is still Alive
UPDATE admissions SET final_admission_status = 'Deceased'
WHERE admission_id = (
    SELECT MIN(a.admission_id)
    FROM admissions a
    JOIN patients p ON p.patient_id = a.patient_id
    WHERE a.final_admission_status = 'Discharged' AND p.life_status = 'Alive'
);
ROLLBACK;

\echo '--- T10. Admission status has to match the discharge time'
BEGIN;
-- pick an admission with no discharge record, so the CHECK constraint is what fails
UPDATE admissions SET final_admission_status = 'Admitted'
WHERE admission_id = (
    SELECT MIN(a.admission_id) FROM admissions a
    WHERE a.final_admission_status = 'Discharged'
      AND NOT EXISTS (SELECT 1 FROM discharge_records r WHERE r.admission_id = a.admission_id)
);
ROLLBACK;

\echo '--- T11. Destination can only be Mortuary if the patient died'
BEGIN;
UPDATE discharge_records SET discharge_destination = 'Mortuary'
WHERE record_id = (
    SELECT MIN(r.record_id)
    FROM discharge_records r
    JOIN admissions a ON a.admission_id = r.admission_id
    WHERE a.final_admission_status = 'Discharged'
);
ROLLBACK;

\echo '--- T12. Discharge record time has to match the admission discharge time'
BEGIN;
UPDATE discharge_records SET discharge_datetime = discharge_datetime + INTERVAL '1 day'
WHERE record_id = (SELECT MIN(record_id) FROM discharge_records);
ROLLBACK;

\echo '--- T13. Patient with a Deceased admission cannot be changed to Alive'
BEGIN;
UPDATE patients SET life_status = 'Alive'
WHERE patient_id = (
    SELECT MIN(patient_id) FROM admissions WHERE final_admission_status = 'Deceased'
);
ROLLBACK;

\echo '--- T14. Gender has to be an allowed value'
BEGIN;
UPDATE patients SET gender = 'Unknown'
WHERE patient_id = (SELECT MIN(patient_id) FROM patients);
ROLLBACK;

\echo '--- T15. Admission type has to be an allowed value'
BEGIN;
UPDATE admissions SET admission_type = 'Walk-in'
WHERE admission_id = (SELECT MIN(admission_id) FROM admissions);
ROLLBACK;

\echo '--- T16. Patient name is required'
BEGIN;
UPDATE patients SET name = NULL
WHERE patient_id = (SELECT MIN(patient_id) FROM patients);
ROLLBACK;

\echo '--- T17. Changing an admission start time cannot leave a procedure outside it'
BEGIN;
-- move the admission start to just after one of its procedures
UPDATE admissions a SET admission_datetime = s.procedure_datetime + INTERVAL '1 minute'
FROM surgical_procedures s
WHERE s.admission_id = a.admission_id
  AND s.procedure_id = (
      SELECT MIN(s2.procedure_id)
      FROM surgical_procedures s2
      JOIN admissions a2 ON a2.admission_id = s2.admission_id
      WHERE a2.discharge_datetime > s2.procedure_datetime + INTERVAL '1 minute'
  );
ROLLBACK;
