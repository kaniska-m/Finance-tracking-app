#!/bin/bash
#################################################################
# PERSONAL FINANCE TRACKER - DATABASE BACKUP SCRIPT
# This script creates comprehensive backups of the database
#################################################################

set -e

# Configuration variables
DB_NAME="${1:-personal_finance_tracker}"
DB_USER="${2:-finance_user}"
DB_HOST="${3:-localhost}"
DB_PORT="${4:-5432}"

# Backup configuration
BACKUP_DIR="${5:-$(dirname "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)")/backups}"
RETENTION_DAYS="${6:-30}"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Create backup directory if it doesn't exist
mkdir -p "$BACKUP_DIR"

echo "========================================================"
echo -e "${BLUE}💾 PERSONAL FINANCE TRACKER - DATABASE BACKUP${NC}"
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
    
    # Check if pg_dump is available
    if ! command -v pg_dump &> /dev/null; then
        log_error "pg_dump not found. Please install PostgreSQL client tools."
        exit 1
    fi
    
    # Check if database connection works
    if ! PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "SELECT 1;" > /dev/null 2>&1; then
        log_error "Cannot connect to database. Please check credentials and connection."
        exit 1
    fi
    
    log_success "Prerequisites checked"
}

# Function to create full database backup
create_full_backup() {
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_file="$BACKUP_DIR/full_backup_${DB_NAME}_${timestamp}.sql"
    
    log_info "Creating full database backup..."
    
    if PGPASSWORD="$DB_PASSWORD" pg_dump \
        -h "$DB_HOST" \
        -p "$DB_PORT" \
        -U "$DB_USER" \
        -d "$DB_NAME" \
        --verbose \
        --clean \
        --if-exists \
        --create \
        --format=plain \
        > "$backup_file" 2>/dev/null; then
        
        log_success "Full backup created: $(basename "$backup_file")"
        
        # Compress the backup
        if command -v gzip &> /dev/null; then
            gzip "$backup_file"
            log_success "Backup compressed: $(basename "$backup_file").gz"
            echo "$backup_file.gz"
        else
            echo "$backup_file"
        fi
    else
        log_error "Full backup failed"
        return 1
    fi
}

# Function to create schema-only backup
create_schema_backup() {
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_file="$BACKUP_DIR/schema_backup_${DB_NAME}_${timestamp}.sql"
    
    log_info "Creating schema-only backup..."
    
    if PGPASSWORD="$DB_PASSWORD" pg_dump \
        -h "$DB_HOST" \
        -p "$DB_PORT" \
        -U "$DB_USER" \
        -d "$DB_NAME" \
        --schema-only \
        --verbose \
        --clean \
        --if-exists \
        --create \
        > "$backup_file" 2>/dev/null; then
        
        log_success "Schema backup created: $(basename "$backup_file")"
        echo "$backup_file"
    else
        log_error "Schema backup failed"
        return 1
    fi
}

# Function to create data-only backup
create_data_backup() {
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_file="$BACKUP_DIR/data_backup_${DB_NAME}_${timestamp}.sql"
    
    log_info "Creating data-only backup..."
    
    if PGPASSWORD="$DB_PASSWORD" pg_dump \
        -h "$DB_HOST" \
        -p "$DB_PORT" \
        -U "$DB_USER" \
        -d "$DB_NAME" \
        --data-only \
        --verbose \
        --column-inserts \
        > "$backup_file" 2>/dev/null; then
        
        log_success "Data backup created: $(basename "$backup_file")"
        
        # Compress the backup
        if command -v gzip &> /dev/null; then
            gzip "$backup_file"
            log_success "Data backup compressed: $(basename "$backup_file").gz"
            echo "$backup_file.gz"
        else
            echo "$backup_file"
        fi
    else
        log_error "Data backup failed"
        return 1
    fi
}

