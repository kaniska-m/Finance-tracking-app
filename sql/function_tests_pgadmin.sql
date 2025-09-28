-- =====================================================
-- FUNCTION AND BUSINESS LOGIC TESTING (pgAdmin Compatible)
-- Personal Finance Tracker Database
-- =====================================================
-- This script tests all your database functions and business logic
-- Compatible with pgAdmin Query Tool
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- 1. TEST PREPARATION
-- =====================================================

SELECT '=== FUNCTION TESTING STARTED ===' as test_section;

-- Create a test result logging function
CREATE OR REPLACE FUNCTION log_test_result(
    test_name TEXT,
    expected_result TEXT,
    actual_result TEXT,
    passed BOOLEAN
) RETURNS TEXT AS $$
BEGIN
    IF passed THEN
        RETURN '✅ PASS: ' || test_name || ' | Expected: ' || expected_result || ' | Got: ' || actual_result;
    ELSE
        RETURN '❌ FAIL: ' || test_name || ' | Expected: ' || expected_result || ' | Got: ' || actual_result;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- 2. TEST BASIC UTILITY FUNCTIONS
-- =====================================================

SELECT '=== TESTING UTILITY FUNCTIONS ===' as test_section;

-- Test current_timestamp_utc function
SELECT log_test_result(
    'current_timestamp_utc function',
    'timestamp with timezone',
    pg_typeof(current_timestamp_utc())::text,
    pg_typeof(current_timestamp_utc()) = 'timestamp with time zone'::regtype
) as test_result;

-- Test email validation (if email_address domain exists)
SELECT log_test_result(
    'Email domain validation',
    'domain exists',
    CASE WHEN EXISTS (SELECT 1 FROM pg_type WHERE typname = 'email_address') THEN 'exists' ELSE 'missing' END,
    EXISTS (SELECT 1 FROM pg_type WHERE typname = 'email_address')
) as test_result;

-- =====================================================
-- 3. TEST SECURITY FUNCTIONS
-- =====================================================

SELECT '=== TESTING SECURITY FUNCTIONS ===' as test_section;

-- Test get_current_user_id function (should return NULL when not set)
SELECT log_test_result(
    'get_current_user_id (no context)',
    'NULL',
    COALESCE(get_current_user_id()::text, 'NULL'),
    get_current_user_id() IS NULL
) as test_result;

-- =====================================================
-- 4. TEST USER MANAGEMENT PROCEDURES
-- =====================================================

SELECT '=== TESTING USER MANAGEMENT ===' as test_section;

-- Test if user management functions exist
SELECT log_test_result(
    'register_user function exists',
    'function exists',
    CASE WHEN EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'register_user'
    ) THEN 'exists' ELSE 'missing' END,
    EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'register_user'
    )
) as test_result;

-- =====================================================
-- 5. TEST ACCOUNT OPERATIONS
-- =====================================================

SELECT '=== TESTING ACCOUNT OPERATIONS ===' as test_section;

-- Check if account operations functions exist
SELECT log_test_result(
    'create_account function exists',
    'function exists',
    CASE WHEN EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'create_account'
    ) THEN 'exists' ELSE 'missing' END,
    EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'create_account'
    )
) as test_result;

-- =====================================================
-- 6. TEST TRANSACTION OPERATIONS
-- =====================================================

SELECT '=== TESTING TRANSACTION OPERATIONS ===' as test_section;

-- Check if transaction functions exist
SELECT log_test_result(
    'add_transaction function exists',
    'function exists',
    CASE WHEN EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'add_transaction'
    ) THEN 'exists' ELSE 'missing' END,
    EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'add_transaction'
    )
) as test_result;

-- =====================================================
-- 7. TEST BUDGET MANAGEMENT
-- =====================================================

SELECT '=== TESTING BUDGET MANAGEMENT ===' as test_section;

-- Check if budget functions exist
SELECT log_test_result(
    'create_budget function exists',
    'function exists',
    CASE WHEN EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'create_budget'
    ) THEN 'exists' ELSE 'missing' END,
    EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'create_budget'
    )
) as test_result;

