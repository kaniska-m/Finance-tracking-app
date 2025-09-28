/*
==========================================
PERFORMANCE TESTING SCRIPT
Personal Finance Tracker Database
==========================================

This script tests database performance under various load conditions:
- Query response times
- Index effectiveness
- Concurrent user scenarios
- Large dataset handling
- Memory usage patterns
*/

\echo '========================================'
\echo 'DATABASE PERFORMANCE TESTING'
\echo '========================================'

-- Enable timing for performance measurement
\timing on

-- Create performance test results table
CREATE TEMP TABLE performance_results (
    test_id SERIAL PRIMARY KEY,
    test_name VARCHAR(100),
    execution_time INTERVAL,
    records_processed INTEGER,
    records_per_second DECIMAL(10,2),
    memory_usage TEXT,
    test_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Function to log performance results
CREATE OR REPLACE FUNCTION log_performance_test(
    test_name TEXT,
    start_time TIMESTAMP,
    records_count INTEGER DEFAULT 0
) RETURNS VOID AS $$
DECLARE
    execution_time INTERVAL;
    rps DECIMAL(10,2) := 0;
BEGIN
    execution_time := CURRENT_TIMESTAMP - start_time;
    
    IF records_count > 0 AND EXTRACT(EPOCH FROM execution_time) > 0 THEN
        rps := records_count / EXTRACT(EPOCH FROM execution_time);
    END IF;
    
    INSERT INTO performance_results (test_name, execution_time, records_processed, records_per_second)
    VALUES (test_name, execution_time, records_count, rps);
    
    RAISE NOTICE 'PERFORMANCE: % completed in % (% records/sec)', 
                 test_name, execution_time, COALESCE(rps, 0);
END;
$$ LANGUAGE plpgsql;

\echo ''
\echo '=== QUERY PERFORMANCE TESTS ==='

-- PT1: User lookup by email performance
\echo 'Testing: User lookup by email...'
DO $$
DECLARE
    start_time TIMESTAMP;
    user_record RECORD;
    lookup_count INTEGER := 0;
BEGIN
    start_time := CURRENT_TIMESTAMP;
    
    -- Perform multiple lookups
    FOR lookup_count IN 1..100 LOOP
        SELECT * INTO user_record FROM users WHERE email = 'john.doe@email.com';
    END LOOP;
    
    PERFORM log_performance_test('PT1: User Email Lookup (100x)', start_time, 100);
END;
$$;

-- PT2: Transaction history query performance
\echo 'Testing: Transaction history retrieval...'
DO $$
DECLARE
    start_time TIMESTAMP;
    trans_count INTEGER;
BEGIN
    start_time := CURRENT_TIMESTAMP;
    
    -- Get 6 months of transaction history for all users
    SELECT COUNT(*) INTO trans_count
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    WHERE t.transaction_date >= CURRENT_DATE - INTERVAL '6 months';
    
    PERFORM log_performance_test('PT2: 6-Month Transaction History', start_time, trans_count);
END;
$$;

-- PT3: Complex analytical query performance
\echo 'Testing: Monthly spending analysis...'
DO $$
DECLARE
    start_time TIMESTAMP;
    analysis_count INTEGER;
BEGIN
    start_time := CURRENT_TIMESTAMP;
    
    -- Run complex analytical query
    SELECT COUNT(*) INTO analysis_count
    FROM (
        SELECT 
            u.user_id,
            DATE_TRUNC('month', t.transaction_date) as month,
            c.category_name,
            SUM(t.amount) as total_spent,
            AVG(t.amount) as avg_transaction,
            COUNT(*) as transaction_count
        FROM users u
        JOIN accounts a ON u.user_id = a.user_id
        JOIN transactions t ON a.account_id = t.account_id
        JOIN categories c ON t.category_id = c.category_id
        WHERE t.transaction_type = 'expense'
            AND t.transaction_date >= CURRENT_DATE - INTERVAL '3 months'
        GROUP BY u.user_id, DATE_TRUNC('month', t.transaction_date), c.category_name
        HAVING SUM(t.amount) > 50
        ORDER BY u.user_id, month, total_spent DESC
    ) analysis;
    
    PERFORM log_performance_test('PT3: Complex Monthly Analysis', start_time, analysis_count);
END;
$$;

-- PT4: Budget performance calculation
\echo 'Testing: Budget performance calculation...'
DO $$
DECLARE
    start_time TIMESTAMP;
    budget_count INTEGER;
BEGIN
    start_time := CURRENT_TIMESTAMP;
    
    -- Calculate budget performance for all active budgets
    SELECT COUNT(*) INTO budget_count
    FROM budget_performance;
    
    PERFORM log_performance_test('PT4: Budget Performance View', start_time, budget_count);
END;
$$;

\echo ''
\echo '=== INDEX EFFECTIVENESS TESTS ==='

-- PT5: Query with and without index hints
\echo 'Testing: Index usage analysis...'
DO $$
DECLARE
    start_time TIMESTAMP;
    indexed_count INTEGER;
BEGIN
    start_time := CURRENT_TIMESTAMP;
    
    -- Query that should use account_user_idx
    SELECT COUNT(*) INTO indexed_count
    FROM accounts 
    WHERE user_id IN (1, 2, 3, 4, 5);
    
    PERFORM log_performance_test('PT5: Indexed User Account Lookup', start_time, indexed_count);
END;
$$;

-- PT6: Transaction date range query
\echo 'Testing: Transaction date range performance...'
DO $$
DECLARE
    start_time TIMESTAMP;
    date_range_count INTEGER;
BEGIN
    start_time := CURRENT_TIMESTAMP;
    
    -- Query using transaction_date_idx
    SELECT COUNT(*) INTO date_range_count
    FROM transactions
    WHERE transaction_date BETWEEN CURRENT_DATE - INTERVAL '30 days' AND CURRENT_DATE;
    
    PERFORM log_performance_test('PT6: Date Range Query (30 days)', start_time, date_range_count);
END;
$$;

\echo ''
\echo '=== BULK OPERATION TESTS ==='

-- PT7: Bulk transaction insertion
\echo 'Testing: Bulk transaction insertion...'
DO $$
DECLARE
    start_time TIMESTAMP;
    test_user_id INTEGER;
    test_account_id INTEGER;
    bulk_count INTEGER := 1000;
    i INTEGER;
BEGIN
    -- Setup test user and account
    SELECT register_user('bulktest@email.com', 'Bulk Test User', '1990-01-01') INTO test_user_id;
    SELECT create_account(test_user_id, 'Bulk Test Account', 'Checking', 50000.00) INTO test_account_id;
    
    start_time := CURRENT_TIMESTAMP;
    
    -- Bulk insert transactions
    FOR i IN 1..bulk_count LOOP
        INSERT INTO transactions (account_id, transaction_type, amount, description, category_id, transaction_date)
        VALUES (
            test_account_id,
            CASE WHEN i % 3 = 0 THEN 'income' ELSE 'expense' END,
            (RANDOM() * 200 + 10)::DECIMAL(15,2),
            'Bulk Test Transaction ' || i,
            (RANDOM() * 8 + 1)::INTEGER,
            CURRENT_DATE - (RANDOM() * 90)::INTEGER
        );
    END LOOP;
    
    PERFORM log_performance_test('PT7: Bulk Transaction Insert', start_time, bulk_count);
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

-- PT8: Mass data aggregation
\echo 'Testing: Large dataset aggregation...'
DO $$
DECLARE
    start_time TIMESTAMP;
    total_users INTEGER;
    total_transactions INTEGER;
    total_amount DECIMAL(15,2);
BEGIN
    start_time := CURRENT_TIMESTAMP;
    
    -- Aggregate all transaction data
    SELECT 
        COUNT(DISTINCT u.user_id),
        COUNT(t.transaction_id),
        SUM(t.amount)
    INTO total_users, total_transactions, total_amount
    FROM users u
    JOIN accounts a ON u.user_id = a.user_id
    JOIN transactions t ON a.account_id = t.account_id;
    
    PERFORM log_performance_test('PT8: Complete Data Aggregation', start_time, total_transactions);
    
    RAISE NOTICE 'Aggregation Results: % users, % transactions, $% total', 
                 total_users, total_transactions, total_amount;
END;
$$;

\echo ''
\echo '=== CONCURRENT ACCESS SIMULATION ==='

-- PT9: Simulate concurrent balance updates
\echo 'Testing: Concurrent balance update handling...'
DO $$
DECLARE
    start_time TIMESTAMP;
    test_user_id INTEGER;
    test_account_id INTEGER;
    concurrent_ops INTEGER := 50;
    i INTEGER;
BEGIN
    -- Setup
    SELECT register_user('concurrent@email.com', 'Concurrent Test User', '1990-01-01') INTO test_user_id;
    SELECT create_account(test_user_id, 'Concurrent Account', 'Checking', 10000.00) INTO test_account_id;
    
    start_time := CURRENT_TIMESTAMP;
    
    -- Simulate concurrent transactions
    FOR i IN 1..concurrent_ops LOOP
        BEGIN
            INSERT INTO transactions (account_id, transaction_type, amount, description, category_id)
            VALUES (
                test_account_id,
                CASE WHEN i % 2 = 0 THEN 'income' ELSE 'expense' END,
                (RANDOM() * 100 + 10)::DECIMAL(15,2),
                'Concurrent Transaction ' || i,
                (RANDOM() * 8 + 1)::INTEGER
            );
        EXCEPTION WHEN OTHERS THEN
            -- Log any concurrency issues
            RAISE NOTICE 'Concurrent operation % failed', i;
        END;
    END LOOP;
    
    PERFORM log_performance_test('PT9: Concurrent Balance Updates', start_time, concurrent_ops);
    
    -- Clean up
    DELETE FROM users WHERE user_id = test_user_id;
END;
$$;

\echo ''
\echo '=== MEMORY AND RESOURCE TESTS ==='

-- PT10: Large result set handling
\echo 'Testing: Large result set performance...'
DO $$
DECLARE
    start_time TIMESTAMP;
    large_result_count INTEGER;
BEGIN
    start_time := CURRENT_TIMESTAMP;
    
    -- Generate large result set with window functions
    SELECT COUNT(*) INTO large_result_count
    FROM (
        SELECT 
            t.*,
            ROW_NUMBER() OVER (PARTITION BY t.account_id ORDER BY t.transaction_date DESC) as rn,
            LAG(t.amount) OVER (PARTITION BY t.account_id ORDER BY t.transaction_date) as prev_amount,
            AVG(t.amount) OVER (PARTITION BY t.account_id ORDER BY t.transaction_date ROWS 5 PRECEDING) as moving_avg
        FROM transactions t
    ) ranked_transactions
    WHERE rn <= 10;  -- Top 10 transactions per account
    
    PERFORM log_performance_test('PT10: Large Result Set with Window Functions', start_time, large_result_count);
END;
$$;

-- PT11: Complex JOIN performance
\echo 'Testing: Complex multi-table JOIN...'
DO $$
DECLARE
    start_time TIMESTAMP;
    join_result_count INTEGER;
BEGIN
    start_time := CURRENT_TIMESTAMP;
    
    -- Complex join across all main tables
    SELECT COUNT(*) INTO join_result_count
    FROM users u
    JOIN accounts a ON u.user_id = a.user_id
    JOIN transactions t ON a.account_id = t.account_id
    JOIN categories c ON t.category_id = c.category_id
    LEFT JOIN budgets b ON u.user_id = b.user_id
    LEFT JOIN budget_categories bc ON b.budget_id = bc.budget_id AND c.category_id = bc.category_id
    WHERE t.transaction_date >= CURRENT_DATE - INTERVAL '90 days';
    
    PERFORM log_performance_test('PT11: Complex Multi-Table JOIN', start_time, join_result_count);
END;
$$;

\echo ''
\echo '=== SYSTEM ANALYSIS ==='

-- Check current database statistics
\echo 'Current database statistics:'
SELECT 
    schemaname,
    tablename,
    n_tup_ins as inserts,
    n_tup_upd as updates,
    n_tup_del as deletes,
    n_live_tup as live_rows,
    n_dead_tup as dead_rows
FROM pg_stat_user_tables
WHERE schemaname = 'public'
ORDER BY n_live_tup DESC;

-- Check index usage
\echo 'Index usage statistics:'
SELECT 
    indexrelname as index_name,
    idx_tup_read as tuples_read,
    idx_tup_fetch as tuples_fetched,
    ROUND(idx_tup_fetch::NUMERIC / NULLIF(idx_tup_read, 0) * 100, 2) as hit_ratio
FROM pg_stat_user_indexes
WHERE schemaname = 'public'
    AND idx_tup_read > 0
ORDER BY idx_tup_read DESC;

-- Memory and cache statistics
\echo 'Buffer cache statistics:'
SELECT 
    ROUND(100.0 * buffers_hit / (buffers_hit + buffers_read), 2) as cache_hit_ratio,
    buffers_hit,
    buffers_read
FROM pg_stat_database 
WHERE datname = current_database();

\echo ''
\echo '=== PERFORMANCE RESULTS SUMMARY ==='

-- Display all performance test results
SELECT 
    test_id,
    test_name,
    execution_time,
    records_processed,
    ROUND(records_per_second, 2) as rps,
    CASE 
        WHEN EXTRACT(EPOCH FROM execution_time) < 0.1 THEN '🟢 Excellent'
        WHEN EXTRACT(EPOCH FROM execution_time) < 1.0 THEN '🟡 Good' 
        WHEN EXTRACT(EPOCH FROM execution_time) < 5.0 THEN '🟠 Acceptable'
        ELSE '🔴 Needs Optimization'
    END as performance_rating
FROM performance_results
ORDER BY test_id;

-- Performance summary statistics
SELECT 
    COUNT(*) as total_tests,
    ROUND(AVG(EXTRACT(EPOCH FROM execution_time)), 3) as avg_execution_seconds,
    MIN(execution_time) as fastest_test,
    MAX(execution_time) as slowest_test,
    SUM(records_processed) as total_records_processed
FROM performance_results;

-- Identify slow queries
SELECT 
    test_name,
    execution_time,
    'Consider optimization' as recommendation
FROM performance_results
WHERE EXTRACT(EPOCH FROM execution_time) > 1.0
ORDER BY execution_time DESC;

-- Clean up
DROP FUNCTION IF EXISTS log_performance_test(TEXT, TIMESTAMP, INTEGER);

\echo ''
\echo '========================================'
\echo 'PERFORMANCE TESTING COMPLETED'
\echo 'Review results above for optimization opportunities.'
\echo 'Green ratings indicate excellent performance.'
\echo 'Red ratings may need index or query optimization.'
\echo '========================================'

-- Turn off timing
\timing off