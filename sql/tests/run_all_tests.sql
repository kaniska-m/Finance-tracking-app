/*
========================================
TEST EXECUTION MASTER SCRIPT
Personal Finance Tracker Database
========================================

This master script runs all validation tests in the correct order:
1. Basic functionality tests
2. Business rule validation
3. Performance testing

Usage:
- Run after complete database setup
- Ensure sample data is loaded
- Review all test results for issues
*/

\echo '================================================='
\echo 'PERSONAL FINANCE TRACKER - MASTER TEST SUITE'
\echo '================================================='
\echo 'Starting comprehensive database validation...'
\echo ''

-- Check if database is properly set up
DO $$
DECLARE
    table_count INTEGER;
    procedure_count INTEGER;
    trigger_count INTEGER;
    view_count INTEGER;
BEGIN
    -- Count essential database objects
    SELECT COUNT(*) INTO table_count FROM information_schema.tables 
    WHERE table_schema = 'public' AND table_name IN ('users', 'accounts', 'transactions', 'categories', 'budgets');
    
    SELECT COUNT(*) INTO procedure_count FROM information_schema.routines 
    WHERE routine_schema = 'public' AND routine_type = 'FUNCTION';
    
    SELECT COUNT(*) INTO trigger_count FROM information_schema.triggers 
    WHERE trigger_schema = 'public';
    
    SELECT COUNT(*) INTO view_count FROM information_schema.views 
    WHERE table_schema = 'public';
    
    RAISE NOTICE 'Database Setup Check:';
    RAISE NOTICE '- Tables: % (expected: 5+)', table_count;
    RAISE NOTICE '- Functions/Procedures: %', procedure_count;
    RAISE NOTICE '- Triggers: %', trigger_count;
    RAISE NOTICE '- Views: %', view_count;
    
    IF table_count < 5 THEN
        RAISE EXCEPTION 'Database not properly set up. Missing core tables.';
    END IF;
    
    RAISE NOTICE 'Database setup verification PASSED ✓';
END;
$$;

\echo ''
\echo '============================================'
\echo 'PHASE 1: COMPREHENSIVE FUNCTIONALITY TESTS'
\echo '============================================'

-- Run comprehensive functionality tests
\i sql/tests/test_all_functions.sql

\echo ''
\echo '========================================='
\echo 'PHASE 2: BUSINESS RULE VALIDATION'
\echo '========================================='

-- Run business rule validation
\i sql/tests/test_business_rules.sql

\echo ''
\echo '======================================'
\echo 'PHASE 3: PERFORMANCE TESTING'
\echo '======================================'

-- Run performance tests
\i sql/tests/test_performance.sql

\echo ''
\echo '======================================'
\echo 'PHASE 4: FINAL VALIDATION SUMMARY'
\echo '======================================'

-- Generate final comprehensive report
DO $$
DECLARE
    user_count INTEGER;
    account_count INTEGER;
    transaction_count INTEGER;
    budget_count INTEGER;
    category_count INTEGER;
    total_balance DECIMAL(15,2);
    latest_transaction_date DATE;
    active_budget_count INTEGER;
BEGIN
    -- Get current database state
    SELECT COUNT(*) INTO user_count FROM users;
    SELECT COUNT(*) INTO account_count FROM accounts;
    SELECT COUNT(*) INTO transaction_count FROM transactions;
    SELECT COUNT(*) INTO budget_count FROM budgets;
    SELECT COUNT(*) INTO category_count FROM categories;
    SELECT SUM(balance) INTO total_balance FROM accounts;
    SELECT MAX(DATE(transaction_date)) INTO latest_transaction_date FROM transactions;
    SELECT COUNT(*) INTO active_budget_count FROM budgets WHERE end_date >= CURRENT_DATE;
    
    RAISE NOTICE '================================================';
    RAISE NOTICE 'FINAL DATABASE VALIDATION SUMMARY';
    RAISE NOTICE '================================================';
    RAISE NOTICE '';
    RAISE NOTICE 'DATABASE CONTENTS:';
    RAISE NOTICE '- Users: %', user_count;
    RAISE NOTICE '- Accounts: %', account_count;
    RAISE NOTICE '- Transactions: %', transaction_count;
    RAISE NOTICE '- Budgets: % (% active)', budget_count, active_budget_count;
    RAISE NOTICE '- Categories: %', category_count;
    RAISE NOTICE '- Total Balance Across All Accounts: $%', COALESCE(total_balance, 0);
    RAISE NOTICE '- Latest Transaction Date: %', latest_transaction_date;
    RAISE NOTICE '';
    
    -- Data quality checks
    IF user_count = 0 THEN
        RAISE WARNING 'No users found - consider loading sample data';
    END IF;
    
    IF transaction_count = 0 THEN
        RAISE WARNING 'No transactions found - database may be empty';
    END IF;
    
    IF total_balance IS NULL THEN
        RAISE WARNING 'Account balances appear to be NULL - check data integrity';
    END IF;
    
    RAISE NOTICE 'DATA QUALITY: All checks completed';
