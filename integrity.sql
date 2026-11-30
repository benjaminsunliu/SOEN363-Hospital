-- Task 5: extra integrity rules.
-- Run after schema.sql and integration_schema.sql, and before main.py.
-- schema.sql already has the primary keys, foreign keys, NOT NULLs and some CHECKs.
-- This file adds the rules that are missing.

-- 1. Allowed values for the category columns
-- a NULL still passes a CHECK, so optional columns can stay empty

ALTER TABLE patients
    ADD CONSTRAINT chk_patients_gender
        CHECK (gender IN ('Male', 'Female', 'Other'));

ALTER TABLE healthcare_professionals
    ADD CONSTRAINT chk_professionals_role
        CHECK (role IN ('Physician', 'Nurse', 'Technician'));

ALTER TABLE admissions
    ADD CONSTRAINT chk_admissions_type
        CHECK (admission_type IN ('Emergency', 'Urgent', 'Elective', 'Outpatient')),
    ADD CONSTRAINT chk_admissions_status
        CHECK (final_admission_status IN ('Admitted', 'Discharged', 'Deceased')),
    -- only an admission that is still 'Admitted' can have no discharge time
    ADD CONSTRAINT chk_admissions_status_discharge
        CHECK ((final_admission_status = 'Admitted') = (discharge_datetime IS NULL));

ALTER TABLE triage_assessments
    ADD CONSTRAINT chk_triage_priority
        CHECK (priority_level IN ('High', 'Medium', 'Low')),
    ADD CONSTRAINT chk_triage_heart_rate
        CHECK (heart_rate >= 0);

ALTER TABLE clinical_notes
    ADD CONSTRAINT chk_notes_type
        CHECK (note_type IN ('Admission Note', 'Progress Note', 'Discharge Summary'));

ALTER TABLE diagnostic_orders
    ADD CONSTRAINT chk_orders_priority
        CHECK (priority IN ('Urgent', 'Routine')),
    ADD CONSTRAINT chk_orders_status
        CHECK (order_status IN ('Completed'));

ALTER TABLE radiology_examinations
    ADD CONSTRAINT chk_exams_status
        CHECK (exam_status IN ('Completed'));

ALTER TABLE discharge_records
    ADD CONSTRAINT chk_discharge_destination
        CHECK (discharge_destination IN ('Home', 'Rehabilitation', 'Mortuary'));


-- 2. Diagnostic orders store both patient_id and admission_id.
-- This foreign key on both columns makes sure they point to the same patient.

ALTER TABLE admissions
    ADD CONSTRAINT uq_admissions_admission_patient UNIQUE (admission_id, patient_id);

ALTER TABLE diagnostic_orders
    ADD CONSTRAINT fk_orders_admission_patient
        FOREIGN KEY (admission_id, patient_id)
        REFERENCES admissions (admission_id, patient_id);


-- 3. Indexes so the trigger checks below don't have to scan whole tables

CREATE INDEX idx_admissions_patient ON admissions (patient_id);
CREATE INDEX idx_procedures_admission ON surgical_procedures (admission_id);
CREATE INDEX idx_orders_admission ON diagnostic_orders (admission_id);


-- 4. Triggers for rules that need more than one table.
-- The primary diagnosis rule isn't a trigger since admissions get inserted
-- before diagnoses, so it's checked in load_and_clean.py and validation.sql.

-- Surgical procedures have to happen during their admission.
-- (if the admission has no discharge time yet, comparing with NULL is never true,
-- so only the start of the admission is checked)
CREATE FUNCTION check_procedure() RETURNS trigger AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM admissions
        WHERE admission_id = NEW.admission_id
          AND (NEW.procedure_datetime < admission_datetime
               OR NEW.procedure_datetime > discharge_datetime)
    ) THEN
        RAISE EXCEPTION 'Procedure % is outside admission %', NEW.procedure_id, NEW.admission_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_procedure
BEFORE INSERT OR UPDATE ON surgical_procedures
FOR EACH ROW EXECUTE FUNCTION check_procedure();

-- Radiology exams have to happen after their order and during the order's admission.
CREATE FUNCTION check_exam() RETURNS trigger AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM diagnostic_orders o
        JOIN admissions a ON a.admission_id = o.admission_id
        WHERE o.order_id = NEW.order_id
          AND (NEW.exam_datetime < o.request_datetime
               OR NEW.exam_datetime < a.admission_datetime
               OR NEW.exam_datetime > a.discharge_datetime)
    ) THEN
        RAISE EXCEPTION 'Exam % is before its order or outside its admission', NEW.exam_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_exam