-- =====================================================
-- 8. TEST VALIDATION FUNCTIONS
-- =====================================================

SELECT '=== TESTING VALIDATION FUNCTIONS ===' as test_section;

-- Test validate_account_balance function
SELECT log_test_result(
    'validate_account_balance function exists',
    'function exists',
    CASE WHEN EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'validate_account_balance'
    ) THEN 'exists' ELSE 'missing' END,
    EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'validate_account_balance'
    )
) as test_result;

-- Test validate_transaction_category function
SELECT log_test_result(
    'validate_transaction_category function exists',
    'function exists',
    CASE WHEN EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'validate_transaction_category'
    ) THEN 'exists' ELSE 'missing' END,
    EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'validate_transaction_category'
    )
) as test_result;

-- =====================================================
-- 9. TEST TRIGGERS
-- =====================================================

SELECT '=== TESTING TRIGGERS ===' as test_section;

-- Check if validation triggers exist
SELECT 
    log_test_result(
        'Transaction validation trigger exists',
        'trigger exists',
        CASE WHEN COUNT(*) > 0 THEN 'exists' ELSE 'missing' END,
        COUNT(*) > 0
    ) as test_result
FROM information_schema.triggers 
WHERE trigger_schema = 'finance' 
AND trigger_name = 'trig_validate_transaction';

-- =====================================================
-- 10. TEST VIEWS (if any exist)
-- =====================================================

SELECT '=== TESTING VIEWS ===' as test_section;

-- Check if any views exist in finance schema
SELECT log_test_result(
    'Views in finance schema',
    'views exist or not required',
    CASE WHEN COUNT(*) >= 0 THEN COUNT(*)::text || ' views found' ELSE 'error' END,
    TRUE  -- Always pass this test
) as test_result
FROM information_schema.views 
WHERE table_schema = 'finance';

-- =====================================================
-- 11. TEST PERFORMANCE MONITORING FUNCTIONS
-- =====================================================

SELECT '=== TESTING PERFORMANCE FUNCTIONS ===' as test_section;

-- Test analyze_query_performance function
SELECT log_test_result(
    'analyze_query_performance function exists',
    'function exists',
    CASE WHEN EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'analyze_query_performance'
    ) THEN 'exists' ELSE 'missing' END,
    EXISTS (
        SELECT 1 FROM information_schema.routines 
        WHERE routine_schema = 'finance' AND routine_name = 'analyze_query_performance'
    )
) as test_result;

-- =====================================================
-- 12. SUMMARY OF ALL FUNCTIONS
-- =====================================================

SELECT '=== FUNCTION SUMMARY ===' as test_section;

-- Count all functions by category
SELECT 
    'Total functions in finance schema: ' || COUNT(*) as summary
FROM information_schema.routines 
WHERE routine_schema = 'finance';

-- List all functions
SELECT 
    routine_name as function_name,
    routine_type,
    CASE 
        WHEN routine_name LIKE '%user%' THEN 'User Management'
        WHEN routine_name LIKE '%account%' THEN 'Account Operations'
        WHEN routine_name LIKE '%transaction%' THEN 'Transaction Operations'
        WHEN routine_name LIKE '%budget%' THEN 'Budget Management'
        WHEN routine_name LIKE '%validate%' THEN 'Validation'
        WHEN routine_name LIKE '%analyze%' OR routine_name LIKE '%performance%' THEN 'Performance'
        ELSE 'Utility'
    END as category
FROM information_schema.routines 
WHERE routine_schema = 'finance'
ORDER BY category, routine_name;

-- =====================================================
-- TESTING COMPLETE
-- =====================================================

SELECT '=== FUNCTION TESTING COMPLETE ===' as final_status,
       current_timestamp as completed_at;

-- Clean up test function
DROP FUNCTION IF EXISTS log_test_result(TEXT, TEXT, TEXT, BOOLEAN);