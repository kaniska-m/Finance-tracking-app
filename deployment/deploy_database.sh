#!/bin/bash
#################################################################
# PERSONAL FINANCE TRACKER - AUTOMATED DEPLOYMENT SCRIPT
# This script automates the complete database setup process
#################################################################

set -e  # Exit on any error

# Configuration variables
DB_NAME="${1:-personal_finance_tracker}"
DB_USER="${2:-finance_user}"
DB_HOST="${3:-localhost}"
DB_PORT="${4:-5432}"
ADMIN_USER="${5:-postgres}"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "========================================================"
echo -e "${BLUE}🚀 PERSONAL FINANCE TRACKER - AUTOMATED DEPLOYMENT${NC}"
echo "========================================================"

# Function to print status messages
log_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

log_success() {
    echo -e "${GREEN}✅${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

log_error() {
    echo -e "${RED}❌${NC} $1"
}

# Function to check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if psql is available
    if ! command -v psql &> /dev/null; then
        log_error "PostgreSQL client (psql) not found. Please install PostgreSQL."
        exit 1
    fi
    log_success "PostgreSQL client found"
    
    # Check if we're in the right directory
    if [ ! -f "$PROJECT_ROOT/PROJECT_DOCUMENTATION.md" ]; then
        log_error "Project files not found. Please run from project root or deployment directory."
        exit 1
    fi
    log_success "Project files located"
    
    # Check if all required SQL files exist
    local required_files=(
        "sql/schema/01_create_database.sql"
        "sql/schema/02_create_tables.sql"
        "sql/schema/03_create_indexes.sql"
        "sql/schema/04_create_constraints.sql"
        "sql/procedures/user_management.sql"
        "sql/procedures/account_operations.sql"
        "sql/procedures/transaction_operations.sql"
        "sql/procedures/budget_management.sql"
        "sql/triggers/balance_triggers.sql"
        "sql/views/financial_reports.sql"
        "sql/views/analytics_views.sql"
    )
    
    local missing_files=0
    for file in "${required_files[@]}"; do
        if [ ! -f "$PROJECT_ROOT/$file" ]; then
            log_error "Missing required file: $file"
            ((missing_files++))
        fi
    done
    
    if [ $missing_files -gt 0 ]; then
        log_error "Missing $missing_files required files. Please ensure all files are present."
        exit 1
    fi
    
    log_success "All required files found"
}

# Function to test database connection
test_connection() {
    log_info "Testing database connection as admin user..."
    
    if PGPASSWORD="$ADMIN_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$ADMIN_USER" -d postgres -c "SELECT version();" > /dev/null 2>&1; then
        log_success "Database connection successful"
        return 0
    else
        log_error "Cannot connect to PostgreSQL. Please check your connection settings."
        return 1
    fi
}

# Function to create database and user
setup_database() {
    log_info "Setting up database and user..."
    
    # Generate random password for database user
    DB_PASSWORD=$(openssl rand -base64 12 2>/dev/null || date +%s | sha256sum | base64 | head -c 12)
    
    # Create database and user
    PGPASSWORD="$ADMIN_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$ADMIN_USER" -d postgres <<EOF
-- Create database if not exists
SELECT 'CREATE DATABASE $DB_NAME'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = '$DB_NAME');

-- Create user if not exists  
DO \$\$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_user WHERE usename = '$DB_USER') THEN
        CREATE USER $DB_USER WITH PASSWORD '$DB_PASSWORD';
    END IF;
END
\$\$;

-- Grant privileges
GRANT ALL PRIVILEGES ON DATABASE $DB_NAME TO $DB_USER;
ALTER USER $DB_USER CREATEDB;
EOF

    log_success "Database '$DB_NAME' and user '$DB_USER' created"
    echo -e "${YELLOW}📝 Database Password: $DB_PASSWORD${NC}"
    echo -e "${YELLOW}💾 Save this password securely!${NC}"
    
    # Save connection info
    cat > "$PROJECT_ROOT/deployment/connection_info.txt" <<EOF
Database Connection Information
==============================
Database Name: $DB_NAME
Database User: $DB_USER
Database Password: $DB_PASSWORD
Database Host: $DB_HOST
Database Port: $DB_PORT

Connection String: postgresql://$DB_USER:$DB_PASSWORD@$DB_HOST:$DB_PORT/$DB_NAME

Generated on: $(date)
EOF

    log_success "Connection information saved to deployment/connection_info.txt"
}

# Function to run SQL files
run_sql_file() {
    local file="$1"
    local description="$2"
    
    log_info "Running $description..."
    
    if PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -f "$PROJECT_ROOT/$file" > /dev/null 2>&1; then
        log_success "$description completed"
        return 0
    else
        log_error "$description failed"
        log_error "Check the SQL file: $file"
        return 1
    fi
}

# Function to deploy schema
deploy_schema() {
    log_info "Deploying database schema..."
    
    # Run schema files in order
    run_sql_file "sql/schema/02_create_tables.sql" "Table creation" || return 1
    run_sql_file "sql/schema/03_create_indexes.sql" "Index creation" || return 1
    run_sql_file "sql/schema/04_create_constraints.sql" "Constraint creation" || return 1
    
    log_success "Schema deployment completed"
}

