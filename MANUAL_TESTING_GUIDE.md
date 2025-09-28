# 🔍 Manual Database Testing Guide
## Personal Finance Tracker - Step-by-Step Testing

This guide walks you through manually checking your database tables and testing your queries.

---

## 🚀 **Quick Start - 3 Ways to Test**

### **Option 1: PostgreSQL Command Line (psql)**
```bash
# Connect to your database
psql -h localhost -p 5432 -d personal_finance_tracker -U finance_user

# Run testing scripts
\i c:\DBMS\project\sql\manual_testing.sql
```

### **Option 2: GUI Tool (pgAdmin, DBeaver, etc.)**
1. Connect to your database
2. Open SQL editor
3. Copy and paste queries from the testing files
4. Execute them one by one

### **Option 3: Your Web Application**
1. Use your backend API endpoints
2. Check data through your frontend
3. Validate results in database

---

## 📋 **Step-by-Step Manual Testing Process**

### **STEP 1: Basic Connection Test**
```sql
-- Test your connection
SELECT 
    current_database() as database_name,
    current_user as user_name,
    now() as connection_time;

-- Expected: Should return your database name and current time
```

### **STEP 2: Check Table Existence**
```sql
-- List all your tables
SELECT tablename 
FROM pg_tables 
WHERE schemaname = 'finance' 
ORDER BY tablename;

-- Expected: Should show all 10 tables:
-- accounts, account_types, audit_log, budget_categories, 
-- budgets, categories, recurring_transactions, transfers, 
-- transactions, users
```

### **STEP 3: Verify Table Structure**
```sql
-- Check structure of each table
\d users
\d accounts  
\d transactions

-- Expected: Should show columns, data types, constraints
```

### **STEP 4: Check Sample Data**
```sql
-- Check if you have users
SELECT COUNT(*) FROM users;

-- Check account types (should have 10 default types)
SELECT COUNT(*) FROM account_types;

-- Check categories (should have default system categories)
SELECT COUNT(*) FROM categories WHERE is_system = TRUE;

-- Expected: 
-- users: 0 or more (depends on your data)
-- account_types: exactly 10
-- categories: 13 system categories
```

### **STEP 5: Test Data Relationships**
```sql
-- Check for orphaned records (should all return 0)
SELECT COUNT(*) FROM accounts a 
LEFT JOIN users u ON a.user_id = u.user_id 
WHERE u.user_id IS NULL;

SELECT COUNT(*) FROM transactions t 
LEFT JOIN accounts a ON t.account_id = a.account_id 
WHERE a.account_id IS NULL;

-- Expected: All should return 0
```

---

## 🧪 **Testing Scenarios by Table**

### **👥 USERS Table**
```sql
-- 1. Check user data
SELECT user_id, username, email, is_active FROM users;

-- 2. Test constraints
-- Try invalid email (should fail if constraint exists)
-- INSERT INTO users (username, email, first_name, last_name) 
-- VALUES ('test', 'invalid-email', 'Test', 'User');
```

### **🏦 ACCOUNTS Table** 
```sql
-- 1. Check accounts by type
SELECT 
    at.type_name,
    COUNT(a.account_id) as count,
    SUM(a.current_balance) as total_balance
FROM accounts a
JOIN account_types at ON a.type_id = at.type_id
GROUP BY at.type_name;

-- 2. Check for negative balances where not allowed
SELECT a.account_name, a.current_balance, at.allows_negative_balance
FROM accounts a
JOIN account_types at ON a.type_id = at.type_id
WHERE a.current_balance < 0 AND at.allows_negative_balance = FALSE;
```

### **💰 TRANSACTIONS Table**
```sql
-- 1. Transaction summary by type
SELECT 
    transaction_type,
    COUNT(*) as count,
    SUM(amount) as total,
    AVG(amount) as average
FROM transactions
GROUP BY transaction_type;

-- 2. Recent transactions
SELECT 
    transaction_date,
    transaction_type, 
    amount,
    description
FROM transactions 
ORDER BY transaction_date DESC 
LIMIT 10;
```

### **📊 BUDGETS Table**
```sql
-- 1. Budget vs spending analysis
SELECT 
    bc.allocated_amount,
    bc.spent_amount,
    bc.allocated_amount - bc.spent_amount as remaining,
    c.category_name
FROM budget_categories bc
JOIN categories c ON bc.category_id = c.category_id
JOIN budgets b ON bc.budget_id = b.budget_id
WHERE b.is_active = TRUE;
```

---

## 🔧 **Testing Your Stored Procedures**

### **Test User Registration**
```sql
-- 1. Check current user count
SELECT COUNT(*) FROM users;

-- 2. Try to register a new user (uncomment to test)
-- SELECT register_user('testuser', 'test@email.com', 'password123', 'Test', 'User');

-- 3. Verify user was created
-- SELECT * FROM users WHERE username = 'testuser';
```

