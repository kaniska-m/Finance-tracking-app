@echo off
REM #################################################################
REM # PERSONAL FINANCE TRACKER - AUTOMATED DEPLOYMENT SCRIPT (Windows)
REM # This script automates the complete database setup process
REM #################################################################

setlocal enabledelayedexpansion

REM Configuration variables
set "DB_NAME=%~1"
set "DB_USER=%~2"
set "DB_HOST=%~3"
set "DB_PORT=%~4"
set "ADMIN_USER=%~5"

REM Set defaults if not provided
if "%DB_NAME%"=="" set "DB_NAME=personal_finance_tracker"
if "%DB_USER%"=="" set "DB_USER=finance_user"
if "%DB_HOST%"=="" set "DB_HOST=localhost"
if "%DB_PORT%"=="" set "DB_PORT=5432"
if "%ADMIN_USER%"=="" set "ADMIN_USER=postgres"

REM Get script directory and project root
set "SCRIPT_DIR=%~dp0"
for %%i in ("%SCRIPT_DIR%..") do set "PROJECT_ROOT=%%~fi"

echo ========================================================
echo 🚀 PERSONAL FINANCE TRACKER - AUTOMATED DEPLOYMENT
echo ========================================================

echo Configuration:
echo   Database Name: %DB_NAME%
echo   Database User: %DB_USER%
echo   Database Host: %DB_HOST%
echo   Database Port: %DB_PORT%
echo   Admin User: %ADMIN_USER%
echo.

REM Function to check prerequisites
echo ℹ Checking prerequisites...

REM Check if psql is available
where psql >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ PostgreSQL client [psql] not found. Please install PostgreSQL.
    exit /b 1
)
echo ✅ PostgreSQL client found

REM Check if we're in the right directory
if not exist "%PROJECT_ROOT%\PROJECT_DOCUMENTATION.md" (
    echo ❌ Project files not found. Please run from project root or deployment directory.
    exit /b 1
)
echo ✅ Project files located

REM Check if all required SQL files exist
set "missing_files=0"
set "files=sql\schema\01_create_database.sql sql\schema\02_create_tables.sql sql\schema\03_create_indexes.sql sql\schema\04_create_constraints.sql sql\procedures\user_management.sql sql\procedures\account_operations.sql sql\procedures\transaction_operations.sql sql\procedures\budget_management.sql sql\triggers\balance_triggers.sql sql\views\financial_reports.sql sql\views\analytics_views.sql"

for %%f in (%files%) do (
    if not exist "%PROJECT_ROOT%\%%f" (
        echo ❌ Missing required file: %%f
        set /a missing_files+=1
    )
)

if !missing_files! gtr 0 (
    echo ❌ Missing !missing_files! required files. Please ensure all files are present.
    exit /b 1
)

echo ✅ All required files found

REM Prompt for admin password
set /p ADMIN_PASSWORD="Enter PostgreSQL admin password: "

REM Test database connection
echo ℹ Testing database connection as admin user...
set PGPASSWORD=%ADMIN_PASSWORD%
psql -h %DB_HOST% -p %DB_PORT% -U %ADMIN_USER% -d postgres -c "SELECT version();" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Cannot connect to PostgreSQL. Please check your connection settings.
    exit /b 1
)
echo ✅ Database connection successful

REM Generate random password for database user
for /f %%i in ('powershell -Command "[System.Web.Security.Membership]::GeneratePassword(12,3)"') do set "DB_PASSWORD=%%i"

echo ℹ Setting up database and user...

REM Create database and user
(
echo -- Create database if not exists
echo SELECT 'CREATE DATABASE %DB_NAME%' WHERE NOT EXISTS ^(SELECT FROM pg_database WHERE datname = '%DB_NAME%'^);
echo -- Create user if not exists
echo DO $$
echo BEGIN
echo     IF NOT EXISTS ^(SELECT FROM pg_catalog.pg_user WHERE usename = '%DB_USER%'^) THEN
echo         CREATE USER %DB_USER% WITH PASSWORD '%DB_PASSWORD%';
echo     END IF;
echo END
echo $$;
echo -- Grant privileges
echo GRANT ALL PRIVILEGES ON DATABASE %DB_NAME% TO %DB_USER%;
echo ALTER USER %DB_USER% CREATEDB;
) > "%TEMP%\setup_db.sql"

psql -h %DB_HOST% -p %DB_PORT% -U %ADMIN_USER% -d postgres -f "%TEMP%\setup_db.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Database setup failed
    exit /b 1
)

echo ✅ Database '%DB_NAME%' and user '%DB_USER%' created
echo 📝 Database Password: %DB_PASSWORD%
echo 💾 Save this password securely!