END;
$$;

-- Check for any remaining issues
\echo 'Checking for potential database issues...'

-- Check for users without accounts
DO $$
DECLARE
    users_without_accounts INTEGER;
BEGIN
    SELECT COUNT(*) INTO users_without_accounts
    FROM users u
    LEFT JOIN accounts a ON u.user_id = a.user_id
    WHERE a.user_id IS NULL;
    
    IF users_without_accounts > 0 THEN
        RAISE WARNING '% users found without accounts', users_without_accounts;
    ELSE
        RAISE NOTICE 'Account coverage: All users have accounts ✓';
    END IF;
END;
$$;

-- Check for accounts without transactions
DO $$
DECLARE
    accounts_without_transactions INTEGER;
BEGIN
    SELECT COUNT(*) INTO accounts_without_transactions
    FROM accounts a
    LEFT JOIN transactions t ON a.account_id = t.account_id
    WHERE t.account_id IS NULL;
    
    IF accounts_without_transactions > 0 THEN
        RAISE NOTICE 'Info: % accounts have no transactions (may be new accounts)', accounts_without_transactions;
    ELSE
        RAISE NOTICE 'Transaction coverage: All accounts have transactions ✓';
    END IF;
END;
$$;

-- Check for budget categories without allocations
DO $$
DECLARE
    budgets_without_categories INTEGER;
BEGIN
    SELECT COUNT(*) INTO budgets_without_categories
    FROM budgets b
    LEFT JOIN budget_categories bc ON b.budget_id = bc.budget_id
    WHERE bc.budget_id IS NULL;
    
    IF budgets_without_categories > 0 THEN
        RAISE WARNING '% budgets found without category allocations', budgets_without_categories;
    ELSE
        RAISE NOTICE 'Budget coverage: All budgets have category allocations ✓';
    END IF;
END;
$$;

-- Display sample data for verification
\echo 'Sample data verification:'
\echo 'Top 3 users by account count:'
SELECT 
    u.full_name,
    u.email,
    COUNT(a.account_id) as account_count,
    SUM(a.balance) as total_balance
FROM users u
LEFT JOIN accounts a ON u.user_id = a.user_id
GROUP BY u.user_id, u.full_name, u.email
ORDER BY account_count DESC, total_balance DESC
LIMIT 3;

\echo ''
\echo 'Recent transactions (last 5):'
SELECT 
    u.full_name,
    a.account_name,
    t.transaction_type,
    t.amount,
    t.description,
    t.transaction_date
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
ORDER BY t.transaction_date DESC, t.transaction_id DESC
LIMIT 5;

\echo ''
\echo 'Active budgets:'
SELECT 
    u.full_name,
    b.budget_name,
    b.total_limit,
    b.start_date,
    b.end_date,
    CASE WHEN b.end_date >= CURRENT_DATE THEN 'Active' ELSE 'Expired' END as status
FROM budgets b
JOIN users u ON b.user_id = u.user_id
ORDER BY b.end_date DESC
LIMIT 5;

\echo ''
\echo '================================================='
\echo 'MASTER TEST SUITE EXECUTION COMPLETED'
\echo '================================================='
\echo 'TEST SUMMARY:'
\echo '- ✓ Comprehensive functionality tests completed'
\echo '- ✓ Business rule validation completed'  
\echo '- ✓ Performance testing completed'
\echo '- ✓ Data integrity checks completed'
\echo ''
\echo 'NEXT STEPS:'
\echo '1. Review any WARNING messages above'
\echo '2. Check FAILED test results in previous sections'
\echo '3. Verify performance ratings meet requirements'
\echo '4. Address any identified issues before production'
\echo ''
\echo 'Database is ready for production if all tests PASSED! 🎉'
\echo '================================================='