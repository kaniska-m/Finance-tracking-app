#!/bin/bash
#################################################################
# PERSONAL FINANCE TRACKER - DATABASE RESTORE SCRIPT
# This script restores database from backup files
#################################################################

set -e

# Configuration variables
BACKUP_FILE="$1"
DB_NAME="${2:-personal_finance_tracker}"
DB_USER="${3:-finance_user}"
DB_HOST="${4:-localhost}"
DB_PORT="${5:-5432}"
ADMIN_USER="${6:-postgres}"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "========================================================"
echo -e "${BLUE}🔄 PERSONAL FINANCE TRACKER - DATABASE RESTORE${NC}"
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

# Function to show help
show_help() {
    echo "Usage: $0 BACKUP_FILE [DB_NAME] [DB_USER] [DB_HOST] [DB_PORT] [ADMIN_USER]"
    echo ""
    echo "Parameters:"
    echo "  BACKUP_FILE  Path to backup file (.sql, .sql.gz, or .dump)"
    echo "  DB_NAME      Target database name (default: personal_finance_tracker)"
    echo "  DB_USER      Database user (default: finance_user)"
    echo "  DB_HOST      Database host (default: localhost)"
    echo "  DB_PORT      Database port (default: 5432)"
    echo "  ADMIN_USER   PostgreSQL admin user (default: postgres)"
    echo ""
    echo "Environment Variables:"
    echo "  DB_PASSWORD     Database user password"
    echo "  ADMIN_PASSWORD  Admin user password"
    echo ""
    echo "Examples:"
    echo "  $0 backup.sql                           # Restore to default database"
    echo "  $0 backup.dump mydb myuser             # Custom database and user"
    echo "  $0 backup.sql.gz                      # Compressed backup"
}

# Check for help or missing backup file
if [[ "$1" == "-h" || "$1" == "--help" || -z "$1" ]]; then
    show_help
    exit 0
fi

# Validate backup file
if [ ! -f "$BACKUP_FILE" ]; then
    log_error "Backup file not found: $BACKUP_FILE"
    exit 1
fi

echo "Configuration:"
echo "  Backup File: $BACKUP_FILE"
echo "  Database: $DB_NAME"
echo "  Host: $DB_HOST:$DB_PORT"
echo "  User: $DB_USER"
echo "  Admin User: $ADMIN_USER"
echo ""

# Function to check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check PostgreSQL tools
    if ! command -v psql &> /dev/null; then
        log_error "psql not found. Please install PostgreSQL client tools."
        exit 1
    fi
    
    if ! command -v pg_restore &> /dev/null && [[ "$BACKUP_FILE" == *.dump ]]; then
        log_error "pg_restore not found. Please install PostgreSQL client tools."
        exit 1
    fi
    
    log_success "PostgreSQL tools found"
}

# Function to prompt for passwords
get_passwords() {
    if [ -z "$ADMIN_PASSWORD" ]; then
        echo -n "Enter admin ($ADMIN_USER) password: "
        read -s ADMIN_PASSWORD
        echo ""
    fi
    
    if [ -z "$DB_PASSWORD" ]; then
        echo -n "Enter database user ($DB_USER) password: "
        read -s DB_PASSWORD
        echo ""
    fi
}

# Function to test connections
test_connections() {
    log_info "Testing database connections..."
    
    # Test admin connection
    if ! PGPASSWORD="$ADMIN_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$ADMIN_USER" -d postgres -c "SELECT 1;" > /dev/null 2>&1; then
        log_error "Cannot connect as admin user. Please check credentials."
        exit 1
    fi
    log_success "Admin connection successful"
    
    # Test user connection (if database exists)
    if PGPASSWORD="$ADMIN_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$ADMIN_USER" -d postgres -lqt | cut -d \| -f 1 | grep -qw "$DB_NAME"; then
        if PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "SELECT 1;" > /dev/null 2>&1; then
            log_success "Database user connection successful"
        else
            log_warning "Cannot connect as database user (will create/reset)"
        fi
    else
        log_info "Target database does not exist (will create)"
    fi
}

# Function to create pre-restore backup
create_pre_restore_backup() {
    # Check if database exists
    if PGPASSWORD="$ADMIN_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$ADMIN_USER" -d postgres -lqt | cut -d \| -f 1 | grep -qw "$DB_NAME"; then
        log_info "Creating pre-restore backup..."
        
        local timestamp=$(date +"%Y%m%d_%H%M%S")
        local backup_dir="$(dirname "$BACKUP_FILE")"
        local backup_name="pre_restore_${DB_NAME}_${timestamp}.sql"
        
        if [ -d "$backup_dir" ]; then
            local pre_backup="$backup_dir/$backup_name"
        else
            local pre_backup="/tmp/$backup_name"
        fi
        
        if PGPASSWORD="$DB_PASSWORD" pg_dump -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" > "$pre_backup" 2>/dev/null; then
            log_success "Pre-restore backup created: $(basename "$pre_backup")"
            echo "  Location: $pre_backup"
        else
            log_warning "Pre-restore backup failed (continuing anyway)"
        fi
    fi
}

# Function to prepare database
prepare_database() {
    log_info "Preparing target database..."
    
    # Drop and recreate database
    PGPASSWORD="$ADMIN_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$ADMIN_USER" -d postgres <<EOF
-- Terminate existing connections
SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '$DB_NAME' AND pid <> pg_backend_pid();

-- Drop database if exists
DROP DATABASE IF EXISTS $DB_NAME;

-- Create fresh database
CREATE DATABASE $DB_NAME OWNER $DB_USER;
GRANT ALL PRIVILEGES ON DATABASE $DB_NAME TO $DB_USER;
EOF

    log_success "Database prepared for restore"
}

