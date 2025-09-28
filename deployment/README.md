# Deployment Automation Documentation

## Overview
This directory contains automated scripts for deploying, backing up, and restoring the Personal Finance Tracker database system. These tools simplify database management and ensure reliable deployments across different environments.

## 📁 Deployment Scripts

### 🚀 Database Deployment

#### **`deploy_database.sh`** (Linux/macOS) | **`deploy_database.bat`** (Windows)
Fully automated database setup script that handles the complete deployment process.

**Features:**
- ✅ Automated database and user creation
- ✅ Sequential execution of all SQL files
- ✅ Secure password generation
- ✅ Connection validation and error handling
- ✅ Sample data loading (optional)
- ✅ Comprehensive testing
- ✅ Initial backup creation

**Usage:**
```bash
# Linux/macOS
./deploy_database.sh [DB_NAME] [DB_USER] [DB_HOST] [DB_PORT] [ADMIN_USER]

# Windows
deploy_database.bat [DB_NAME] [DB_USER] [DB_HOST] [DB_PORT] [ADMIN_USER]

# Examples
./deploy_database.sh                                    # Use all defaults
./deploy_database.sh myfinance                         # Custom database name  
./deploy_database.sh myfinance myuser localhost 5432   # All custom settings
```

**Default Values:**
- Database Name: `personal_finance_tracker`
- Database User: `finance_user`
- Host: `localhost`
- Port: `5432`
- Admin User: `postgres`

### 💾 Database Backup

#### **`backup_database.sh`** (Linux/macOS)
Comprehensive backup solution with multiple backup types and retention management.

**Backup Types:**
- **Full Backup**: Complete database with schema and data
- **Schema Only**: Database structure without data
- **Data Only**: Table data without schema
- **Custom Format**: Compressed binary format for faster restore
- **Critical Tables**: Essential data only (users, accounts, transactions)
- **All Types**: Creates all backup variations

**Usage:**
```bash
# Full backup (default)
./backup_database.sh

# Specific backup type
BACKUP_TYPE=schema ./backup_database.sh
BACKUP_TYPE=data ./backup_database.sh
BACKUP_TYPE=all ./backup_database.sh

# Custom parameters
./backup_database.sh [DB_NAME] [DB_USER] [DB_HOST] [DB_PORT] [BACKUP_DIR] [RETENTION_DAYS]
```

**Environment Variables:**
- `BACKUP_TYPE`: Type of backup (full|schema|data|custom|critical|all)
- `DB_PASSWORD`: Database password (prompts if not set)

### 🔄 Database Restore

#### **`restore_database.sh`** (Linux/macOS)
Intelligent restore script that handles multiple backup formats with safety features.

**Features:**
- ✅ Supports .sql, .sql.gz, and .dump formats
- ✅ Automatic pre-restore backup creation
- ✅ Database recreation with cleanup
- ✅ Connection and integrity verification
- ✅ Detailed restore reporting

**Usage:**
```bash
./restore_database.sh BACKUP_FILE [DB_NAME] [DB_USER] [DB_HOST] [DB_PORT] [ADMIN_USER]

# Examples
./restore_database.sh backup.sql                           # Restore to default database
./restore_database.sh backup.dump mydb myuser             # Custom database and user
./restore_database.sh backup.sql.gz                       # Compressed backup
```

## 🔍 Status Checking

### **`check_project_status.sh`** (Linux/macOS) | **`check_project_status.bat`** (Windows)
Comprehensive project validation script that verifies all components are present.

**Validation Checks:**
- ✅ Directory structure integrity
- ✅ Required file presence 
- ✅ File size validation (non-empty files)
- ✅ PostgreSQL availability
- ✅ Project completeness assessment

**Usage:**
```bash
# Linux/macOS
./check_project_status.sh

# Windows  
check_project_status.bat
```

## 📋 Deployment Workflow

### Initial Deployment
```bash
1. # Check project completeness
   ./check_project_status.sh

2. # Deploy database
   ./deploy_database.sh

3. # Create initial backup
   BACKUP_TYPE=all ./backup_database.sh

4. # Verify deployment
   # Check connection_info.txt for credentials
   # Test application connectivity
```

