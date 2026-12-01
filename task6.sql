-- Task 6: demonstrate the integrated database.

-- Run after main.py:
--   psql -h 127.0.0.1 -d hospital_phase2 -P border=2 -f task6.sql > task6_output.txt




\echo '=== 6.1 Patient and admission counts by source and continent ==='


-- This counts the source records and the distinct integrated IDs for patients and admissions in each source
-- Both numbers match because no records were merged across sources

SELECT s.source_id,
       s.continent,
       p.source_patient_records,
       
       
       
       
       p.integrated_patients,
       a.source_admission_records,
       a.integrated_admissions

FROM Source_Systems s

JOIN (
    SELECT source_id,
           COUNT(*) AS source_patient_records,
           COUNT(DISTINCT integrated_id) AS integrated_patients
    FROM patient_source_map
   
   
   
    GROUP BY source_id
) p ON p.source_id = s.source_id

    JOIN (
        
         SELECT source_id,
           COUNT(*) AS source_admission_records,
           COUNT(DISTINCT integrated_id) AS integrated_admissions
    FROM admission_source_map
    GROUP BY source_id


) a ON a.source_id = s.source_id

ORDER BY s.source_id;



SELECT (SELECT COUNT(*) FROM patients)   AS total_patients,
       (SELECT COUNT(*) FROM admissions) AS total_admissions;




\echo '=== 6.2 Admission counts by standardized admission type across continents ==='


-- This links each admission to its continent through the mapping table, then counts by type

SELECT s.continent,
       a.admission_type,
       COUNT(*) AS admissions

FROM admissions a


JOIN admission_source_map m  ON m.integrated_id = a.admission_id
JOIN Source_Systems s        ON s.source_id = m.source_id

GROUP BY s.continent, a.admission_type
ORDER BY s.continent, admissions DESC;




\echo '=== 6.3 Most frequently assigned primary ICD-9 diagnosis by continent ==='


-- This counts primary diagnoses per continent and code, then keeps the top one
-- RANK is used so ties are kept

WITH primary_counts AS (

    SELECT s.continent,
           d.icd9_code,
           i.diagnosis_title,
           COUNT(*) AS times_assigned,
           RANK() OVER (PARTITION BY s.continent ORDER BY COUNT(*) DESC) AS rnk

    FROM diagnoses d
    JOIN diagnosis_source_map m  ON m.integrated_id = d.diagnosis_id
            
            
            JOIN Source_Systems s        ON s.source_id = m.source_id
    JOIN icd9_dictionary i       ON i.icd9_code = d.icd9_code

    WHERE d.diagnosis_type = 'Primary'
    GROUP BY s.continent, d.icd9_code, i.diagnosis_title
)

SELECT continent, icd9_code, diagnosis_title, times_assigned


    FROM primary_counts
WHERE rnk = 1
ORDER BY continent;




\echo '=== 6.4 Average completed admission duration by continent ==='


-- This averages discharge time minus admission time, only for completed admissions

SELECT s.continent,
       COUNT(*) AS completed_admissions,
       
       
       justify_interval(AVG(a.discharge_datetime - a.admission_datetime))  AS avg_duration,
       ROUND(AVG(EXTRACT(EPOCH FROM a.discharge_datetime - a.admission_datetime)) / 86400, 2) AS avg_days

FROM admissions a
JOIN admission_source_map m  ON m.integrated_id = a.admission_id
JOIN Source_Systems s        ON s.source_id = m.source_id

WHERE a.discharge_datetime IS NOT NULL

GROUP BY s.continent
ORDER BY s.continent;




\echo '=== 6.5 Evidence that duplicate source identifiers were resolved ==='


-- This counts the original patient IDs used by more than one source, and how many integrated patients they became

SELECT COUNT(*)                 AS reused_source_ids,
       SUM(sources)             AS source_records,
       SUM(integrated_patients) AS integrated_patients

