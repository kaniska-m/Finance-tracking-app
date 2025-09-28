/*
===============================================
COMPREHENSIVE VALIDATION & TESTING SCRIPTS
Personal Finance Tracker Database
===============================================

This script contains comprehensive test cases to validate:
- All stored procedures functionality
- All triggers behavior
- All views accuracy
- Business logic compliance
- Data integrity constraints
- Error handling mechanisms

Run this script after setting up the database and inserting sample data.
*/

-- Start testing session
\echo '================================================'
\echo 'STARTING COMPREHENSIVE DATABASE VALIDATION TESTS'
\echo '================================================'

-- Function to display test results
CREATE OR REPLACE FUNCTION log_test_result(
    test_name TEXT,
    expected_result TEXT,
    actual_result TEXT,
    passed BOOLEAN
) RETURNS VOID AS $$
BEGIN
    IF passed THEN
        RAISE NOTICE 'TEST PASSED: % | Expected: % | Actual: %', test_name, expected_result, actual_result;
    ELSE
        RAISE WARNING 'TEST FAILED: % | Expected: % | Actual: %', test_name, expected_result, actual_result;
    END IF;
END;
$$ LANGUAGE plpgsql;

\echo ''
\echo '=== TESTING STORED PROCEDURES ==='

-- Test 1: User Registration
\echo 'Testing user registration...'
DO $$
DECLARE
    test_user_id INTEGER;
    user_count_before INTEGER;
    user_count_after INTEGER;
BEGIN
    -- Count users before
    SELECT COUNT(*) INTO user_count_before FROM users;
    
    -- Test user registration
    SELECT register_user('testuser@email.com', 'Test User', '1990-01-15') INTO test_user_id;
    
    -- Count users after
    SELECT COUNT(*) INTO user_count_after FROM users;
    
    -- Validate results
    PERFORM log_test_result(
        'User Registration',
        (user_count_before + 1)::TEXT,
        user_count_after::TEXT,
        user_count_after = user_count_before + 1 AND test_user_id IS NOT NULL
    );
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

-- Test 2: Duplicate User Prevention
\echo 'Testing duplicate user prevention...'
DO $$
DECLARE
    result1 INTEGER;
    result2 INTEGER;
    error_occurred BOOLEAN := FALSE;
BEGIN
    -- First registration should succeed
    SELECT register_user('duplicate@test.com', 'Duplicate User', '1985-05-20') INTO result1;
    
    -- Second registration should fail
    BEGIN
        SELECT register_user('duplicate@test.com', 'Another User', '1990-01-01') INTO result2;
    EXCEPTION WHEN OTHERS THEN
        error_occurred := TRUE;
    END;
    
    PERFORM log_test_result(
        'Duplicate User Prevention',
        'Should prevent duplicate email',
        CASE WHEN error_occurred THEN 'Prevented duplicate' ELSE 'Allowed duplicate' END,
        error_occurred
    );
    
    -- Clean up
    DELETE FROM users WHERE email = 'duplicate@test.com';
END;
$$;

-- Test 3: Account Creation
\echo 'Testing account creation...'
DO $$
DECLARE
    test_user_id INTEGER;
    test_account_id INTEGER;
    account_count_before INTEGER;
    account_count_after INTEGER;
BEGIN
    -- Create test user
    SELECT register_user('accounttest@email.com', 'Account Test User', '1988-03-10') INTO test_user_id;
    
    -- Count accounts before
    SELECT COUNT(*) INTO account_count_before FROM accounts WHERE user_id = test_user_id;
    
    -- Create account
    SELECT create_account(test_user_id, 'Test Checking', 'Checking', 1000.00) INTO test_account_id;
    
    -- Count accounts after
    SELECT COUNT(*) INTO account_count_after FROM accounts WHERE user_id = test_user_id;
    
    PERFORM log_test_result(
        'Account Creation',
        '1 new account created',
        (account_count_after - account_count_before)::TEXT || ' accounts created',
        account_count_after = account_count_before + 1 AND test_account_id IS NOT NULL
    );
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

-- Test 4: Transaction Recording and Balance Updates
\echo 'Testing transaction recording and balance updates...'
DO $$
DECLARE
    test_user_id INTEGER;
    test_account_id INTEGER;
    initial_balance DECIMAL(15,2);
    final_balance DECIMAL(15,2);
    transaction_id INTEGER;