# Function to create custom format backup (for faster restore)
create_custom_backup() {
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_file="$BACKUP_DIR/custom_backup_${DB_NAME}_${timestamp}.dump"
    
    log_info "Creating custom format backup..."
    
    if PGPASSWORD="$DB_PASSWORD" pg_dump \
        -h "$DB_HOST" \
        -p "$DB_PORT" \
        -U "$DB_USER" \
        -d "$DB_NAME" \
        --format=custom \
        --compress=9 \
        --verbose \
        --file="$backup_file" 2>/dev/null; then
        
        log_success "Custom backup created: $(basename "$backup_file")"
        echo "$backup_file"
    else
        log_error "Custom backup failed"
        return 1
    fi
}

# Function to backup specific tables
backup_critical_tables() {
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_file="$BACKUP_DIR/critical_tables_${DB_NAME}_${timestamp}.sql"
    
    log_info "Creating critical tables backup..."
    
    # Backup only critical tables with data
    if PGPASSWORD="$DB_PASSWORD" pg_dump \
        -h "$DB_HOST" \
        -p "$DB_PORT" \
        -U "$DB_USER" \
        -d "$DB_NAME" \
        --data-only \
        --table=users \
        --table=accounts \
        --table=transactions \
        --table=budgets \
        --table=budget_categories \
        --column-inserts \
        > "$backup_file" 2>/dev/null; then
        
        log_success "Critical tables backup created: $(basename "$backup_file")"
        echo "$backup_file"
    else
        log_error "Critical tables backup failed"
        return 1
    fi
}

# Function to clean old backups
cleanup_old_backups() {
    log_info "Cleaning up backups older than $RETENTION_DAYS days..."
    
    local deleted_count=0
    
    # Find and delete old backup files
    while IFS= read -r -d '' file; do
        rm "$file"
        ((deleted_count++))
    done < <(find "$BACKUP_DIR" -name "*backup*" -type f -mtime +$RETENTION_DAYS -print0 2>/dev/null)
    
    if [ $deleted_count -gt 0 ]; then
        log_success "Deleted $deleted_count old backup files"
    else
        log_info "No old backups to clean up"
    fi
}

# Function to verify backup integrity
verify_backup() {
    local backup_file="$1"
    
    log_info "Verifying backup integrity..."
    
    # Check if file exists and is not empty
    if [ ! -f "$backup_file" ] || [ ! -s "$backup_file" ]; then
        log_error "Backup file is missing or empty"
        return 1
    fi
    
    # For SQL files, check for basic SQL structure
    if [[ "$backup_file" == *.sql ]] || [[ "$backup_file" == *.sql.gz ]]; then
        local check_file="$backup_file"
        
        # Handle compressed files
        if [[ "$backup_file" == *.gz ]]; then
            check_file="/tmp/backup_check.sql"
            gunzip -c "$backup_file" > "$check_file"
        fi
        
        # Check for required SQL elements
        if grep -q "CREATE\|INSERT\|COPY" "$check_file"; then
            log_success "Backup integrity verified"
            
            # Clean up temp file
            if [[ "$backup_file" == *.gz ]]; then
                rm "$check_file"
            fi
            return 0
        else
            log_error "Backup appears to be corrupted"
            return 1
        fi
    fi
    
    log_success "Basic backup integrity check passed"
}

# Function to generate backup report
generate_backup_report() {
    local backup_files=("$@")
    local report_file="$BACKUP_DIR/backup_report_$(date +%Y%m%d_%H%M%S).txt"
    
    {
        echo "Personal Finance Tracker - Backup Report"
        echo "========================================"
        echo "Date: $(date)"
        echo "Database: $DB_NAME"
        echo "Host: $DB_HOST:$DB_PORT"
        echo "User: $DB_USER"
        echo ""
        echo "Backup Files Created:"
        echo "--------------------"
        
        for file in "${backup_files[@]}"; do
            if [ -f "$file" ]; then
                local size=$(du -h "$file" | cut -f1)
                echo "✓ $(basename "$file") [$size]"
            fi
        done
        
        echo ""
        echo "Database Statistics:"
        echo "-------------------"
        
        # Get database statistics
        PGPASSWORD="$DB_PASSWORD" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -t -c "
            SELECT 
                'Users: ' || COUNT(*) 
            FROM users
            UNION ALL
            SELECT 
                'Accounts: ' || COUNT(*) 
            FROM accounts
            UNION ALL
            SELECT 
                'Transactions: ' || COUNT(*) 
            FROM transactions
            UNION ALL
            SELECT 
                'Budgets: ' || COUNT(*) 
            FROM budgets;
        " 2>/dev/null | sed 's/^[ \t]*//' | grep -v '^$'
        
        echo ""
        echo "Backup Location: $BACKUP_DIR"
        echo "Retention Policy: $RETENTION_DAYS days"
        
    } > "$report_file"
    
    log_success "Backup report created: $(basename "$report_file")"
}

