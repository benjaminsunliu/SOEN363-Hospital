# Hospital data integration

## Integrated schema

The Phase 1 clinical tables remain in [schema.sql](schema.sql).
[integration_schema.sql](integration_schema.sql) adds `Source_Systems` and one
mapping table per clinical table. Each mapping links a source and original ID
to an integrated ID; `Source_Systems` records the continent.

PostgreSQL generates integrated IDs, and foreign keys use those IDs. Patients
from different sources remain separate, even when their names or original IDs
match. ICD-9 codes are shared only when their definitions agree.

## Run locally

Run these commands in PowerShell from the project folder. PostgreSQL must be
running, and `psql` and `createdb` must be available on your PATH.

1. Install the Python dependencies:

   ```powershell
   python -m pip install -r requirements.txt
   ```

2. Set your PostgreSQL user. If it requires a password, enter it securely for
   this PowerShell session:

   ```powershell
   $env:PGUSER = "postgres"  # Replace with your PostgreSQL user if needed.
   $env:PGPASSWORD = [System.Net.NetworkCredential]::new("", (Read-Host "PostgreSQL password" -AsSecureString)).Password
   ```

3. Create a fresh database and apply the three schema files once, in this order.
   Stop if a command fails. Do not load `data.sql`; its ICD-9 definitions can
   conflict with the sources.

   ```powershell
   createdb -h 127.0.0.1 hospital_phase2
   psql -h 127.0.0.1 -d hospital_phase2 -v ON_ERROR_STOP=1 -f schema.sql
   psql -h 127.0.0.1 -d hospital_phase2 -v ON_ERROR_STOP=1 -f integration_schema.sql
   psql -h 127.0.0.1 -d hospital_phase2 -v ON_ERROR_STOP=1 -f integrity.sql
   ```

   If `hospital_phase2` already exists from an earlier run, start fresh with
   `dropdb -h 127.0.0.1 hospital_phase2` first.

4. Load, clean and import the data:

   ```powershell
   python main.py --database hospital_phase2
   ```

   The import is transactional. Reruns update mapped rows and insert new rows;
   they do not delete rows missing from the current input. If any row breaks a
   rule in `integrity.sql`, the whole import is rolled back and the error says
   which rule and row.

5. Inspect the tables and patient counts by source:

   ```powershell
   psql -h 127.0.0.1 -d hospital_phase2 -c '\dt'
   psql -h 127.0.0.1 -d hospital_phase2 -c "SELECT source_id, COUNT(*) FROM patient_source_map GROUP BY source_id ORDER BY source_id;"
   ```

6. Run the Task 5 validation queries and the integrity tests, saving their output:

   ```powershell
   psql -h 127.0.0.1 -d hospital_phase2 -f validation.sql > validation_output.txt
   psql -h 127.0.0.1 -d hospital_phase2 -f integrity_tests.sql *> integrity_tests_output.txt
   ```

   All the checks in `validation_output.txt` should be 0, and every test in
   `integrity_tests_output.txt` should print an `ERROR`. Each test is rolled
   back, so the tests don't change the data.

7. Run the Task 6 demonstration queries, then rerun the 20 Phase 1 queries in
   [Queries/](Queries/), saving their output:

   ```powershell
   psql -h 127.0.0.1 -d hospital_phase2 -P border=2 -f task6.sql > task6_output.txt
   1..20 | ForEach-Object { "=== Query $_ ==="; psql -h 127.0.0.1 -d hospital_phase2 -P border=2 -f "Queries/q$_.sql"; "" } > phase1_rerun_output.txt
   ```

8. If you set a password, remove it from this session when finished:

   ```powershell
   Remove-Item Env:\PGPASSWORD
   ```