BEFORE INSERT OR UPDATE ON radiology_examinations
FOR EACH ROW EXECUTE FUNCTION check_exam();

-- The discharge record has to match its admission: the admission is finished,
-- the discharge times are the same, and the destination is Mortuary only if the patient died.
CREATE FUNCTION check_discharge_record() RETURNS trigger AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM admissions
        WHERE admission_id = NEW.admission_id
          AND (final_admission_status = 'Admitted'
               OR NEW.discharge_datetime <> discharge_datetime
               OR (NEW.discharge_destination = 'Mortuary') <> (final_admission_status = 'Deceased'))
    ) THEN
        RAISE EXCEPTION 'Discharge record % does not match admission %', NEW.record_id, NEW.admission_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_discharge_record
BEFORE INSERT OR UPDATE ON discharge_records
FOR EACH ROW EXECUTE FUNCTION check_discharge_record();

-- Admissions:
--  * a Deceased admission needs a Deceased patient
--  * the patient can't have an admission that starts after they died
--  * if an admission's times or status change, its procedures, exams and
--    discharge record still have to match (on an insert there are none yet)
CREATE FUNCTION check_admission() RETURNS trigger AS $$
BEGIN
    IF NEW.final_admission_status = 'Deceased' AND EXISTS (
        SELECT 1 FROM patients
        WHERE patient_id = NEW.patient_id AND life_status <> 'Deceased'
    ) THEN
        RAISE EXCEPTION 'Admission % is Deceased but patient % is not', NEW.admission_id, NEW.patient_id;
    END IF;

    -- this admission starts after another admission where the patient died
    IF EXISTS (
        SELECT 1 FROM admissions
        WHERE patient_id = NEW.patient_id
          AND admission_id <> NEW.admission_id
          AND final_admission_status = 'Deceased'
          AND NEW.admission_datetime >= discharge_datetime
    ) THEN
        RAISE EXCEPTION 'Admission % starts after patient % died', NEW.admission_id, NEW.patient_id;
    END IF;

    -- the patient died in this admission, but another admission starts later
    IF NEW.final_admission_status = 'Deceased' AND EXISTS (
        SELECT 1 FROM admissions
        WHERE patient_id = NEW.patient_id
          AND admission_id <> NEW.admission_id
          AND admission_datetime >= NEW.discharge_datetime
    ) THEN
        RAISE EXCEPTION 'Patient % has an admission after they died in admission %', NEW.patient_id, NEW.admission_id;
    END IF;

    IF EXISTS (
        SELECT 1 FROM surgical_procedures
        WHERE admission_id = NEW.admission_id
          AND (procedure_datetime < NEW.admission_datetime
               OR procedure_datetime > NEW.discharge_datetime)
    ) THEN
        RAISE EXCEPTION 'Admission % would have a procedure outside its time', NEW.admission_id;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM radiology_examinations e
        JOIN diagnostic_orders o ON o.order_id = e.order_id
        WHERE o.admission_id = NEW.admission_id
          AND (e.exam_datetime < NEW.admission_datetime
               OR e.exam_datetime > NEW.discharge_datetime)
    ) THEN
        RAISE EXCEPTION 'Admission % would have an exam outside its time', NEW.admission_id;
    END IF;

    IF EXISTS (
        SELECT 1 FROM discharge_records
        WHERE admission_id = NEW.admission_id
          AND (NEW.final_admission_status = 'Admitted'
               OR discharge_datetime <> NEW.discharge_datetime
               OR (discharge_destination = 'Mortuary') <> (NEW.final_admission_status = 'Deceased'))
    ) THEN
        RAISE EXCEPTION 'Admission % would not match its discharge record', NEW.admission_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_admission
BEFORE INSERT OR UPDATE ON admissions
FOR EACH ROW EXECUTE FUNCTION check_admission();

-- Patients: a patient with a Deceased admission can't be changed back to Alive.
CREATE FUNCTION check_patient() RETURNS trigger AS $$
BEGIN
    IF NEW.life_status <> 'Deceased' AND EXISTS (
        SELECT 1 FROM admissions
        WHERE patient_id = NEW.patient_id AND final_admission_status = 'Deceased'
    ) THEN
        RAISE EXCEPTION 'Patient % has a Deceased admission but is not Deceased', NEW.patient_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_patient
BEFORE UPDATE ON patients
FOR EACH ROW EXECUTE FUNCTION check_patient();
