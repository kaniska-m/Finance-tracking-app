@echo off
REM =====================================================
REM Batch Script to Check Database Tables
REM Personal Finance Tracker - Table Verification
REM =====================================================

echo ================================================= 
echo PERSONAL FINANCE TRACKER - TABLE VERIFICATION
echo =================================================
echo.

REM Set default connection parameters (modify as needed)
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

REM Set password environment variable
set PGPASSWORD=%DB_PASSWORD%

echo.
echo 📋 Running table verification script...
echo.

REM Run the SQL script
psql -h %DB_HOST% -p %DB_PORT% -d %DB_NAME% -U %DB_USER% -f "%~dp0sql\check_all_tables.sql"

if errorlevel 1 (
    echo.
    echo ❌ Table verification completed with errors
) else (
    echo.
    echo ✅ Table verification completed successfully
)

REM Clean up password
set PGPASSWORD=

echo.
echo =================================================
echo TABLE VERIFICATION SCRIPT COMPLETE
echo =================================================
echo.
echo 💡 Tips:
echo   • Review the output above for any issues
echo   • Check for orphaned records or missing constraints  
echo   • Verify all expected tables are present
echo   • Look for any foreign key violations
echo.
pause