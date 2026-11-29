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

3. Create a fresh database and apply both schemas once. Stop if a command fails.
   Do not load `data.sql`; its ICD-9 definitions can conflict with the sources.

   ```powershell
   createdb -h 127.0.0.1 hospital_phase2
   psql -h 127.0.0.1 -d hospital_phase2 -v ON_ERROR_STOP=1 -f schema.sql
   psql -h 127.0.0.1 -d hospital_phase2 -v ON_ERROR_STOP=1 -f integration_schema.sql
   ```

4. Load, clean and import the data:

   ```powershell
   python main.py --database hospital_phase2
   ```

   The import is transactional. Reruns update mapped rows and insert new rows;
   they do not delete rows missing from the current input.

5. Inspect the tables and patient counts by source:

   ```powershell
   psql -h 127.0.0.1 -d hospital_phase2 -c '\dt'
   psql -h 127.0.0.1 -d hospital_phase2 -c "SELECT source_id, COUNT(*) FROM patient_source_map GROUP BY source_id ORDER BY source_id;"
   ```

6. If you set a password, remove it from this session when finished:

   ```powershell
   Remove-Item Env:\PGPASSWORD
   ```
