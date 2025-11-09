<#
.SYNOPSIS
  Windows setup script to create MySQL database, import schema, create env files, install dependencies and optionally start servers.

USAGE
  Run in PowerShell (run as Administrator if you need to start services):
    .\setup_script.ps1

NOTES
  - This script requires the MySQL client (mysql.exe) to be in PATH.
  - It will prompt for the MySQL root password. Leave empty if none.
  - Review the commands before approving execution.
#>

Param()

Function Write-Info($m) { Write-Host "[INFO] $m" -ForegroundColor Cyan }
Function Write-Success($m) { Write-Host "[OK]   $m" -ForegroundColor Green }
Function Write-Warn($m) { Write-Host "[WARN] $m" -ForegroundColor Yellow }
Function Write-Err($m) { Write-Host "[ERR]  $m" -ForegroundColor Red }

Write-Info "Starting Windows setup helper for College Department Website"

# Check mysql client
$mysql = Get-Command mysql -ErrorAction SilentlyContinue
if (-not $mysql) {
    Write-Warn "mysql client not found in PATH. Please install MySQL and add mysql.exe to PATH, or run schema import manually."
    $proceed = Read-Host "Continue without importing schema? (y/n)"
    if ($proceed -ne 'y') { Write-Err "Aborting."; exit 1 }
}

# Prompt for root password (can be left blank)
$rootPass = Read-Host -AsSecureString "MySQL root password (leave blank if none)"
$rootPassPlain = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($rootPass))

# Ask whether to create DB and user
$createDb = Read-Host "Create database 'college_department_db' and user 'csdept_user'? (y/n)"
if ($createDb -eq 'y' -and $mysql) {
    Write-Info "Creating database and user..."
    $commands = @"
CREATE DATABASE IF NOT EXISTS college_department_db;
CREATE USER IF NOT EXISTS 'csdept_user'@'localhost' IDENTIFIED BY 'SecureP@ssw0rd2024';
GRANT ALL PRIVILEGES ON college_department_db.* TO 'csdept_user'@'localhost';
FLUSH PRIVILEGES;
"@

    # Run mysql with commands
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "mysql"
    $psi.Arguments = "-u root" + (if ($rootPassPlain) { " -p$rootPassPlain" } else { "" }) + " -e `"$commands`""
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $p = [System.Diagnostics.Process]::Start($psi)
    $null = $p.StandardOutput.ReadToEnd(); $err = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    if ($p.ExitCode -ne 0) { Write-Err "mysql returned error:`n$err" } else { Write-Success "Database and user created." }
}

# Import schema
if ($mysql) {
    $import = Read-Host "Import schema from database_design.sql into college_department_db? (y/n)"
    if ($import -eq 'y') {
        if (-Not (Test-Path .\database_design.sql)) { Write-Err "database_design.sql not found in repository root"; exit 1 }
        Write-Info "Importing schema (this may take a few seconds)..."
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = "mysql"
        $psi.Arguments = "-u root" + (if ($rootPassPlain) { " -p$rootPassPlain" } else { "" }) + " college_department_db"
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $p = [System.Diagnostics.Process]::Start($psi)
        Get-Content .\database_design.sql | ForEach-Object { $p.StandardInput.WriteLine($_) }
        $p.StandardInput.Close()
        $null = $p.StandardOutput.ReadToEnd(); $err = $p.StandardError.ReadToEnd()
        $p.WaitForExit()
        if ($p.ExitCode -ne 0) { Write-Err "Import failed: $err" } else { Write-Success "Schema imported successfully." }
    }
}

# Create backend .env if missing
if (-Not (Test-Path .\backend\.env)) {
    Write-Info "Creating backend\.env from template"
    $envContent = @"
DB_HOST=localhost
DB_USER=csdept_user
DB_PASSWORD=SecureP@ssw0rd2024
DB_NAME=college_department_db
PORT=5000
FRONTEND_URL=http://localhost:5173
JWT_SECRET=change-me-in-production
"@
    New-Item -Path .\backend\.env -ItemType File -Force -Value $envContent | Out-Null
    Write-Success "Created backend/.env (edit to set secure values)"
} else { Write-Warn "backend/.env already exists, skipping." }

# Create frontend .env if missing
if (-Not (Test-Path .\"college-department-website KD"\ .env)) {
    # For Vite app (uses .env)
    $frontendPath = Join-Path -Path (Get-Location) -ChildPath 'college-department-website KD'
    if (Test-Path $frontendPath) {
        $envFile = Join-Path $frontendPath '.env'
        if (-Not (Test-Path $envFile)) {
            Write-Info "Creating frontend .env"
            $fe = @"
REACT_APP_API_URL=http://localhost:5000/api
REACT_APP_SITE_TITLE=Computer Science Department
"@
            New-Item -Path $envFile -ItemType File -Force -Value $fe | Out-Null
            Write-Success "Created frontend .env"
        } else { Write-Warn "Frontend .env already exists, skipping." }
    }
}

# Install dependencies
Write-Info "Installing backend dependencies (npm install)"
Push-Location .\backend
npm install
Pop-Location

if (Test-Path .\"college-department-website KD") {
    Write-Info "Installing frontend dependencies (npm install)"
    Push-Location .\"college-department-website KD"
    npm install
    Pop-Location
}

# Optionally start servers
$start = Read-Host "Start backend and frontend now? (y/n)"
if ($start -eq 'y') {
    Write-Info "Starting backend (in background)..."
    $backendPath = Join-Path -Path (Get-Location) -ChildPath 'backend'
    if (Test-Path $backendPath) {
        $cmd = "Set-Location -LiteralPath '$backendPath'; npm start"
        Start-Process -FilePath pwsh -ArgumentList '-NoExit','-Command',$cmd -NoNewWindow
    } else {
        Write-Warn "Backend folder not found: $backendPath"
    }

    $frontendPath = Join-Path -Path (Get-Location) -ChildPath 'college-department-website KD'
    if (Test-Path $frontendPath) {
        Write-Info "Starting frontend (in background)..."
        $cmd = "Set-Location -LiteralPath '$frontendPath'; npm run dev"
        Start-Process -FilePath pwsh -ArgumentList '-NoExit','-Command',$cmd -NoNewWindow
    } else {
        Write-Warn "Frontend folder not found: $frontendPath"
    }

    Write-Success "Servers started (check the opened terminals)."
}

Write-Success "Setup script finished."
