-- =====================================================
-- COMPREHENSIVE TABLE VERIFICATION SCRIPT
-- Personal Finance Tracker Database
-- =====================================================
-- This script checks the existence, structure, and data
-- for all tables in the Personal Finance Tracker system
-- =====================================================

\echo '================================================='
\echo 'PERSONAL FINANCE TRACKER - TABLE VERIFICATION'
\echo '================================================='

-- Set search path
SET search_path TO finance, public;

\echo ''
\echo '=== CHECKING DATABASE CONNECTION AND SCHEMA ==='

-- Check current database and schema
SELECT 
    current_database() as database_name,
    current_schema() as current_schema,
    current_user as current_user,
    session_user as session_user,
    current_timestamp as check_time;

\echo ''
\echo '=== LISTING ALL TABLES IN FINANCE SCHEMA ==='

-- List all tables in the finance schema
SELECT 
    schemaname,
    tablename,
    tableowner,
    hasindexes,
    hasrules,
    hastriggers
FROM pg_tables 
WHERE schemaname = 'finance'
ORDER BY tablename;

\echo ''
\echo '=== DETAILED TABLE INFORMATION ==='

\echo ''
\echo '--- 1. USERS TABLE ---'
-- Check users table
\d+ users
SELECT 'users' as table_name, COUNT(*) as record_count FROM users;

\echo ''
\echo '--- 2. ACCOUNT_TYPES TABLE ---'
-- Check account_types table
\d+ account_types
SELECT 'account_types' as table_name, COUNT(*) as record_count FROM account_types;
\echo 'Sample account types:'
SELECT type_id, type_name, allows_negative_balance, is_asset FROM account_types ORDER BY type_id LIMIT 5;

\echo ''
\echo '--- 3. ACCOUNTS TABLE ---'
-- Check accounts table
\d+ accounts
SELECT 'accounts' as table_name, COUNT(*) as record_count FROM accounts;
\echo 'Accounts by type:'
SELECT 
    at.type_name,
    COUNT(*) as account_count,
    SUM(a.current_balance) as total_balance
FROM accounts a
JOIN account_types at ON a.type_id = at.type_id
GROUP BY at.type_name
ORDER BY account_count DESC;

\echo ''
\echo '--- 4. CATEGORIES TABLE ---'
-- Check categories table
\d+ categories
SELECT 'categories' as table_name, COUNT(*) as record_count FROM categories;
\echo 'Categories by type:'
SELECT 
    category_type,
    COUNT(*) as category_count,
    COUNT(CASE WHEN is_system THEN 1 END) as system_categories,
    COUNT(CASE WHEN NOT is_system THEN 1 END) as user_categories
FROM categories
GROUP BY category_type;

\echo ''
\echo '--- 5. TRANSACTIONS TABLE ---'
-- Check transactions table
\d+ transactions
SELECT 'transactions' as table_name, COUNT(*) as record_count FROM transactions;
\echo 'Transaction summary by type:'
SELECT 
    transaction_type,
    COUNT(*) as transaction_count,
    SUM(amount) as total_amount,
    AVG(amount) as avg_amount
FROM transactions
GROUP BY transaction_type;

\echo ''
\echo '--- 6. RECURRING_TRANSACTIONS TABLE ---'
-- Check recurring_transactions table
\d+ recurring_transactions
SELECT 'recurring_transactions' as table_name, COUNT(*) as record_count FROM recurring_transactions;
\echo 'Recurring transactions by frequency:'
SELECT 
    frequency,
    COUNT(*) as recurring_count,
    COUNT(CASE WHEN is_active THEN 1 END) as active_count
FROM recurring_transactions
GROUP BY frequency;

\echo ''
\echo '--- 7. BUDGETS TABLE ---'
-- Check budgets table
\d+ budgets
SELECT 'budgets' as table_name, COUNT(*) as record_count FROM budgets;
\echo 'Budgets by period:'
SELECT 
    budget_period,
    COUNT(*) as budget_count,
    AVG(total_budget) as avg_budget
FROM budgets
GROUP BY budget_period;

\echo ''
\echo '--- 8. BUDGET_CATEGORIES TABLE ---'
-- Check budget_categories table
\d+ budget_categories
SELECT 'budget_categories' as table_name, COUNT(*) as record_count FROM budget_categories;
\echo 'Budget vs Spent summary:'
SELECT 
    COUNT(*) as total_budget_categories,
    SUM(allocated_amount) as total_allocated,
    SUM(spent_amount) as total_spent,
    SUM(allocated_amount) - SUM(spent_amount) as remaining_budget
