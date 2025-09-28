-- =====================================================
-- SIMPLE DATABASE VERIFICATION SCRIPT (pgAdmin Compatible)
-- Personal Finance Tracker Database
-- =====================================================
-- This script safely checks your database without column name errors
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- 1. BASIC DATABASE INFO
-- =====================================================

SELECT '=== DATABASE CONNECTION INFO ===' as section;

SELECT 
    current_database() as database_name,
    current_schema() as schema_name,
    current_user as user_name,
    now() as connection_time;

-- =====================================================
-- 2. TABLE EXISTENCE CHECK
-- =====================================================

SELECT '=== FINANCE SCHEMA TABLES ===' as section;

SELECT 
    tablename as table_name,
    tableowner as owner
FROM pg_tables 
WHERE schemaname = 'finance' 
ORDER BY tablename;

-- =====================================================
-- 3. TABLE RECORD COUNTS
-- =====================================================

SELECT '=== TABLE RECORD COUNTS ===' as section;

SELECT 
    'users' as table_name,
    COUNT(*) as records
FROM users

UNION ALL

SELECT 
    'account_types' as table_name,
    COUNT(*) as records
FROM account_types

UNION ALL

SELECT 
    'accounts' as table_name,
    COUNT(*) as records
FROM accounts

UNION ALL

SELECT 
    'categories' as table_name,
    COUNT(*) as records
FROM categories

UNION ALL

SELECT 
    'transactions' as table_name,
    COUNT(*) as records
FROM transactions

UNION ALL

SELECT 
    'recurring_transactions' as table_name,
    COUNT(*) as records
FROM recurring_transactions

UNION ALL

SELECT 
    'budgets' as table_name,
    COUNT(*) as records
FROM budgets

UNION ALL

SELECT 
    'budget_categories' as table_name,
    COUNT(*) as records
FROM budget_categories

UNION ALL

SELECT 
    'transfers' as table_name,
    COUNT(*) as records
FROM transfers

UNION ALL

SELECT 
    'audit_log' as table_name,
    COUNT(*) as records
FROM audit_log

ORDER BY table_name;

-- =====================================================
-- 4. INDEX COUNT CHECK
-- =====================================================

SELECT '=== INDEX COUNT ===' as section;

SELECT 
    COUNT(*) as total_indexes
FROM pg_indexes 
WHERE schemaname = 'finance';

-- =====================================================
-- 5. FUNCTION COUNT CHECK
-- =====================================================

SELECT '=== FUNCTION COUNT ===' as section;

SELECT 
    COUNT(*) as total_functions
FROM information_schema.routines 
WHERE routine_schema = 'finance';

-- =====================================================
-- 6. TABLE COLUMNS CHECK
-- =====================================================

SELECT '=== COLUMN COUNTS PER TABLE ===' as section;

SELECT 
    table_name,
    COUNT(*) as column_count
FROM information_schema.columns 
WHERE table_schema = 'finance'
GROUP BY table_name
ORDER BY table_name;

-- =====================================================
-- 7. CONSTRAINTS CHECK
-- =====================================================

SELECT '=== CONSTRAINT COUNTS ===' as section;

SELECT 
    constraint_type,
    COUNT(*) as count
FROM information_schema.table_constraints 
WHERE table_schema = 'finance'
GROUP BY constraint_type
ORDER BY constraint_type;

-- =====================================================
-- 8. SAMPLE DATA (SAFE QUERIES)
-- =====================================================

SELECT '=== ACCOUNT TYPES (should have data) ===' as section;

SELECT * FROM account_types LIMIT 5;

-- =====================================================
-- 9. DATABASE SIZE
-- =====================================================

SELECT '=== DATABASE SIZE ===' as section;

SELECT 
    pg_size_pretty(pg_database_size(current_database())) as database_size;

-- =====================================================
-- 10. VERIFICATION SUMMARY
-- =====================================================

SELECT '=== VERIFICATION SUMMARY ===' as section;

SELECT 
    'Database Setup' as component,
    CASE 
        WHEN (SELECT COUNT(*) FROM pg_tables WHERE schemaname = 'finance') = 10 
        THEN '✅ COMPLETE (10 tables found)'
        ELSE '❌ INCOMPLETE'
    END as status

UNION ALL

SELECT 
    'Indexes' as component,
    CASE 
        WHEN (SELECT COUNT(*) FROM pg_indexes WHERE schemaname = 'finance') > 20 
        THEN '✅ CREATED (' || (SELECT COUNT(*) FROM pg_indexes WHERE schemaname = 'finance') || ' indexes)'
        ELSE '⚠️ LIMITED INDEXES'
    END as status

UNION ALL

SELECT 
    'Functions' as component,
    CASE 
        WHEN (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema = 'finance') > 10 
        THEN '✅ CREATED (' || (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema = 'finance') || ' functions)'
        ELSE '⚠️ LIMITED FUNCTIONS'
    END as status;

-- =====================================================
-- VERIFICATION COMPLETE
-- =====================================================

SELECT '=== VERIFICATION COMPLETE ===' as final_status,
       current_timestamp as completed_at;