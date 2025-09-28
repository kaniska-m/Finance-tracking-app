@echo off
REM #################################################################
REM # PERSONAL FINANCE TRACKER - STATUS CHECK SCRIPT (Windows)
REM # This script verifies the completeness of your database project
REM #################################################################

echo ================================================= 
echo 🔍 PERSONAL FINANCE TRACKER - PROJECT STATUS CHECK
echo =================================================

REM Check if we're in the right directory
if not exist "PROJECT_DOCUMENTATION.md" (
    echo ❌ Error: Not in project root directory!
    echo Please run this script from the project root directory.
    exit /b 1
)

echo 📁 Checking Project Structure...

set /a missing_files=0

REM Function to check file existence
echo.
echo 📋 MAIN PROJECT FILES:
if exist "README.md" (echo   ✓ README.md) else (echo   ✗ README.md [MISSING] & set /a missing_files+=1)
if exist "PROJECT_DOCUMENTATION.md" (echo   ✓ PROJECT_DOCUMENTATION.md) else (echo   ✗ PROJECT_DOCUMENTATION.md [MISSING] & set /a missing_files+=1)

echo.
echo 📁 DIRECTORY STRUCTURE:
if exist "docs\" (echo   ✓ docs/) else (echo   ✗ docs/ [MISSING] & set /a missing_files+=1)
if exist "sql\" (echo   ✓ sql/) else (echo   ✗ sql/ [MISSING] & set /a missing_files+=1)
if exist "sql\schema\" (echo   ✓ sql/schema/) else (echo   ✗ sql/schema/ [MISSING] & set /a missing_files+=1)
if exist "sql\procedures\" (echo   ✓ sql/procedures/) else (echo   ✗ sql/procedures/ [MISSING] & set /a missing_files+=1)
if exist "sql\triggers\" (echo   ✓ sql/triggers/) else (echo   ✗ sql/triggers/ [MISSING] & set /a missing_files+=1)
if exist "sql\views\" (echo   ✓ sql/views/) else (echo   ✗ sql/views/ [MISSING] & set /a missing_files+=1)
if exist "sql\sample_data\" (echo   ✓ sql/sample_data/) else (echo   ✗ sql/sample_data/ [MISSING] & set /a missing_files+=1)
if exist "sql\tests\" (echo   ✓ sql/tests/) else (echo   ✗ sql/tests/ [MISSING] & set /a missing_files+=1)

echo.
echo 🗄️ SCHEMA FILES:
if exist "sql\schema\README.md" (echo   ✓ sql/schema/README.md) else (echo   ✗ sql/schema/README.md [MISSING] & set /a missing_files+=1)
if exist "sql\schema\01_create_database.sql" (echo   ✓ sql/schema/01_create_database.sql) else (echo   ✗ sql/schema/01_create_database.sql [MISSING] & set /a missing_files+=1)
if exist "sql\schema\02_create_tables.sql" (echo   ✓ sql/schema/02_create_tables.sql) else (echo   ✗ sql/schema/02_create_tables.sql [MISSING] & set /a missing_files+=1)
if exist "sql\schema\03_create_indexes.sql" (echo   ✓ sql/schema/03_create_indexes.sql) else (echo   ✗ sql/schema/03_create_indexes.sql [MISSING] & set /a missing_files+=1)
if exist "sql\schema\04_create_constraints.sql" (echo   ✓ sql/schema/04_create_constraints.sql) else (echo   ✗ sql/schema/04_create_constraints.sql [MISSING] & set /a missing_files+=1)

echo.
echo ⚙️ PROCEDURES FILES:
if exist "sql\procedures\README.md" (echo   ✓ sql/procedures/README.md) else (echo   ✗ sql/procedures/README.md [MISSING] & set /a missing_files+=1)
if exist "sql\procedures\user_management.sql" (echo   ✓ sql/procedures/user_management.sql) else (echo   ✗ sql/procedures/user_management.sql [MISSING] & set /a missing_files+=1)
if exist "sql\procedures\account_operations.sql" (echo   ✓ sql/procedures/account_operations.sql) else (echo   ✗ sql/procedures/account_operations.sql [MISSING] & set /a missing_files+=1)
if exist "sql\procedures\transaction_operations.sql" (echo   ✓ sql/procedures/transaction_operations.sql) else (echo   ✗ sql/procedures/transaction_operations.sql [MISSING] & set /a missing_files+=1)
if exist "sql\procedures\budget_management.sql" (echo   ✓ sql/procedures/budget_management.sql) else (echo   ✗ sql/procedures/budget_management.sql [MISSING] & set /a missing_files+=1)