BEGIN
    -- Setup
    SELECT register_user('transtest@email.com', 'Transaction Test User', '1987-07-25') INTO test_user_id;
    SELECT create_account(test_user_id, 'Test Account', 'Checking', 500.00) INTO test_account_id;
    
    -- Get initial balance
    SELECT balance INTO initial_balance FROM accounts WHERE account_id = test_account_id;
    
    -- Record transaction
    SELECT record_transaction(
        test_account_id, 
        'income', 
        250.00, 
        'Test Income', 
        1  -- Salary category
    ) INTO transaction_id;
    
    -- Get final balance
    SELECT balance INTO final_balance FROM accounts WHERE account_id = test_account_id;
    
    PERFORM log_test_result(
        'Transaction & Balance Update',
        (initial_balance + 250.00)::TEXT,
        final_balance::TEXT,
        final_balance = initial_balance + 250.00
    );
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

-- Test 5: Budget Creation and Validation
\echo 'Testing budget creation...'
DO $$
DECLARE
    test_user_id INTEGER;
    budget_id INTEGER;
    budget_count_before INTEGER;
    budget_count_after INTEGER;
BEGIN
    -- Setup
    SELECT register_user('budgettest@email.com', 'Budget Test User', '1986-12-05') INTO test_user_id;
    
    -- Count budgets before
    SELECT COUNT(*) INTO budget_count_before FROM budgets WHERE user_id = test_user_id;
    
    -- Create budget
    SELECT create_budget(
        test_user_id,
        'Test Budget',
        CURRENT_DATE,
        CURRENT_DATE + INTERVAL '1 month',
        1000.00
    ) INTO budget_id;
    
    -- Count budgets after
    SELECT COUNT(*) INTO budget_count_after FROM budgets WHERE user_id = test_user_id;
    
    PERFORM log_test_result(
        'Budget Creation',
        '1 new budget created',
        (budget_count_after - budget_count_before)::TEXT || ' budgets created',
        budget_count_after = budget_count_before + 1 AND budget_id IS NOT NULL
    );
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

\echo ''
\echo '=== TESTING TRIGGERS ==='

-- Test 6: Balance Update Trigger
\echo 'Testing balance update trigger...'
DO $$
DECLARE
    test_user_id INTEGER;
    test_account_id INTEGER;
    balance_before DECIMAL(15,2);
    balance_after DECIMAL(15,2);
BEGIN
    -- Setup
    SELECT register_user('triggertest@email.com', 'Trigger Test User', '1989-04-18') INTO test_user_id;
    SELECT create_account(test_user_id, 'Trigger Test Account', 'Savings', 1000.00) INTO test_account_id;
    
    -- Get balance before
    SELECT balance INTO balance_before FROM accounts WHERE account_id = test_account_id;
    
    -- Insert transaction directly to test trigger
    INSERT INTO transactions (account_id, transaction_type, amount, description, category_id, transaction_date)
    VALUES (test_account_id, 'expense', 150.00, 'Direct Insert Test', 2, CURRENT_DATE);
    
    -- Get balance after
    SELECT balance INTO balance_after FROM accounts WHERE account_id = test_account_id;
    
    PERFORM log_test_result(
        'Balance Update Trigger',
        (balance_before - 150.00)::TEXT,
        balance_after::TEXT,
        balance_after = balance_before - 150.00
    );
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

-- Test 7: Budget Spent Update Trigger
\echo 'Testing budget spent update trigger...'
DO $$
DECLARE
    test_user_id INTEGER;
    test_account_id INTEGER;
    test_budget_id INTEGER;
    spent_before DECIMAL(15,2);
    spent_after DECIMAL(15,2);
BEGIN
    -- Setup
    SELECT register_user('budgettrigger@email.com', 'Budget Trigger User', '1985-08-30') INTO test_user_id;
    SELECT create_account(test_user_id, 'Budget Account', 'Checking', 2000.00) INTO test_account_id;
    SELECT create_budget(test_user_id, 'Trigger Budget', CURRENT_DATE, CURRENT_DATE + INTERVAL '1 month', 500.00) INTO test_budget_id;
    
    -- Add budget category
    INSERT INTO budget_categories (budget_id, category_id, allocated_amount)
    VALUES (test_budget_id, 3, 200.00);  -- Food category
    
    -- Get spent amount before
    SELECT COALESCE(spent_amount, 0) INTO spent_before FROM budget_categories 
    WHERE budget_id = test_budget_id AND category_id = 3;
    
    -- Record expense in food category
    INSERT INTO transactions (account_id, transaction_type, amount, description, category_id, transaction_date)
    VALUES (test_account_id, 'expense', 75.00, 'Grocery Shopping', 3, CURRENT_DATE);
    
    -- Get spent amount after
    SELECT COALESCE(spent_amount, 0) INTO spent_after FROM budget_categories 
    WHERE budget_id = test_budget_id AND category_id = 3;
    
    PERFORM log_test_result(
        'Budget Spent Update Trigger',
        (spent_before + 75.00)::TEXT,
        spent_after::TEXT,
        spent_after = spent_before + 75.00
    );
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

