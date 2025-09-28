#!/bin/bash
#################################################################
# PERSONAL FINANCE TRACKER - STATUS CHECK SCRIPT
# This script verifies the completeness of your database project
#################################################################

echo "================================================="
echo "🔍 PERSONAL FINANCE TRACKER - PROJECT STATUS CHECK"
echo "================================================="

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if we're in the right directory
if [ ! -f "PROJECT_DOCUMENTATION.md" ]; then
    echo -e "${RED}❌ Error: Not in project root directory!${NC}"
    echo "Please run this script from the project root directory."
    exit 1
fi

echo -e "${BLUE}📁 Checking Project Structure...${NC}"

# Function to check if file exists and report
check_file() {
    if [ -f "$1" ]; then
        echo -e "  ${GREEN}✓${NC} $1"
        return 0
    else
        echo -e "  ${RED}✗${NC} $1 ${RED}(MISSING)${NC}"
        return 1
    fi
}

# Function to check if directory exists
check_directory() {
    if [ -d "$1" ]; then
        echo -e "  ${GREEN}✓${NC} $1/"
        return 0
    else
        echo -e "  ${RED}✗${NC} $1/ ${RED}(MISSING)${NC}"
        return 1
    fi
}

# Check main structure
echo ""
echo -e "${YELLOW}📋 MAIN PROJECT FILES:${NC}"
missing_files=0

check_file "README.md" || ((missing_files++))
check_file "PROJECT_DOCUMENTATION.md" || ((missing_files++))

echo ""
echo -e "${YELLOW}📁 DIRECTORY STRUCTURE:${NC}"

# Check directories
check_directory "docs" || ((missing_files++))
check_directory "sql" || ((missing_files++))
check_directory "sql/schema" || ((missing_files++))
check_directory "sql/procedures" || ((missing_files++))
check_directory "sql/triggers" || ((missing_files++))
check_directory "sql/views" || ((missing_files++))
check_directory "sql/sample_data" || ((missing_files++))
check_directory "sql/tests" || ((missing_files++))

echo ""
echo -e "${YELLOW}🗄️ SCHEMA FILES:${NC}"
check_file "sql/schema/README.md" || ((missing_files++))
check_file "sql/schema/01_create_database.sql" || ((missing_files++))
check_file "sql/schema/02_create_tables.sql" || ((missing_files++))
check_file "sql/schema/03_create_indexes.sql" || ((missing_files++))
check_file "sql/schema/04_create_constraints.sql" || ((missing_files++))

echo ""
echo -e "${YELLOW}⚙️ PROCEDURES FILES:${NC}"
check_file "sql/procedures/README.md" || ((missing_files++))
check_file "sql/procedures/user_management.sql" || ((missing_files++))
check_file "sql/procedures/account_operations.sql" || ((missing_files++))
check_file "sql/procedures/transaction_operations.sql" || ((missing_files++))
check_file "sql/procedures/budget_management.sql" || ((missing_files++))

echo ""
echo -e "${YELLOW}🔄 TRIGGERS FILES:${NC}"
check_file "sql/triggers/README.md" || ((missing_files++))
check_file "sql/triggers/balance_triggers.sql" || ((missing_files++))

echo ""
echo -e "${YELLOW}📊 VIEWS FILES:${NC}"
check_file "sql/views/README.md" || ((missing_files++))
check_file "sql/views/financial_reports.sql" || ((missing_files++))
check_file "sql/views/analytics_views.sql" || ((missing_files++))

echo ""
echo -e "${YELLOW}📝 SAMPLE DATA FILES:${NC}"
check_file "sql/sample_data/README.md" || ((missing_files++))
check_file "sql/sample_data/insert_sample_data.sql" || ((missing_files++))

echo ""
echo -e "${YELLOW}🧪 TESTING FILES:${NC}"
check_file "sql/tests/README.md" || ((missing_files++))
check_file "sql/tests/run_all_tests.sql" || ((missing_files++))
check_file "sql/tests/test_all_functions.sql" || ((missing_files++))
check_file "sql/tests/test_business_rules.sql" || ((missing_files++))
check_file "sql/tests/test_performance.sql" || ((missing_files++))

echo ""
echo -e "${YELLOW}📚 DOCUMENTATION FILES:${NC}"
check_file "docs/ER_DIAGRAM_README.md" || ((missing_files++))

# Check file sizes to ensure they're not empty
echo ""
echo -e "${BLUE}📏 Checking File Sizes...${NC}"

check_file_size() {
    if [ -f "$1" ]; then
        size=$(wc -c < "$1" 2>/dev/null)
        if [ "$size" -gt 100 ]; then
            echo -e "  ${GREEN}✓${NC} $1 (${size} bytes)"
        else
            echo -e "  ${YELLOW}⚠${NC} $1 (${size} bytes) ${YELLOW}[May be empty or incomplete]${NC}"
            ((missing_files++))
        fi
    fi
}

# Check key files for content
check_file_size "sql/schema/02_create_tables.sql"
check_file_size "sql/procedures/user_management.sql"
check_file_size "sql/triggers/balance_triggers.sql"
check_file_size "sql/views/financial_reports.sql"
check_file_size "sql/sample_data/insert_sample_data.sql"
check_file_size "sql/tests/run_all_tests.sql"

echo ""
echo "================================================="

# Final status report
if [ $missing_files -eq 0 ]; then
    echo -e "${GREEN}🎉 PROJECT STATUS: COMPLETE!${NC}"
    echo -e "${GREEN}✅ All required files and directories are present${NC}"
    echo -e "${GREEN}✅ All files appear to have content${NC}"
    echo ""
    echo -e "${BLUE}🚀 READY FOR NEXT STEPS:${NC}"
    echo "  1. Database deployment automation"
    echo "  2. User guide creation"
    echo "  3. Production deployment"
else
    echo -e "${RED}⚠️ PROJECT STATUS: INCOMPLETE${NC}"
    echo -e "${RED}❌ Found $missing_files missing or incomplete files${NC}"
    echo ""
    echo -e "${YELLOW}🔧 NEXT ACTIONS:${NC}"
    echo "  1. Create missing files listed above"
    echo "  2. Add content to empty files"
    echo "  3. Re-run this check script"
fi

echo "================================================="

# Check if PostgreSQL is available (optional)
echo ""
echo -e "${BLUE}🔍 Checking PostgreSQL Availability...${NC}"

if command -v psql >/dev/null 2>&1; then
    echo -e "  ${GREEN}✓${NC} PostgreSQL client (psql) is available"
    
    # Try to get PostgreSQL version
    version=$(psql --version 2>/dev/null | head -1)
    echo -e "  ${BLUE}ℹ${NC} Version: $version"
else
    echo -e "  ${YELLOW}⚠${NC} PostgreSQL client (psql) not found in PATH"
    echo -e "    ${YELLOW}Note:${NC} You'll need PostgreSQL to run the database"
fi

echo ""
echo -e "${BLUE}💡 Usage Tips:${NC}"
echo "  • Run tests: psql -d your_db -f sql/tests/run_all_tests.sql"
echo "  • Load sample data: psql -d your_db -f sql/sample_data/insert_sample_data.sql"
echo "  • Setup database: Run schema files in order (01, 02, 03, 04)"
echo ""
echo -e "${GREEN}Status check completed!${NC}"