# Function to deploy procedures
deploy_procedures() {
    log_info "Deploying stored procedures..."
    
    run_sql_file "sql/procedures/user_management.sql" "User management procedures" || return 1
    run_sql_file "sql/procedures/account_operations.sql" "Account operation procedures" || return 1
    run_sql_file "sql/procedures/transaction_operations.sql" "Transaction procedures" || return 1
    run_sql_file "sql/procedures/budget_management.sql" "Budget management procedures" || return 1
    
    log_success "Procedures deployment completed"
}

# Function to deploy triggers
deploy_triggers() {
    log_info "Deploying database triggers..."
    
    run_sql_file "sql/triggers/balance_triggers.sql" "Balance calculation triggers" || return 1
    
    log_success "Triggers deployment completed"
}

# Function to deploy views
deploy_views() {
    log_info "Deploying database views..."
    
    run_sql_file "sql/views/financial_reports.sql" "Financial reporting views" || return 1
    run_sql_file "sql/views/analytics_views.sql" "Analytics views" || return 1
    
    log_success "Views deployment completed"
}

# Function to load sample data (optional)
load_sample_data() {
    if [ -f "$PROJECT_ROOT/sql/sample_data/insert_sample_data.sql" ]; then
        log_info "Loading sample data..."
        
        if run_sql_file "sql/sample_data/insert_sample_data.sql" "Sample data loading"; then
            log_success "Sample data loaded successfully"
        else
            log_warning "Sample data loading failed (optional step)"
        fi
    else
        log_warning "Sample data file not found (skipping)"
    fi
}

# Function to run tests
run_tests() {
    if [ -f "$PROJECT_ROOT/sql/tests/run_all_tests.sql" ]; then
        log_info "Running validation tests..."
        
        local test_output
        test_output=$(PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -f "$PROJECT_ROOT/sql/tests/run_all_tests.sql" 2>&1)
        
        # Check for test failures
        if echo "$test_output" | grep -q "FAILED"; then
            log_warning "Some tests failed. Check the output above."
            echo "$test_output" > "$PROJECT_ROOT/deployment/test_results.log"
            log_info "Test results saved to deployment/test_results.log"
        else
            log_success "All tests passed"
        fi
    else
        log_warning "Test files not found (skipping validation)"
    fi
}

# Function to create backup
create_backup() {
    log_info "Creating initial backup..."
    
    local backup_file="$PROJECT_ROOT/deployment/initial_backup_$(date +%Y%m%d_%H%M%S).sql"
    
    if PGPASSWORD="$DB_PASSWORD" pg_dump -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" "$DB_NAME" > "$backup_file" 2>/dev/null; then
        log_success "Backup created: $(basename "$backup_file")"
    else
        log_warning "Backup creation failed"
    fi
}

# Main deployment function
main() {
    echo "Configuration:"
    echo "  Database Name: $DB_NAME"
    echo "  Database User: $DB_USER"
    echo "  Database Host: $DB_HOST"
    echo "  Database Port: $DB_PORT"
    echo "  Admin User: $ADMIN_USER"
    echo ""
    
    # Prompt for admin password
    echo -n "Enter PostgreSQL admin password: "
    read -s ADMIN_PASSWORD
    echo ""
    
    # Run deployment steps
    check_prerequisites || exit 1
    test_connection || exit 1
    setup_database || exit 1
    deploy_schema || exit 1
    deploy_procedures || exit 1
    deploy_triggers || exit 1
    deploy_views || exit 1
    load_sample_data
    create_backup
    run_tests
    
    echo ""
    echo "========================================================"
    log_success "🎉 DEPLOYMENT COMPLETED SUCCESSFULLY!"
    echo "========================================================"
    echo ""
    echo "Next steps:"
    echo "1. Review connection_info.txt for database credentials"
    echo "2. Test the application with the deployed database"
    echo "3. Set up regular backups using backup_database.sh"
    echo "4. Monitor performance using the built-in monitoring functions"
    echo ""
    log_info "Database is ready for use!"
}

# Help function
show_help() {
    echo "Usage: $0 [DB_NAME] [DB_USER] [DB_HOST] [DB_PORT] [ADMIN_USER]"
    echo ""
    echo "Parameters:"
    echo "  DB_NAME     Database name (default: personal_finance_tracker)"
    echo "  DB_USER     Database user (default: finance_user)"
    echo "  DB_HOST     Database host (default: localhost)"
    echo "  DB_PORT     Database port (default: 5432)"
    echo "  ADMIN_USER  PostgreSQL admin user (default: postgres)"
    echo ""
    echo "Examples:"
    echo "  $0                                    # Use all defaults"
    echo "  $0 myfinance                         # Custom database name"
    echo "  $0 myfinance myuser localhost 5432   # All custom settings"
}

# Check for help flag
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_help
    exit 0
fi

# Run main function
main