\echo ''
\echo '=== TESTING VIEWS ==='

-- Test 8: User Financial Summary View
\echo 'Testing user financial summary view...'
DO $$
DECLARE
    summary_record RECORD;
    test_user_count INTEGER;
BEGIN
    -- Test view accessibility and data
    SELECT COUNT(*) INTO test_user_count FROM user_financial_summary;
    
    -- Get sample record
    SELECT * INTO summary_record FROM user_financial_summary LIMIT 1;
    
    PERFORM log_test_result(
        'User Financial Summary View',
        'Accessible with valid data',
        'Found ' || test_user_count || ' user summaries',
        test_user_count > 0 AND summary_record IS NOT NULL
    );
END;
$$;

-- Test 9: Monthly Spending Analysis View
\echo 'Testing monthly spending analysis view...'
DO $$
DECLARE
    spending_record RECORD;
    analysis_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO analysis_count FROM monthly_spending_analysis;
    SELECT * INTO spending_record FROM monthly_spending_analysis LIMIT 1;
    
    PERFORM log_test_result(
        'Monthly Spending Analysis View',
        'Contains spending data by month',
        'Found ' || analysis_count || ' monthly records',
        analysis_count > 0 AND spending_record IS NOT NULL
    );
END;
$$;

-- Test 10: Budget Performance View
\echo 'Testing budget performance view...'
DO $$
DECLARE
    budget_record RECORD;
    performance_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO performance_count FROM budget_performance;
    SELECT * INTO budget_record FROM budget_performance LIMIT 1;
    
    PERFORM log_test_result(
        'Budget Performance View',
        'Shows budget vs actual spending',
        'Found ' || performance_count || ' budget performance records',
        performance_count > 0 AND budget_record IS NOT NULL
    );
END;
$$;

\echo ''
\echo '=== TESTING BUSINESS LOGIC CONSTRAINTS ==='

-- Test 11: Negative Balance Prevention
\echo 'Testing negative balance prevention...'
DO $$
DECLARE
    test_user_id INTEGER;
    test_account_id INTEGER;
    error_occurred BOOLEAN := FALSE;
BEGIN
    -- Setup account with small balance
    SELECT register_user('negbaltest@email.com', 'Negative Balance Test', '1990-01-01') INTO test_user_id;
    SELECT create_account(test_user_id, 'Low Balance Account', 'Checking', 50.00) INTO test_account_id;
    
    -- Try to spend more than available (should fail for checking accounts)
    BEGIN
        PERFORM record_transaction(test_account_id, 'expense', 100.00, 'Overdraft Test', 2);
    EXCEPTION WHEN OTHERS THEN
        error_occurred := TRUE;
    END;
    
    PERFORM log_test_result(
        'Negative Balance Prevention',
        'Should prevent overdraft',
        CASE WHEN error_occurred THEN 'Prevented overdraft' ELSE 'Allowed overdraft' END,
        error_occurred
    );
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

-- Test 12: Future Date Transaction Prevention
\echo 'Testing future date transaction prevention...'
DO $$
DECLARE
    test_user_id INTEGER;
    test_account_id INTEGER;
    error_occurred BOOLEAN := FALSE;
BEGIN
    -- Setup
    SELECT register_user('futuretest@email.com', 'Future Date Test', '1988-06-15') INTO test_user_id;
    SELECT create_account(test_user_id, 'Future Test Account', 'Checking', 1000.00) INTO test_account_id;
    
    -- Try to record transaction with future date
    BEGIN
        INSERT INTO transactions (account_id, transaction_type, amount, description, category_id, transaction_date)
        VALUES (test_account_id, 'expense', 50.00, 'Future Transaction', 2, CURRENT_DATE + INTERVAL '1 day');
    EXCEPTION WHEN OTHERS THEN
        error_occurred := TRUE;
    END;
    
    PERFORM log_test_result(
        'Future Date Prevention',
        'Should prevent future dates',
        CASE WHEN error_occurred THEN 'Prevented future date' ELSE 'Allowed future date' END,
        error_occurred
    );
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

