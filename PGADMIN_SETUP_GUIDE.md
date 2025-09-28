# pgAdmin SQL File Execution Guide
## Personal Finance Tracker Database Setup

### ✅ Pre-Setup Checklist
- [ ] pgAdmin 4 is installed and running
- [ ] PostgreSQL service is running
- [ ] You know your postgres user password

---

## 📋 Step-by-Step Process

### Step 1: Connect to PostgreSQL
1. Open pgAdmin 4
2. Create master password (first time only)
3. Right-click "Servers" → "Register" → "Server"
4. Fill connection details:
   - **Name:** Local PostgreSQL Server
   - **Host:** localhost
   - **Port:** 5432
   - **Username:** postgres
   - **Password:** [your postgres password]
5. Click "Save"

### Step 2: Create Database
1. Expand your server connection
2. Right-click "Databases" → "Create" → "Database"
3. **Database Name:** personal_finance_tracker
4. **Owner:** postgres
5. Click "Save"

### Step 3: Create User
1. Right-click "Login/Group Roles" → "Create" → "Login/Group Role"
2. **General Tab:**
   - Name: finance_user
3. **Definition Tab:**
   - Password: Mkaniska@123
4. **Privileges Tab:**
   - Can login?: ✅ Yes
5. Click "Save"

### Step 4: Grant Permissions
1. Right-click your database → "Properties"
2. **Security Tab → Privileges**
3. Add finance_user with ALL privileges
4. Click "Save"

### Step 5: Execute SQL Files (IN ORDER)

#### File 1: Database Setup
1. Right-click database → "Query Tool"
2. Open file: `c:\DBMS\project\sql\schema\01_create_database.sql`
3. Click Execute (▶️) or press F5
4. Check Messages tab for success

#### File 2: Create Tables
1. New Query Tool tab
2. Open file: `c:\DBMS\project\sql\schema\02_create_tables.sql`
3. Execute and verify success

#### File 3: Create Indexes
1. New Query Tool tab
2. Open file: `c:\DBMS\project\sql\schema\03_create_indexes.sql`
3. Execute and verify success

#### File 4: Create Constraints
1. New Query Tool tab
2. Open file: `c:\DBMS\project\sql\schema\04_create_constraints.sql`
3. Execute and verify success

### Step 6: Execute Procedures (Optional)
- `sql\procedures\user_management.sql`
- `sql\procedures\account_operations.sql`
- `sql\procedures\transaction_operations.sql`
- `sql\procedures\budget_management.sql`

### Step 7: Execute Triggers
- `sql\triggers\balance_triggers.sql`

### Step 8: Execute Views
- `sql\views\financial_reports.sql`
- `sql\views\analytics_views.sql`

### Step 9: Add Sample Data (Optional)
- `sql\sample_data\insert_sample_data.sql`

### Step 10: Run Tests
- `sql\tests\test_all_functions.sql`
- `sql\manual_testing.sql`
- `sql\data_validation.sql`

---

## 🔍 Verification Steps

After each file execution:
1. Check **Messages tab** for "Query returned successfully"
2. Look for any ERROR messages
3. Refresh the Object Browser (F5)
4. Verify new objects appear (tables, functions, etc.)

### Final Verification:
```sql
-- Run this query to see all your tables:
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'finance';

-- Should show: accounts, account_types, audit_log, 
-- budget_categories, budgets, categories, 
-- recurring_transactions, transactions, transfers, users
```

---

## 🚨 Troubleshooting

### Common Issues:
- **Permission Denied:** Make sure you're connected as postgres user
- **Database Not Found:** Create database first using Step 2
- **User Not Found:** Create user using Step 3
- **Syntax Errors:** Check file for Windows/Unix line ending issues

### Solutions:
- Always run files in the correct order
- Check Messages tab for specific error details
- Refresh Object Browser after changes
- Use correct schema (finance) in queries

---

## 💡 pgAdmin Tips

### Useful Features:
- **Dashboard:** Monitor server performance
- **Object Browser:** Navigate database structure
- **Query History:** Review previous queries
- **Export Data:** Backup your data
- **Import Data:** Restore from backups

### Keyboard Shortcuts:
- **F5:** Execute query
- **Ctrl+Shift+Enter:** Execute selected text
- **Ctrl+/:** Comment/uncomment lines
- **Ctrl+Space:** Auto-complete