### Production Deployment
```bash
1. # Backup existing database (if applicable)
   BACKUP_TYPE=full ./backup_database.sh

2. # Deploy to production
   ./deploy_database.sh prod_finance prod_user prod-server 5432

3. # Verify deployment
   # Run application tests
   # Check all functionality

4. # Setup automated backups
   # Add backup script to cron/scheduler
```

### Disaster Recovery
```bash
1. # Restore from backup
   ./restore_database.sh latest_backup.sql

2. # Verify restoration
   # Check data integrity
   # Test application functionality

3. # Create post-restore backup
   ./backup_database.sh
```

## 🔐 Security Considerations

### Password Management
- **Auto-generated passwords** for new deployments
- **Secure storage** in `connection_info.txt`
- **Environment variable support** for automation
- **Prompted input** for interactive use

### Access Control
- **Database user creation** with minimal required privileges
- **Connection validation** before operations
- **Admin separation** for deployment vs runtime access

### Backup Security
- **Compressed backups** to reduce storage and transfer time
- **Retention policies** to manage storage space
- **Integrity verification** for all backup files

## ⚙️ Configuration Files

### Generated Files
- **`connection_info.txt`**: Database connection details and credentials
- **`backup_report_*.txt`**: Backup operation summaries
- **`test_results.log`**: Validation test outcomes
- **`restore_report_*.txt`**: Restore operation details

### Directory Structure
```
deployment/
├── deploy_database.sh          # Linux/macOS deployment
├── deploy_database.bat         # Windows deployment  
├── backup_database.sh          # Backup automation
├── restore_database.sh         # Restore automation
├── README.md                   # This documentation
├── connection_info.txt         # Generated credentials (after deployment)
└── backups/                    # Backup storage directory
    ├── full_backup_*.sql.gz
    ├── schema_backup_*.sql
    └── initial_backup_*.sql
```

## 📊 Monitoring and Maintenance

### Automated Backup Setup
```bash
# Linux cron example (daily backup at 2 AM)
0 2 * * * /path/to/project/deployment/backup_database.sh

# Windows Task Scheduler
# Create task to run backup_database.bat daily
```

### Health Checks
```bash
# Database connectivity check
psql -d personal_finance_tracker -c "SELECT version();"

# Performance monitoring
psql -d personal_finance_tracker -c "SELECT * FROM analyze_query_performance('transactions');"

# Storage usage check
psql -d personal_finance_tracker -c "SELECT pg_size_pretty(pg_database_size(current_database()));"
```

### Log Monitoring
- **PostgreSQL logs**: Monitor for errors and performance issues
- **Backup logs**: Verify successful backup operations
- **Application logs**: Check for database connectivity issues

## 🚨 Troubleshooting

### Common Deployment Issues

| Issue | Cause | Solution |
|-------|--------|----------|
| Connection refused | PostgreSQL not running | Start PostgreSQL service |
| Authentication failed | Wrong password/user | Check credentials in connection_info.txt |
| Database exists | Previous deployment | Use different name or drop existing |
| Permission denied | Insufficient privileges | Check admin user permissions |
| File not found | Missing SQL files | Run check_project_status.sh |

### Backup/Restore Issues

| Issue | Cause | Solution |
|-------|--------|----------|
| Backup file empty | Connection/permission issue | Check database connectivity |
| Restore fails | Corrupted backup | Use integrity verification |
| Missing functions | Partial backup | Use full backup type |
| Permission errors | User privileges | Restore as admin user |

### Performance Issues
- **Slow queries**: Run performance analysis functions
- **Lock contention**: Check active connections and queries  
- **Storage space**: Monitor disk usage and cleanup old backups
- **Index problems**: Use index usage analysis tools

## 📚 Best Practices

### Development Environment
1. Use default settings for quick setup
2. Include sample data for testing
3. Run full test suite after deployment
4. Create regular development backups

### Production Environment  
1. Use custom database names and users
2. Implement automated backup schedules
3. Monitor system resources and performance
4. Maintain disaster recovery procedures
5. Document all configuration changes

### Backup Strategy
1. **Daily automated backups** with 30-day retention
2. **Weekly full backups** stored offsite
3. **Pre-maintenance backups** before any changes
4. **Quarterly backup restoration tests**

---

**Note**: These scripts are designed for PostgreSQL databases. Ensure PostgreSQL client tools (psql, pg_dump, pg_restore) are installed and accessible in your system PATH.