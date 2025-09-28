@echo off
REM =====================================================
REM Batch Script to Run All SQL Files
REM Personal Finance Tracker Database Setup
REM =====================================================

echo =================================================
echo PERSONAL FINANCE TRACKER - SQL FILE RUNNER
echo =================================================
echo.

REM Set default connection parameters
set DB_HOST=localhost
set DB_PORT=5432
set DB_NAME=personal_finance_tracker
set DB_USER=finance_user

REM Check if psql is available
psql --version >nul 2>&1
if errorlevel 1 (
    echo ❌ PostgreSQL client ^(psql^) not found in PATH
    echo Please install PostgreSQL or add psql to your PATH
    pause
    exit /b 1
)

echo ✅ PostgreSQL client found
echo.

echo Connection Details:
echo   Host: %DB_HOST%
echo   Port: %DB_PORT%
echo   Database: %DB_NAME%
echo   User: %DB_USER%
echo.

REM Prompt for password
set /p "DB_PASSWORD=Enter database password for user '%DB_USER%': "
set PGPASSWORD=%DB_PASSWORD%

echo.
echo Testing database connection...
psql -h %DB_HOST% -p %DB_PORT% -d %DB_NAME% -U %DB_USER% -c "SELECT 1;" -t -q >nul 2>&1
if errorlevel 1 (
    echo ❌ Database connection failed
    set PGPASSWORD=
    pause
    exit /b 1
)

echo ✅ Database connection successful
echo.

echo =================================================
echo RUNNING SQL FILES IN ORDER
echo =================================================

REM Schema files
echo.
echo === SCHEMA CREATION ===
call :run_sql_file "sql\schema\01_create_database.sql" "Database Creation"
call :run_sql_file "sql\schema\02_create_tables.sql" "Table Creation"
call :run_sql_file "sql\schema\03_create_indexes.sql" "Index Creation"
call :run_sql_file "sql\schema\04_create_constraints.sql" "Constraint Creation"

REM Procedures
echo.
echo === STORED PROCEDURES ===
call :run_sql_file "sql\procedures\user_management.sql" "User Management Procedures"
call :run_sql_file "sql\procedures\account_operations.sql" "Account Operations Procedures"
call :run_sql_file "sql\procedures\transaction_operations.sql" "Transaction Operations Procedures"
call :run_sql_file "sql\procedures\budget_management.sql" "Budget Management Procedures"

REM Triggers
echo.
echo === TRIGGERS ===
call :run_sql_file "sql\triggers\balance_triggers.sql" "Balance Update Triggers"

REM Views
echo.
echo === VIEWS ===
call :run_sql_file "sql\views\financial_reports.sql" "Financial Report Views"
call :run_sql_file "sql\views\analytics_views.sql" "Analytics Views"

REM Sample data
echo.
echo === SAMPLE DATA ===
call :run_sql_file "sql\sample_data\insert_sample_data.sql" "Sample Data Insertion"

REM Tests (optional)
echo.
set /p "RUN_TESTS=Run tests? (y/n): "
if /i "%RUN_TESTS%"=="y" (
    echo.
    echo === TESTS ===
    call :run_sql_file "sql\tests\test_all_functions.sql" "Function Tests"
    call :run_sql_file "sql\tests\test_business_rules.sql" "Business Rules Tests"
    call :run_sql_file "sql\manual_testing.sql" "Manual Testing Queries"
    call :run_sql_file "sql\data_validation.sql" "Data Validation Checks"
)

echo.
echo =================================================
echo SQL FILE EXECUTION COMPLETE
echo =================================================

REM Clean up password
set PGPASSWORD=
pause
exit /b 0

REM Function to run SQL file
:run_sql_file
set SQL_FILE=%~1
set DESCRIPTION=%~2

if not exist "%~dp0%SQL_FILE%" (
    echo ⚠️  Skipping: %DESCRIPTION%
    echo    File not found: %SQL_FILE%
    goto :eof
)

echo 🔄 Running: %DESCRIPTION%
echo    File: %SQL_FILE%

psql -h %DB_HOST% -p %DB_PORT% -d %DB_NAME% -U %DB_USER% -f "%~dp0%SQL_FILE%" -v ON_ERROR_STOP=1

if errorlevel 1 (
    echo ❌ Failed: %DESCRIPTION%
) else (
    echo ✅ Success: %DESCRIPTION%
)
echo.
goto :eof