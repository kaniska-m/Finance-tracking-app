# Database Schema Files

This directory contains the core PostgreSQL database schema files for the Personal Finance Tracker system. These files must be executed in the correct order to properly set up the database structure.

## Execution Order

Execute these files in the following sequence:

1. **01_create_database.sql** - Creates the database and initial setup
2. **02_create_tables.sql** - Creates all tables with relationships
3. **03_create_indexes.sql** - Adds performance optimization indexes
4. **04_create_constraints.sql** - Adds business rules and security

---

## File Details

### 01_create_database.sql

**Purpose:** Creates the main PostgreSQL database with proper configuration settings.

**What it does:**
- Creates the `personal_finance_db` database
- Sets up the `finance` schema namespace
- Configures locale and timezone settings
- Optimizes PostgreSQL performance parameters
- Sets up database-level security settings

**Key Components:**
- Database creation with UTF-8 encoding
- Schema creation for organized object management
- Performance tuning parameters
- Security and access configurations

**Usage:**
```sql
-- Connect as superuser (postgres) and run:
\i 01_create_database.sql
```

**Prerequisites:** PostgreSQL 12+ installed with superuser access

---

### 02_create_tables.sql

**Purpose:** Creates all database tables with proper relationships and data types.

**What it does:**
- Creates 7 main tables in normalized 3NF structure
- Establishes foreign key relationships
- Sets up data validation rules
- Defines primary and unique keys
- Creates audit columns (created_date, updated_date)

**Tables Created:**
1. **users** - User account information
2. **account_types** - Types of financial accounts (checking, savings, credit, etc.)
3. **accounts** - Individual user accounts
4. **categories** - Transaction categories (food, entertainment, etc.)
5. **transactions** - Financial transactions
6. **budgets** - Budget planning records
7. **budget_categories** - Budget allocations per category

**Key Features:**
- Referential integrity through foreign keys
- Data validation constraints
- Audit trails with timestamps
- Soft delete capabilities
- Normalized structure preventing data duplication

**Usage:**
```sql
-- After creating database, connect to personal_finance_db:
\c personal_finance_db
\i 02_create_tables.sql
```

**Prerequisites:** Database must exist (run 01_create_database.sql first)

---

### 03_create_indexes.sql

**Purpose:** Creates strategic database indexes for optimal query performance.

**What it does:**
- Creates indexes on frequently queried columns
- Adds composite indexes for complex queries
- Optimizes foreign key lookups
- Enables fast date range queries
- Improves JOIN operation performance

**Index Types:**
- **Primary Indexes:** Unique identification (already created with tables)
- **Foreign Key Indexes:** Speed up JOIN operations
- **Composite Indexes:** Multi-column queries (user_id + date)
- **Partial Indexes:** Filtered indexes for active records
- **Date Indexes:** Time-based query optimization

**Performance Benefits:**
- Faster user data retrieval
- Quick transaction searches by date
- Efficient account balance calculations
- Rapid budget analysis queries
- Improved reporting performance

**Usage:**
```sql
-- After creating tables:
\i 03_create_indexes.sql
```

**Prerequisites:** Tables must exist (run 02_create_tables.sql first)

---

### 04_create_constraints.sql

**Purpose:** Implements business rules, data validation, and security policies.

**What it does:**
- Adds CHECK constraints for data validation
- Creates business rule enforcement
- Sets up role-based access control (RBAC)
- Implements data security policies
- Establishes user permission levels

**Constraint Types:**
- **Data Validation:** Email formats, positive amounts, valid dates
- **Business Rules:** Account balance limits, transaction types
- **Security Policies:** Row-level security for multi-user access
- **Referential Integrity:** Additional relationship validations

**Security Features:**
- User role definitions (admin, regular_user, read_only)
- Row-level security policies
- Permission-based data access
- Audit trail protection

**Usage:**
```sql
-- After creating indexes:
\i 04_create_constraints.sql
```

**Prerequisites:** Tables and indexes must exist

---

## Complete Setup Example

```bash
# 1. Connect to PostgreSQL as superuser
psql -U postgres

# 2. Create database and initial setup
\i sql/schema/01_create_database.sql

# 3. Connect to the new database
\c personal_finance_db

# 4. Create tables
\i sql/schema/02_create_tables.sql

# 5. Add indexes for performance
\i sql/schema/03_create_indexes.sql

# 6. Apply constraints and security
\i sql/schema/04_create_constraints.sql
```

## Verification

After running all schema files, verify the setup:

```sql
-- Check if all tables were created
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'finance';

-- Verify indexes
SELECT indexname, tablename FROM pg_indexes 
WHERE schemaname = 'finance';

-- Check constraints
SELECT constraint_name, table_name, constraint_type 
FROM information_schema.table_constraints 
WHERE table_schema = 'finance';
```

## Troubleshooting

**Common Issues:**
- **Permission Denied:** Ensure you have superuser privileges for database creation
- **Database Exists:** Drop existing database or use a different name
- **Schema Not Found:** Verify the finance schema was created successfully
- **Constraint Violations:** Check data types and business rules

**Support:**
- Check PostgreSQL logs for detailed error messages
- Verify PostgreSQL version compatibility (12+)
- Ensure sufficient disk space for database creation