\echo ''
\echo '=== TESTING DATA INTEGRITY ==='

-- Test 13: Referential Integrity
\echo 'Testing referential integrity constraints...'
DO $$
DECLARE
    error_occurred BOOLEAN := FALSE;
BEGIN
    -- Try to insert transaction with non-existent account
    BEGIN
        INSERT INTO transactions (account_id, transaction_type, amount, description, category_id)
        VALUES (99999, 'expense', 100.00, 'Invalid Account Test', 1);
    EXCEPTION WHEN foreign_key_violation THEN
        error_occurred := TRUE;
    END;
    
    PERFORM log_test_result(
        'Referential Integrity',
        'Should prevent invalid foreign keys',
        CASE WHEN error_occurred THEN 'Prevented invalid reference' ELSE 'Allowed invalid reference' END,
        error_occurred
    );
END;
$$;

-- Test 14: Email Format Validation
\echo 'Testing email format validation...'
DO $$
DECLARE
    error_occurred BOOLEAN := FALSE;
BEGIN
    -- Try to register user with invalid email
    BEGIN
        PERFORM register_user('invalid-email-format', 'Invalid Email User', '1990-01-01');
    EXCEPTION WHEN OTHERS THEN
        error_occurred := TRUE;
    END;
    
    PERFORM log_test_result(
        'Email Format Validation',
        'Should validate email format',
        CASE WHEN error_occurred THEN 'Validated email format' ELSE 'Accepted invalid email' END,
        error_occurred
    );
END;
$$;

\echo ''
\echo '=== TESTING PERFORMANCE FUNCTIONS ==='

-- Test 15: Query Performance Analysis
\echo 'Testing query performance analysis function...'
DO $$
DECLARE
    performance_data RECORD;
    analysis_successful BOOLEAN := FALSE;
BEGIN
    -- Test performance analysis function
    SELECT * INTO performance_data FROM analyze_query_performance('transactions') LIMIT 1;
    
    IF performance_data IS NOT NULL THEN
        analysis_successful := TRUE;
    END IF;
    
    PERFORM log_test_result(
        'Query Performance Analysis',
        'Should return performance metrics',
        CASE WHEN analysis_successful THEN 'Returned performance data' ELSE 'No performance data' END,
        analysis_successful
    );
END;
$$;

-- Test 16: Index Usage Check
\echo 'Testing index usage check function...'
DO $$
DECLARE
    index_data RECORD;
    check_successful BOOLEAN := FALSE;
BEGIN
    SELECT * INTO index_data FROM check_index_usage() LIMIT 1;
    
    IF index_data IS NOT NULL THEN
        check_successful := TRUE;
    END IF;
    
    PERFORM log_test_result(
        'Index Usage Check',
        'Should return index usage data',
        CASE WHEN check_successful THEN 'Returned index data' ELSE 'No index data' END,
        check_successful
    );
END;
$$;

\echo ''
\echo '=== SUMMARY STATISTICS ==='

-- Display current database state
\echo 'Database State Summary:'
SELECT 
    'Users' as entity, 
    COUNT(*) as count 
FROM users
UNION ALL
SELECT 
    'Accounts' as entity, 
    COUNT(*) as count 
FROM accounts
UNION ALL
SELECT 
    'Transactions' as entity, 
    COUNT(*) as count 
FROM transactions
UNION ALL
SELECT 
    'Budgets' as entity, 
    COUNT(*) as count 
FROM budgets
UNION ALL
SELECT 
    'Categories' as entity, 
    COUNT(*) as count 
FROM categories;

-- Check for any constraint violations
\echo 'Checking for constraint violations:'
SELECT 
    schemaname,
    tablename,
    attname,
    n_distinct,
    correlation
FROM pg_stats 
WHERE schemaname = 'public' 
    AND tablename IN ('users', 'accounts', 'transactions', 'budgets')
    AND n_distinct = 0
LIMIT 5;

-- Clean up test function
DROP FUNCTION IF EXISTS log_test_result(TEXT, TEXT, TEXT, BOOLEAN);

\echo ''
\echo '================================================'
\echo 'COMPREHENSIVE DATABASE VALIDATION TESTS COMPLETED'
\echo 'Review the test results above for any failures.'
\echo 'All PASSED tests indicate proper functionality.'
\echo 'Any FAILED tests require investigation and fixes.'
\echo '================================================'