FROM budget_categories;

\echo ''
\echo '--- 9. TRANSFERS TABLE ---'
-- Check transfers table
\d+ transfers
SELECT 'transfers' as table_name, COUNT(*) as record_count FROM transfers;
\echo 'Transfer summary:'
SELECT 
    COUNT(*) as total_transfers,
    SUM(amount) as total_transfer_amount,
    SUM(fee_amount) as total_fees,
    AVG(amount) as avg_transfer_amount
FROM transfers;

\echo ''
\echo '--- 10. AUDIT_LOG TABLE ---'
-- Check audit_log table
\d+ audit_log
SELECT 'audit_log' as table_name, COUNT(*) as record_count FROM audit_log;
\echo 'Audit log by operation:'
SELECT 
    table_name,
    operation,
    COUNT(*) as operation_count
FROM audit_log
GROUP BY table_name, operation
ORDER BY table_name, operation;

\echo ''
\echo '=== CHECKING TABLE RELATIONSHIPS ==='

-- Check foreign key constraints
SELECT 
    tc.table_name,
    tc.constraint_name,
    tc.constraint_type,
    kcu.column_name,
    ccu.table_name AS foreign_table_name,
    ccu.column_name AS foreign_column_name
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
JOIN information_schema.constraint_column_usage ccu ON ccu.constraint_name = tc.constraint_name
WHERE tc.table_schema = 'finance' 
  AND tc.constraint_type = 'FOREIGN KEY'
ORDER BY tc.table_name, tc.constraint_name;

\echo ''
\echo '=== CHECKING INDEXES ==='

-- Check indexes on all tables
SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'finance'
ORDER BY tablename, indexname;

\echo ''
\echo '=== CHECKING TRIGGERS ==='

-- Check triggers on all tables
SELECT 
    n.nspname AS schema_name,
    c.relname AS table_name,
    t.tgname AS trigger_name,
    t.tgenabled AS trigger_enabled,
    p.proname AS function_name
FROM pg_trigger t
JOIN pg_class c ON t.tgrelid = c.oid
JOIN pg_namespace n ON c.relnamespace = n.oid
LEFT JOIN pg_proc p ON t.tgfoid = p.oid
WHERE n.nspname = 'finance'
  AND NOT t.tgisinternal
ORDER BY c.relname, t.tgname;

\echo ''
\echo '=== CHECKING VIEWS ==='

-- Check views in the schema
SELECT 
    schemaname,
    viewname,
    viewowner,
    definition
FROM pg_views
WHERE schemaname = 'finance'
ORDER BY viewname;

\echo ''
\echo '=== ROW LEVEL SECURITY STATUS ==='

-- Check RLS status
SELECT 
    schemaname,
    tablename,
    rowsecurity as rls_enabled
FROM pg_tables
WHERE schemaname = 'finance'
ORDER BY tablename;

\echo ''
\echo '=== DATA INTEGRITY CHECKS ==='

-- Check for orphaned records (basic checks)
\echo 'Checking for data integrity issues...'

-- Check accounts without valid users
SELECT COUNT(*) as orphaned_accounts 
FROM accounts a
LEFT JOIN users u ON a.user_id = u.user_id
WHERE u.user_id IS NULL;

-- Check transactions without valid accounts
SELECT COUNT(*) as orphaned_transactions
FROM transactions t
LEFT JOIN accounts a ON t.account_id = a.account_id
WHERE a.account_id IS NULL;

-- Check transactions without valid categories
SELECT COUNT(*) as transactions_invalid_categories
FROM transactions t
LEFT JOIN categories c ON t.category_id = c.category_id
WHERE c.category_id IS NULL;

\echo ''
\echo '=== SUMMARY STATISTICS ==='

-- Overall database statistics
SELECT 
    'OVERALL DATABASE SUMMARY' as summary_type,
    (SELECT COUNT(*) FROM users) as total_users,
    (SELECT COUNT(*) FROM accounts) as total_accounts,
    (SELECT COUNT(*) FROM transactions) as total_transactions,
    (SELECT COUNT(*) FROM categories) as total_categories,
    (SELECT COUNT(*) FROM budgets) as total_budgets;

\echo ''
\echo '================================================='
\echo 'TABLE VERIFICATION COMPLETE'
\echo 'Review the output above for any issues or concerns'
\echo '================================================='