echo.
echo 🔄 TRIGGERS FILES:
if exist "sql\triggers\README.md" (echo   ✓ sql/triggers/README.md) else (echo   ✗ sql/triggers/README.md [MISSING] & set /a missing_files+=1)
if exist "sql\triggers\balance_triggers.sql" (echo   ✓ sql/triggers/balance_triggers.sql) else (echo   ✗ sql/triggers/balance_triggers.sql [MISSING] & set /a missing_files+=1)

echo.
echo 📊 VIEWS FILES:
if exist "sql\views\README.md" (echo   ✓ sql/views/README.md) else (echo   ✗ sql/views/README.md [MISSING] & set /a missing_files+=1)
if exist "sql\views\financial_reports.sql" (echo   ✓ sql/views/financial_reports.sql) else (echo   ✗ sql/views/financial_reports.sql [MISSING] & set /a missing_files+=1)
if exist "sql\views\analytics_views.sql" (echo   ✓ sql/views/analytics_views.sql) else (echo   ✗ sql/views/analytics_views.sql [MISSING] & set /a missing_files+=1)

echo.
echo 📝 SAMPLE DATA FILES:
if exist "sql\sample_data\README.md" (echo   ✓ sql/sample_data/README.md) else (echo   ✗ sql/sample_data/README.md [MISSING] & set /a missing_files+=1)
if exist "sql\sample_data\insert_sample_data.sql" (echo   ✓ sql/sample_data/insert_sample_data.sql) else (echo   ✗ sql/sample_data/insert_sample_data.sql [MISSING] & set /a missing_files+=1)

echo.
echo 🧪 TESTING FILES:
if exist "sql\tests\README.md" (echo   ✓ sql/tests/README.md) else (echo   ✗ sql/tests/README.md [MISSING] & set /a missing_files+=1)
if exist "sql\tests\run_all_tests.sql" (echo   ✓ sql/tests/run_all_tests.sql) else (echo   ✗ sql/tests/run_all_tests.sql [MISSING] & set /a missing_files+=1)
if exist "sql\tests\test_all_functions.sql" (echo   ✓ sql/tests/test_all_functions.sql) else (echo   ✗ sql/tests/test_all_functions.sql [MISSING] & set /a missing_files+=1)
if exist "sql\tests\test_business_rules.sql" (echo   ✓ sql/tests/test_business_rules.sql) else (echo   ✗ sql/tests/test_business_rules.sql [MISSING] & set /a missing_files+=1)
if exist "sql\tests\test_performance.sql" (echo   ✓ sql/tests/test_performance.sql) else (echo   ✗ sql/tests/test_performance.sql [MISSING] & set /a missing_files+=1)

echo.
echo 📚 DOCUMENTATION FILES:
if exist "docs\ER_DIAGRAM_README.md" (echo   ✓ docs/ER_DIAGRAM_README.md) else (echo   ✗ docs/ER_DIAGRAM_README.md [MISSING] & set /a missing_files+=1)

echo.
echo =================================================

if %missing_files% equ 0 (
    echo 🎉 PROJECT STATUS: COMPLETE!
    echo ✅ All required files and directories are present
    echo.
    echo 🚀 READY FOR NEXT STEPS:
    echo   1. Database deployment automation
    echo   2. User guide creation  
    echo   3. Production deployment
) else (
    echo ⚠️ PROJECT STATUS: INCOMPLETE
    echo ❌ Found %missing_files% missing files
    echo.
    echo 🔧 NEXT ACTIONS:
    echo   1. Create missing files listed above
    echo   2. Add content to empty files
    echo   3. Re-run this check script
)

echo =================================================

echo.
echo 🔍 Checking PostgreSQL Availability...
where psql >nul 2>&1
if %errorlevel% equ 0 (
    echo   ✓ PostgreSQL client [psql] is available
    psql --version
) else (
    echo   ⚠ PostgreSQL client [psql] not found in PATH
    echo     Note: You'll need PostgreSQL to run the database
)

echo.
echo 💡 Usage Tips:
echo   • Run tests: psql -d your_db -f sql/tests/run_all_tests.sql
echo   • Load sample data: psql -d your_db -f sql/sample_data/insert_sample_data.sql
echo   • Setup database: Run schema files in order [01, 02, 03, 04]
echo.
echo Status check completed!

pause