FROM (
    SELECT source_identifier,
           COUNT(*) AS sources,
           COUNT(DISTINCT integrated_id) AS integrated_patients
    FROM patient_source_map
    GROUP BY source_identifier
    HAVING COUNT(*) > 1
) reused;



-- This shows original ID 11809, which is a different person in each of the four sources

SELECT m.source_id,
       s.continent,
       m.source_identifier AS original_id,
       m.integrated_id,
       p.name,
       p.date_of_birth

FROM patient_source_map m
JOIN Source_Systems s  ON s.source_id = m.source_id
JOIN patients p        ON p.patient_id = m.integrated_id

WHERE m.source_identifier = '11809'
ORDER BY m.source_id;



-- This checks that no integrated patient comes from more than one source record (should be 0)

SELECT COUNT(*) AS integrated_patients_with_multiple_sources
FROM (
    SELECT integrated_id
    FROM patient_source_map
    GROUP BY integrated_id
    HAVING COUNT(*) > 1
) shared;




\echo '=== 6.6 Integrity checks for orphaned records and invalid chronology ==='


-- Each check counts the rows that break a rule, so every count should be 0

SELECT 'admissions without patient' AS check_name, COUNT(*) AS violations
FROM admissions a
WHERE NOT EXISTS (SELECT 1 FROM patients p WHERE p.patient_id = a.patient_id)

UNION ALL

SELECT 'diagnoses without admission', COUNT(*)
FROM diagnoses d
WHERE NOT EXISTS (SELECT 1 FROM admissions a WHERE a.admission_id = d.admission_id)

UNION ALL

SELECT 'diagnoses without ICD-9 entry', COUNT(*)
FROM diagnoses d
WHERE NOT EXISTS (SELECT 1 FROM icd9_dictionary i WHERE i.icd9_code = d.icd9_code)

UNION ALL

SELECT 'unit stays without admission', COUNT(*)
FROM unit_stays u
WHERE NOT EXISTS (SELECT 1 FROM admissions a WHERE a.admission_id = u.admission_id)

UNION ALL

SELECT 'radiology exams without order', COUNT(*)
FROM radiology_examinations r
WHERE NOT EXISTS (SELECT 1 FROM diagnostic_orders o WHERE o.order_id = r.order_id)

UNION ALL

SELECT 'radiology reports without exam', COUNT(*)
FROM radiology_reports rr
WHERE NOT EXISTS (SELECT 1 FROM radiology_examinations r WHERE r.exam_id = rr.exam_id)

UNION ALL

SELECT 'integrated patients with no source mapping', COUNT(*)
FROM patients p
WHERE NOT EXISTS (SELECT 1 FROM patient_source_map m WHERE m.integrated_id = p.patient_id)

UNION ALL

SELECT 'discharge before admission', COUNT(*)
FROM admissions
WHERE discharge_datetime <= admission_datetime

UNION ALL

SELECT 'unit exit before entry', COUNT(*)
FROM unit_stays
WHERE exit_datetime <= entry_datetime

UNION ALL

SELECT 'radiology exam outside admission', COUNT(*)

FROM radiology_examinations r
JOIN diagnostic_orders o  ON o.order_id = r.order_id
JOIN admissions a         ON a.admission_id = o.admission_id
WHERE r.exam_datetime < a.admission_datetime
   OR (a.discharge_datetime IS NOT NULL AND r.exam_datetime > a.discharge_datetime)

UNION ALL

SELECT 'surgery outside admission', COUNT(*)
FROM surgical_procedures s
JOIN admissions a  ON a.admission_id = s.admission_id
WHERE s.procedure_datetime < a.admission_datetime
   OR (a.discharge_datetime IS NOT NULL AND s.procedure_datetime > a.discharge_datetime)

UNION ALL

SELECT 'unit stay outside admission', COUNT(*)


FROM unit_stays u
JOIN admissions a  ON a.admission_id = u.admission_id
WHERE u.entry_datetime < a.admission_datetime
   OR (a.discharge_datetime IS NOT NULL AND (u.exit_datetime IS NULL OR u.exit_datetime > a.discharge_datetime));