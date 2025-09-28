-- =====================================================
-- PGADMIN COMPATIBLE DATABASE VERIFICATION SCRIPT
-- Personal Finance Tracker Database
-- =====================================================
-- This script checks your database setup and table structure
-- Compatible with pgAdmin Query Tool
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- 1. DATABASE CONNECTION AND SCHEMA CHECK
-- =====================================================

SELECT '=== DATABASE CONNECTION AND SCHEMA CHECK ===' as check_section;

-- Check what database you're connected to
SELECT 
    current_database() as database_name,
    current_schema() as schema_name,
    current_user as user_name,
    version() as postgres_version,
    now() as connection_time;

-- List all tables in your finance schema
SELECT '=== TABLES IN FINANCE SCHEMA ===' as section;

SELECT tablename, tableowner, schemaname
FROM pg_tables 
WHERE schemaname = 'finance' 
ORDER BY tablename;

-- =====================================================
-- 2. TABLE STRUCTURE AND RECORD COUNTS
-- =====================================================

SELECT '=== TABLE RECORD COUNTS ===' as section;

-- Get record count for each table
SELECT 
    'users' as table_name,
    COUNT(*) as record_count
FROM users

UNION ALL

SELECT 
    'account_types' as table_name,
    COUNT(*) as record_count
FROM account_types

UNION ALL

SELECT 
    'accounts' as table_name,
    COUNT(*) as record_count
FROM accounts

UNION ALL

SELECT 
    'categories' as table_name,
    COUNT(*) as record_count
FROM categories

UNION ALL

SELECT 
    'transactions' as table_name,
    COUNT(*) as record_count
FROM transactions

UNION ALL

SELECT 
    'recurring_transactions' as table_name,
    COUNT(*) as record_count
FROM recurring_transactions

UNION ALL

SELECT 
    'budgets' as table_name,
    COUNT(*) as record_count
FROM budgets

UNION ALL

SELECT 
    'budget_categories' as table_name,
    COUNT(*) as record_count
FROM budget_categories

UNION ALL

SELECT 
    'transfers' as table_name,
    COUNT(*) as record_count
FROM transfers

UNION ALL

SELECT 
    'audit_log' as table_name,
    COUNT(*) as record_count
FROM audit_log

ORDER BY table_name;

-- =====================================================
-- 3. CHECK INDEXES AND PERFORMANCE OBJECTS
-- =====================================================

SELECT '=== INDEXES IN FINANCE SCHEMA ===' as section;

SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes 
WHERE schemaname = 'finance'
ORDER BY tablename, indexname;

-- =====================================================
-- 4. CHECK FUNCTIONS AND PROCEDURES
-- =====================================================

SELECT '=== FUNCTIONS IN FINANCE SCHEMA ===' as section;

SELECT 
    routine_name,
    routine_type,
    data_type as return_type
FROM information_schema.routines 
WHERE routine_schema = 'finance'
ORDER BY routine_name;

-- =====================================================
-- 5. CHECK CONSTRAINTS
-- =====================================================

SELECT '=== CONSTRAINTS IN FINANCE SCHEMA ===' as section;

SELECT 
    table_name,
    constraint_name,
    constraint_type
FROM information_schema.table_constraints 
WHERE table_schema = 'finance'
ORDER BY table_name, constraint_type;

-- =====================================================
-- 6. SAMPLE DATA FROM KEY TABLES (if any exists)
-- =====================================================

SELECT '=== SAMPLE DATA CHECK ===' as section;

-- Check if account_types has default data
SELECT 'account_types sample:' as info;
SELECT type_id, type_name, allows_negative_balance 
FROM account_types 
LIMIT 5;

-- Check if any users exist
SELECT 'users sample:' as info;
SELECT user_id, username, email, is_active, date_created 
FROM users 
LIMIT 3;

-- Check if any accounts exist
SELECT 'accounts sample:' as info;
SELECT account_id, user_id, account_name, current_balance, is_active 
FROM accounts 
LIMIT 3;

-- =====================================================
-- 7. SYSTEM HEALTH CHECK
-- =====================================================

SELECT '=== SYSTEM HEALTH CHECK ===' as section;

-- Check database size
SELECT 
    pg_database.datname as database_name,
    pg_size_pretty(pg_database_size(pg_database.datname)) AS database_size
FROM pg_database 
WHERE datname = current_database();

-- Check schema objects count
SELECT 
    'Tables' as object_type,
    COUNT(*) as count
FROM information_schema.tables 
WHERE table_schema = 'finance'

UNION ALL

SELECT 
    'Functions' as object_type,
    COUNT(*) as count
FROM information_schema.routines 
WHERE routine_schema = 'finance'

UNION ALL

SELECT 
    'Indexes' as object_type,
    COUNT(*) as count
FROM pg_indexes 
WHERE schemaname = 'finance'

UNION ALL

SELECT 
    'Constraints' as object_type,
    COUNT(*) as count
FROM information_schema.table_constraints 
WHERE table_schema = 'finance';

-- =====================================================
-- VERIFICATION COMPLETE
-- =====================================================

SELECT '=== DATABASE VERIFICATION COMPLETE ===' as final_message;
SELECT 
    'Your Personal Finance Tracker database setup is ready!' as status,
    current_timestamp as completed_at;