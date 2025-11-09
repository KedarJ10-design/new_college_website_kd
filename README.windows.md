Windows Quick Start — Run website with backend and MySQL

Follow these copy-paste PowerShell steps to run the project on Windows.

1) Install MySQL
- Download MySQL Installer for Windows and install the MySQL Server and the client tools.

2) Import schema and create user (run from repository root)
pwsh> mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS college_department_db;"
pwsh> mysql -u root -p -e "CREATE USER IF NOT EXISTS 'csdept_user'@'localhost' IDENTIFIED BY 'SecureP@ssw0rd2024'; GRANT ALL PRIVILEGES ON college_department_db.* TO 'csdept_user'@'localhost'; FLUSH PRIVILEGES;"
pwsh> mysql -u root -p college_department_db < .\database_design.sql

3) Create backend env
pwsh> cd .\backend
pwsh> copy .env.example .env
pwsh> notepad .env   # edit to set DB credentials if needed

4) Start backend
pwsh> cd ..\backend
pwsh> npm install
pwsh> npm start

5) Start frontend (Vite)
pwsh> cd ..\"college-department-website KD"
pwsh> npm install
pwsh> npm run dev

6) Verify
- Backend: http://localhost:5000/
- Faculty API: http://localhost:5000/api/faculty
- Frontend: Vite URL printed by npm run dev (default http://localhost:5173)

If you prefer an automated script, run .\setup_script.ps1 from the repository root and follow its prompts.