### **Test Transaction Creation**
```sql
-- 1. Check account balance before
SELECT current_balance FROM accounts WHERE account_id = 1;

-- 2. Create a test transaction (uncomment to test)
-- SELECT create_transaction(1, 8, 'EXPENSE', 50.00, 'Test expense', CURRENT_DATE);

-- 3. Check balance after (should be automatically updated)
SELECT current_balance FROM accounts WHERE account_id = 1;
```

### **Test Balance Calculations**
```sql
-- Compare stored vs calculated balance
SELECT 
    account_id,
    current_balance as stored,
    calculate_account_balance(account_id) as calculated,
    ABS(current_balance - calculate_account_balance(account_id)) as difference
FROM accounts
WHERE ABS(current_balance - calculate_account_balance(account_id)) > 0.01;

-- Expected: Should return no rows (empty result)
```

---

## 🛡️ **Testing Triggers**

### **Balance Update Triggers**
```sql
-- 1. Get balance before
SELECT current_balance FROM accounts WHERE account_id = 1;

-- 2. Insert transaction manually (triggers should fire)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date)
VALUES (1, 8, 'EXPENSE', 25.00, 'Trigger test', CURRENT_DATE);

-- 3. Check balance after (should be updated automatically)
SELECT current_balance FROM accounts WHERE account_id = 1;
```

### **Data Protection Triggers**
```sql
-- Try to delete system category (should fail)
DELETE FROM categories WHERE is_system = TRUE LIMIT 1;

-- Try to delete account with transactions (should fail) 
DELETE FROM accounts WHERE account_id IN (
    SELECT DISTINCT account_id FROM transactions LIMIT 1
);
```

---

## 📊 **Performance and Data Integrity Tests**

### **Check for Data Inconsistencies**
```sql
-- Run built-in consistency check
SELECT * FROM check_data_consistency();

-- Manual balance verification
SELECT COUNT(*) as accounts_with_balance_issues
FROM accounts a
WHERE ABS(a.current_balance - calculate_account_balance(a.account_id)) > 0.01;
```

### **Performance Tests**
```sql
-- Check query performance on large tables
EXPLAIN ANALYZE SELECT * FROM transactions 
WHERE transaction_date >= CURRENT_DATE - INTERVAL '30 days';

-- Check index usage
SELECT schemaname, tablename, indexname 
FROM pg_indexes 
WHERE schemaname = 'finance';
```

---

## ⚠️ **Common Issues to Look For**

### **❌ Data Issues**
- [ ] Negative balances in accounts that don't allow them
- [ ] Orphaned records (transactions without accounts)
- [ ] Missing required fields (NULL values where not allowed)
- [ ] Balance mismatches (stored vs calculated)

### **❌ Constraint Issues**
- [ ] Invalid email formats
- [ ] Duplicate usernames/emails
- [ ] Invalid date ranges
- [ ] Foreign key violations

### **❌ Business Logic Issues**
- [ ] Budget overruns without warnings
- [ ] Transfers between same account
- [ ] Inactive accounts still accepting transactions
- [ ] System categories being modified

---

## 🧹 **Cleanup Test Data**

```sql
-- Clean up test data (be careful!)
-- DELETE FROM transactions WHERE description LIKE '%test%';
-- DELETE FROM users WHERE username LIKE 'test%';
-- 
-- Or better yet, use transactions:
-- BEGIN;
-- ... run your tests ...
-- ROLLBACK;  -- This undoes all changes
```

---

## 📝 **Testing Checklist**

- [ ] All 10 tables exist and have correct structure
- [ ] Default account types (10) are present  
- [ ] Default categories (13) are present
- [ ] No orphaned records
- [ ] Balance calculations are correct
- [ ] Triggers fire correctly
- [ ] Stored procedures work as expected
- [ ] Data constraints are enforced
- [ ] Foreign key relationships work
- [ ] Audit trail is being maintained

---

## 🆘 **Troubleshooting**

### **Connection Issues**
- Check PostgreSQL is running
- Verify host, port, database name
- Confirm user permissions
- Check password

### **Permission Issues**
```sql
-- Check current user permissions
SELECT current_user, session_user;

-- Check table permissions
SELECT table_name, privilege_type 
FROM information_schema.table_privileges 
WHERE grantee = current_user;
```

### **Missing Objects**
- Run schema creation scripts first
- Check search_path setting
- Verify objects are in correct schema

---

## 💡 **Pro Tips**

1. **Start Small**: Test one table at a time
2. **Use Transactions**: Wrap tests in BEGIN/ROLLBACK
3. **Check Logs**: Look at PostgreSQL logs for errors
4. **Document Issues**: Keep track of what you find
5. **Test Incrementally**: Don't load all data at once
6. **Backup First**: Always backup before testing
7. **Use Real Data**: Test with realistic scenarios