# Main backup function
main() {
    local backup_type="${BACKUP_TYPE:-full}"
    local backup_files=()
    
    echo "Configuration:"
    echo "  Database: $DB_NAME"
    echo "  Host: $DB_HOST:$DB_PORT"
    echo "  User: $DB_USER"
    echo "  Backup Dir: $BACKUP_DIR"
    echo "  Retention: $RETENTION_DAYS days"
    echo "  Type: $backup_type"
    echo ""
    
    # Prompt for password if not set
    if [ -z "$DB_PASSWORD" ]; then
        echo -n "Enter database password: "
        read -s DB_PASSWORD
        echo ""
    fi
    
    check_prerequisites
    
    case "$backup_type" in
        "full")
            local full_backup
            full_backup=$(create_full_backup)
            if [ $? -eq 0 ]; then
                backup_files+=("$full_backup")
                verify_backup "$full_backup"
            fi
            ;;
        "schema")
            local schema_backup
            schema_backup=$(create_schema_backup)
            if [ $? -eq 0 ]; then
                backup_files+=("$schema_backup")
                verify_backup "$schema_backup"
            fi
            ;;
        "data")
            local data_backup
            data_backup=$(create_data_backup)
            if [ $? -eq 0 ]; then
                backup_files+=("$data_backup")
                verify_backup "$data_backup"
            fi
            ;;
        "custom")
            local custom_backup
            custom_backup=$(create_custom_backup)
            if [ $? -eq 0 ]; then
                backup_files+=("$custom_backup")
                verify_backup "$custom_backup"
            fi
            ;;
        "critical")
            local critical_backup
            critical_backup=$(backup_critical_tables)
            if [ $? -eq 0 ]; then
                backup_files+=("$critical_backup")
                verify_backup "$critical_backup"
            fi
            ;;
        "all")
            local full_backup schema_backup data_backup custom_backup
            full_backup=$(create_full_backup)
            schema_backup=$(create_schema_backup) 
            data_backup=$(create_data_backup)
            custom_backup=$(create_custom_backup)
            
            backup_files+=("$full_backup" "$schema_backup" "$data_backup" "$custom_backup")
            
            for backup in "${backup_files[@]}"; do
                verify_backup "$backup"
            done
            ;;
        *)
            log_error "Unknown backup type: $backup_type"
            exit 1
            ;;
    esac
    
    cleanup_old_backups
    generate_backup_report "${backup_files[@]}"
    
    echo ""
    log_success "Backup process completed successfully!"
}

# Help function
show_help() {
    echo "Usage: $0 [DB_NAME] [DB_USER] [DB_HOST] [DB_PORT] [BACKUP_DIR] [RETENTION_DAYS]"
    echo ""
    echo "Environment Variables:"
    echo "  BACKUP_TYPE       Type of backup (full|schema|data|custom|critical|all)"
    echo "  DB_PASSWORD       Database password (will prompt if not set)"
    echo ""
    echo "Examples:"
    echo "  $0                                    # Full backup with defaults"
    echo "  BACKUP_TYPE=schema $0                # Schema-only backup"
    echo "  BACKUP_TYPE=all $0                   # All backup types"
    echo "  DB_PASSWORD=secret $0                # With password"
}

# Check for help
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_help
    exit 0
fi

# Run main function
main