REM Save connection info
(
echo Database Connection Information
echo ==============================
echo Database Name: %DB_NAME%
echo Database User: %DB_USER%
echo Database Password: %DB_PASSWORD%
echo Database Host: %DB_HOST%
echo Database Port: %DB_PORT%
echo.
echo Connection String: postgresql://%DB_USER%:%DB_PASSWORD%@%DB_HOST%:%DB_PORT%/%DB_NAME%
echo.
echo Generated on: %date% %time%
) > "%PROJECT_ROOT%\deployment\connection_info.txt"

echo ✅ Connection information saved to deployment\connection_info.txt

REM Set password for user operations
set PGPASSWORD=%DB_PASSWORD%

REM Deploy schema
echo ℹ Deploying database schema...

echo ℹ Running Table creation...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\schema\02_create_tables.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Table creation failed
    exit /b 1
)
echo ✅ Table creation completed

echo ℹ Running Index creation...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\schema\03_create_indexes.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Index creation failed
    exit /b 1
)
echo ✅ Index creation completed

echo ℹ Running Constraint creation...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\schema\04_create_constraints.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Constraint creation failed
    exit /b 1
)
echo ✅ Constraint creation completed

echo ✅ Schema deployment completed

REM Deploy procedures
echo ℹ Deploying stored procedures...

echo ℹ Running User management procedures...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\procedures\user_management.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ User management procedures failed
    exit /b 1
)
echo ✅ User management procedures completed

echo ℹ Running Account operation procedures...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\procedures\account_operations.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Account operation procedures failed
    exit /b 1
)
echo ✅ Account operation procedures completed

echo ℹ Running Transaction procedures...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\procedures\transaction_operations.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Transaction procedures failed
    exit /b 1
)
echo ✅ Transaction procedures completed

echo ℹ Running Budget management procedures...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\procedures\budget_management.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Budget management procedures failed
    exit /b 1
)
echo ✅ Budget management procedures completed

echo ✅ Procedures deployment completed

REM Deploy triggers
echo ℹ Deploying database triggers...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\triggers\balance_triggers.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Balance calculation triggers failed
    exit /b 1
)
echo ✅ Triggers deployment completed

REM Deploy views
echo ℹ Deploying database views...

echo ℹ Running Financial reporting views...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\views\financial_reports.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Financial reporting views failed
    exit /b 1
)
echo ✅ Financial reporting views completed

echo ℹ Running Analytics views...
psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\views\analytics_views.sql" >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Analytics views failed
    exit /b 1
)
echo ✅ Analytics views completed

echo ✅ Views deployment completed

REM Load sample data (optional)
if exist "%PROJECT_ROOT%\sql\sample_data\insert_sample_data.sql" (
    echo ℹ Loading sample data...
    psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\sample_data\insert_sample_data.sql" >nul 2>&1
    if %errorlevel% neq 0 (
        echo ⚠ Sample data loading failed [optional step]
    ) else (
        echo ✅ Sample data loaded successfully
    )
) else (
    echo ⚠ Sample data file not found [skipping]
)

REM Create backup
echo ℹ Creating initial backup...
for /f "tokens=2 delims==" %%a in ('wmic OS Get localdatetime /value') do set "dt=%%a"
set "backup_file=%PROJECT_ROOT%\deployment\initial_backup_%dt:~0,8%_%dt:~8,6%.sql"

pg_dump -h %DB_HOST% -p %DB_PORT% -U %DB_USER% %DB_NAME% > "%backup_file%" 2>nul
if %errorlevel% neq 0 (
    echo ⚠ Backup creation failed
) else (
    echo ✅ Backup created: initial_backup_%dt:~0,8%_%dt:~8,6%.sql
)

REM Run tests
if exist "%PROJECT_ROOT%\sql\tests\run_all_tests.sql" (
    echo ℹ Running validation tests...
    psql -h %DB_HOST% -p %DB_PORT% -U %DB_USER% -d %DB_NAME% -f "%PROJECT_ROOT%\sql\tests\run_all_tests.sql" > "%PROJECT_ROOT%\deployment\test_results.log" 2>&1
    
    findstr /C:"FAILED" "%PROJECT_ROOT%\deployment\test_results.log" >nul 2>&1
    if %errorlevel% equ 0 (
        echo ⚠ Some tests failed. Check test_results.log
    ) else (
        echo ✅ All tests passed
    )
) else (
    echo ⚠ Test files not found [skipping validation]
)

echo.
echo ========================================================
echo 🎉 DEPLOYMENT COMPLETED SUCCESSFULLY!
echo ========================================================
echo.
echo Next steps:
echo 1. Review connection_info.txt for database credentials
echo 2. Test the application with the deployed database
echo 3. Set up regular backups using backup_database.bat
echo 4. Monitor performance using the built-in monitoring functions
echo.
echo ℹ Database is ready for use!

REM Clean up temporary files
del "%TEMP%\setup_db.sql" >nul 2>&1

pause