# Function to restore from SQL file
restore_sql_file() {
    local sql_file="$1"
    
    log_info "Restoring from SQL file..."
    
    # Handle compressed files
    if [[ "$sql_file" == *.gz ]]; then
        log_info "Decompressing backup file..."
        if gunzip -c "$sql_file" | PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" > /dev/null 2>&1; then
            log_success "SQL restore completed successfully"
        else
            log_error "SQL restore failed"
            return 1
        fi
    else
        if PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -f "$sql_file" > /dev/null 2>&1; then
            log_success "SQL restore completed successfully"
        else
            log_error "SQL restore failed"
            return 1
        fi
    fi
}

# Function to restore from custom dump file
restore_dump_file() {
    local dump_file="$1"
    
    log_info "Restoring from custom dump file..."
    
    if PGPASSWORD="$DB_PASSWORD" pg_restore \
        -h "$DB_HOST" \
        -p "$DB_PORT" \
        -U "$DB_USER" \
        -d "$DB_NAME" \
        --verbose \
        --clean \
        --if-exists \
        --no-owner \
        --no-privileges \
        "$dump_file" > /dev/null 2>&1; then
        log_success "Dump restore completed successfully"
    else
        log_error "Dump restore failed"
        return 1
    fi
}

# Function to verify restore
verify_restore() {
    log_info "Verifying restored database..."
    
    # Check if basic tables exist
    local table_count
    table_count=$(PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -t -c "
        SELECT COUNT(*) FROM information_schema.tables 
        WHERE table_schema = 'public' AND table_name IN ('users', 'accounts', 'transactions', 'budgets', 'categories');
    " 2>/dev/null | tr -d ' ')
    
    if [ "$table_count" -ge 5 ]; then
        log_success "Core tables verified ($table_count/5 found)"
    else
        log_error "Missing core tables (found $table_count/5)"
        return 1
    fi
    
    # Check for data
    local user_count
    user_count=$(PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -t -c "SELECT COUNT(*) FROM users;" 2>/dev/null | tr -d ' ')
    
    if [ "$user_count" -gt 0 ]; then
        log_success "Data verification passed ($user_count users found)"
    else
        log_warning "No users found (may be schema-only backup)"
    fi
    
    # Check for functions/procedures
    local function_count
    function_count=$(PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -t -c "
        SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema = 'public';
    " 2>/dev/null | tr -d ' ')
    
    if [ "$function_count" -gt 0 ]; then
        log_success "Functions verified ($function_count found)"
    else
        log_warning "No functions found"
    fi
}

# Function to generate restore report
generate_restore_report() {
    local report_file="/tmp/restore_report_$(date +%Y%m%d_%H%M%S).txt"
    
    {
        echo "Personal Finance Tracker - Restore Report"
        echo "========================================"
        echo "Date: $(date)"
        echo "Backup File: $BACKUP_FILE"
        echo "Database: $DB_NAME"
        echo "Host: $DB_HOST:$DB_PORT"
        echo "User: $DB_USER"
        echo ""
        echo "Restored Database Statistics:"
        echo "----------------------------"
        
        # Get restored database statistics
        PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -t -c "
            SELECT 'Tables: ' || COUNT(*) FROM information_schema.tables WHERE table_schema = 'public'
            UNION ALL
            SELECT 'Views: ' || COUNT(*) FROM information_schema.views WHERE table_schema = 'public'
            UNION ALL
            SELECT 'Functions: ' || COUNT(*) FROM information_schema.routines WHERE routine_schema = 'public'
            UNION ALL
            SELECT 'Users: ' || COALESCE((SELECT COUNT(*) FROM users), 0)
            UNION ALL
            SELECT 'Accounts: ' || COALESCE((SELECT COUNT(*) FROM accounts), 0)
            UNION ALL
            SELECT 'Transactions: ' || COALESCE((SELECT COUNT(*) FROM transactions), 0)
            UNION ALL
            SELECT 'Budgets: ' || COALESCE((SELECT COUNT(*) FROM budgets), 0);
        " 2>/dev/null | sed 's/^[ \t]*//' | grep -v '^$'
        
        echo ""
        echo "Restore completed at: $(date)"
        
    } > "$report_file"
    
    log_success "Restore report created: $report_file"
    cat "$report_file"
}

# Main restore function
main() {
    check_prerequisites
    get_passwords
    test_connections
    create_pre_restore_backup
    prepare_database
    
    # Determine backup type and restore accordingly
    if [[ "$BACKUP_FILE" == *.dump ]]; then
        restore_dump_file "$BACKUP_FILE" || exit 1
    elif [[ "$BACKUP_FILE" == *.sql || "$BACKUP_FILE" == *.sql.gz ]]; then
        restore_sql_file "$BACKUP_FILE" || exit 1
    else
        log_error "Unsupported backup file format. Use .sql, .sql.gz, or .dump files."
        exit 1
    fi
    
    verify_restore || exit 1
    generate_restore_report
    
    echo ""
    echo "========================================================"
    log_success "🎉 DATABASE RESTORE COMPLETED SUCCESSFULLY!"
    echo "========================================================"
    echo ""
    echo "Next steps:"
    echo "1. Test application functionality with restored database"
    echo "2. Verify all data is present and correct"
    echo "3. Update application configuration if needed"
    echo "4. Create a new backup after verification"
    echo ""
    log_info "Database restore completed!"
}

# Run main function
main