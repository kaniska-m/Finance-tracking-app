-- =====================================================
-- Personal Finance Tracker - Performance Optimization
-- =====================================================
-- Production-grade indexing strategy for high-performance queries
-- Optimized for concurrent users and large transaction volumes
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- PERFORMANCE MONITORING SETUP
-- =====================================================

-- Enable query statistics collection
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- Function to analyze query performance
CREATE OR REPLACE FUNCTION analyze_query_performance()
RETURNS TABLE(
    query_text text,
    calls bigint,
    total_time numeric,
    avg_time numeric,
    rows bigint
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        substr(pss.query, 1, 100) as query_text,
        pss.calls,
        round(pss.total_exec_time::numeric, 2) as total_time,
        round(pss.mean_exec_time::numeric, 2) as avg_time,
        pss.rows
    FROM pg_stat_statements pss
    WHERE pss.query LIKE '%finance.%'
    ORDER BY pss.mean_exec_time DESC
    LIMIT 20;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- PRIMARY KEY INDEXES (Automatically created)
-- =====================================================
-- The following indexes are automatically created with PRIMARY KEY constraints:
-- users_pkey on users(user_id)
-- account_types_pkey on account_types(type_id)
-- accounts_pkey on accounts(account_id)
-- categories_pkey on categories(category_id)
-- transactions_pkey on transactions(transaction_id)
-- recurring_transactions_pkey on recurring_transactions(recurring_id)
-- budgets_pkey on budgets(budget_id)
-- budget_categories_pkey on budget_categories(budget_category_id)
-- transfers_pkey on transfers(transfer_id)
-- audit_log_pkey on audit_log(log_id)

-- =====================================================
-- UNIQUE CONSTRAINT INDEXES (Automatically created)
-- =====================================================
-- users_username_key on users(username)
-- users_email_key on users(email)
-- account_types_type_name_key on account_types(type_name)
-- uq_accounts_user_name on accounts(user_id, account_name)
-- uq_categories_user_name on categories(user_id, category_name, category_type)
-- uq_budget_categories on budget_categories(budget_id, category_id)
-- uq_budgets_user_period on budgets(user_id, start_date, end_date)

-- =====================================================
-- FOREIGN KEY INDEXES
-- =====================================================
-- These indexes improve JOIN performance and foreign key constraint checking

-- Accounts table foreign keys
CREATE INDEX idx_accounts_user_id ON accounts(user_id);
CREATE INDEX idx_accounts_type_id ON accounts(type_id);

-- Categories table foreign keys
CREATE INDEX idx_categories_user_id ON categories(user_id);
CREATE INDEX idx_categories_parent_id ON categories(parent_category_id);

-- Transactions table foreign keys
CREATE INDEX idx_transactions_account_id ON transactions(account_id);
CREATE INDEX idx_transactions_category_id ON transactions(category_id);

-- Recurring transactions table foreign keys
CREATE INDEX idx_recurring_account_id ON recurring_transactions(account_id);
CREATE INDEX idx_recurring_category_id ON recurring_transactions(category_id);

-- Budget categories table foreign keys
CREATE INDEX idx_budget_categories_budget_id ON budget_categories(budget_id);
CREATE INDEX idx_budget_categories_category_id ON budget_categories(category_id);

-- Budgets table foreign keys
CREATE INDEX idx_budgets_user_id ON budgets(user_id);

-- Transfers table foreign keys
CREATE INDEX idx_transfers_from_account ON transfers(from_account_id);
CREATE INDEX idx_transfers_to_account ON transfers(to_account_id);

-- =====================================================
-- COMPOSITE INDEXES FOR ANALYTICS VIEWS
-- =====================================================
-- Optimized for complex reporting and analytics queries

-- Transaction analysis (user + date + category)
CREATE INDEX idx_transactions_user_date_category ON transactions 
    USING btree (account_id, transaction_date, category_id)
    INCLUDE (amount, transaction_type, description);

-- Monthly spending analysis
CREATE INDEX idx_transactions_monthly_analysis ON transactions 
    USING btree (account_id, EXTRACT(YEAR FROM transaction_date), EXTRACT(MONTH FROM transaction_date))
    INCLUDE (amount, transaction_type, category_id);

-- Budget performance tracking
CREATE INDEX idx_budget_performance ON budget_categories 
    USING btree (budget_id, category_id)
    INCLUDE (allocated_amount, spent_amount);

-- Cash flow analysis (account + date)
CREATE INDEX idx_accounts_balance_tracking ON transactions 
    USING btree (account_id, transaction_date DESC)
    INCLUDE (amount, transaction_type);

-- Category spending patterns
CREATE INDEX idx_category_spending_patterns ON transactions 
    USING btree (category_id, transaction_date)
    WHERE transaction_type = 'EXPENSE'
    INCLUDE (amount, account_id);

-- User financial summary
CREATE INDEX idx_user_financial_summary ON accounts 
    USING btree (user_id, is_active)
    INCLUDE (current_balance, opening_balance, date_opened);

-- =====================================================
-- PARTIAL INDEXES FOR PERFORMANCE
-- =====================================================
-- Smaller indexes for frequently filtered data

-- Active accounts only
CREATE INDEX idx_accounts_active ON accounts (user_id, account_name) 
    WHERE is_active = TRUE;

-- Active budgets only  
CREATE INDEX idx_budgets_active ON budgets (user_id, start_date, end_date)
    WHERE is_active = TRUE;

-- Recent transactions (last 2 years)
CREATE INDEX idx_transactions_recent ON transactions (account_id, transaction_date DESC)
    WHERE transaction_date >= CURRENT_DATE - INTERVAL '2 years';

-- Large transactions (over $1000)
CREATE INDEX idx_transactions_large ON transactions (account_id, amount DESC)
    WHERE amount > 1000;

-- Active categories only
CREATE INDEX idx_categories_active ON categories (user_id, category_type)
    WHERE is_active = TRUE;

-- =====================================================
-- SPECIALIZED INDEXES FOR ANOMALY DETECTION
-- =====================================================

-- Transaction timing analysis
CREATE INDEX idx_transactions_timing ON transactions 
    USING btree (account_id, EXTRACT(DOW FROM transaction_date), EXTRACT(HOUR FROM created_date))
    INCLUDE (amount, category_id);

-- Amount-based anomaly detection
CREATE INDEX idx_transactions_amount_analysis ON transactions 
    USING btree (category_id, transaction_type, amount)
    INCLUDE (transaction_date, account_id);

-- =====================================================
-- EXPRESSION INDEXES FOR CALCULATED FIELDS
-- =====================================================

-- Monthly date grouping
CREATE INDEX idx_transactions_month_year ON transactions 
    USING btree (account_id, DATE_TRUNC('month', transaction_date));

-- Day of week patterns
CREATE INDEX idx_transactions_dow ON transactions 
    USING btree (EXTRACT(DOW FROM transaction_date), category_id)
    INCLUDE (amount, transaction_type);

-- Quarterly analysis
CREATE INDEX idx_transactions_quarter ON transactions 
    USING btree (EXTRACT(QUARTER FROM transaction_date), EXTRACT(YEAR FROM transaction_date))
    INCLUDE (amount, account_id, category_id);

-- Audit log foreign keys
CREATE INDEX idx_audit_log_user_id ON audit_log(user_id);

-- =====================================================
-- QUERY-SPECIFIC PERFORMANCE INDEXES
-- =====================================================

-- User Authentication and Login
CREATE INDEX idx_users_email_active ON users(email, is_active);
CREATE INDEX idx_users_username_active ON users(username, is_active);

-- Account Management Queries
CREATE INDEX idx_accounts_user_active ON accounts(user_id, is_active);
CREATE INDEX idx_accounts_user_type ON accounts(user_id, type_id);
CREATE INDEX idx_accounts_user_balance ON accounts(user_id, current_balance DESC);

-- Transaction History and Analysis
CREATE INDEX idx_transactions_account_date ON transactions(account_id, transaction_date DESC);
CREATE INDEX idx_transactions_user_date ON transactions(account_id, transaction_date DESC) 
    INCLUDE (transaction_type, amount, category_id);
CREATE INDEX idx_transactions_category_date ON transactions(category_id, transaction_date DESC);
CREATE INDEX idx_transactions_type_date ON transactions(transaction_type, transaction_date DESC);
CREATE INDEX idx_transactions_date_amount ON transactions(transaction_date DESC, amount DESC);

-- Monthly/Yearly Transaction Summaries
CREATE INDEX idx_transactions_monthly ON transactions(
    date_trunc('month', transaction_date), 
    transaction_type, 
    category_id
);
CREATE INDEX idx_transactions_yearly ON transactions(
    date_trunc('year', transaction_date), 
    transaction_type
);

-- Category Analysis
CREATE INDEX idx_categories_type_active ON categories(category_type, is_active);
CREATE INDEX idx_categories_user_type_active ON categories(user_id, category_type, is_active);
CREATE INDEX idx_categories_system_active ON categories(is_system, is_active);

-- Budget Tracking and Analysis
CREATE INDEX idx_budgets_user_period_active ON budgets(user_id, budget_period, is_active);
CREATE INDEX idx_budgets_date_range ON budgets(start_date, end_date);
CREATE INDEX idx_budget_categories_allocated ON budget_categories(allocated_amount DESC);

-- Recurring Transaction Processing
CREATE INDEX idx_recurring_active_due ON recurring_transactions(is_active, next_due_date);
CREATE INDEX idx_recurring_user_active ON recurring_transactions(account_id, is_active);
CREATE INDEX idx_recurring_frequency_active ON recurring_transactions(frequency, is_active);

-- Transfer History
CREATE INDEX idx_transfers_account_date ON transfers(from_account_id, transfer_date DESC);
CREATE INDEX idx_transfers_date_amount ON transfers(transfer_date DESC, amount DESC);

-- Audit Trail Queries
CREATE INDEX idx_audit_table_time ON audit_log(table_name, timestamp DESC);
CREATE INDEX idx_audit_user_time ON audit_log(user_id, timestamp DESC);
CREATE INDEX idx_audit_operation_time ON audit_log(operation, timestamp DESC);

-- =====================================================
-- PARTIAL INDEXES (Conditional indexes for performance)
-- =====================================================

-- Active records only (most queries filter by is_active = TRUE)
CREATE INDEX idx_accounts_active_only ON accounts(user_id, account_name) 
    WHERE is_active = TRUE;
    
CREATE INDEX idx_categories_active_only ON categories(user_id, category_name, category_type) 
    WHERE is_active = TRUE;
    
CREATE INDEX idx_budgets_active_only ON budgets(user_id, start_date, end_date) 
    WHERE is_active = TRUE;

-- Recent transactions (last 2 years) - most frequently queried
CREATE INDEX idx_transactions_recent ON transactions(account_id, transaction_date DESC, amount)
    WHERE transaction_date >= CURRENT_DATE - INTERVAL '2 years';

-- Pending recurring transactions
CREATE INDEX idx_recurring_pending ON recurring_transactions(next_due_date, amount)
    WHERE is_active = TRUE AND next_due_date <= CURRENT_DATE;

-- =====================================================
-- PERFORMANCE MONITORING PROCEDURES
-- =====================================================

-- Function to check index usage statistics
CREATE OR REPLACE FUNCTION check_index_usage()
RETURNS TABLE(
    schemaname text,
    tablename text,
    indexname text,
    num_scans bigint,
    tuples_read bigint,
    tuples_fetched bigint,
    usage_ratio numeric
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        psi.schemaname::text,
        psi.relname::text as tablename,
        psi.indexrelname::text as indexname,
        psi.idx_scan as num_scans,
        psi.idx_tup_read as tuples_read,
        psi.idx_tup_fetch as tuples_fetched,
        CASE 
            WHEN psi.idx_tup_read = 0 THEN 0
            ELSE ROUND((psi.idx_tup_fetch::numeric / psi.idx_tup_read::numeric) * 100, 2)
        END as usage_ratio
    FROM pg_stat_user_indexes psi
    WHERE psi.schemaname = 'finance'
    ORDER BY psi.idx_scan DESC;
END;
$$ LANGUAGE plpgsql;

-- Function to identify unused indexes
CREATE OR REPLACE FUNCTION find_unused_indexes()
RETURNS TABLE(
    schemaname text,
    tablename text,
    indexname text,
    index_size text
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        psi.schemaname::text,
        psi.relname::text as tablename,
        psi.indexrelname::text as indexname,
        pg_size_pretty(pg_relation_size(psi.indexrelid)) as index_size
    FROM pg_stat_user_indexes psi
    JOIN pg_index pi ON psi.indexrelid = pi.indexrelid
    WHERE psi.schemaname = 'finance'
    AND psi.idx_scan = 0
    AND NOT pi.indisunique  -- Don't suggest removing unique indexes
    AND NOT pi.indisprimary -- Don't suggest removing primary key indexes
    ORDER BY pg_relation_size(psi.indexrelid) DESC;
END;
$$ LANGUAGE plpgsql;

-- Function to analyze table statistics
CREATE OR REPLACE FUNCTION analyze_table_stats()
RETURNS TABLE(
    schemaname text,
    tablename text,
    n_tup_ins bigint,
    n_tup_upd bigint,
    n_tup_del bigint,
    n_live_tup bigint,
    n_dead_tup bigint,
    last_analyze timestamp with time zone
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        pst.schemaname::text,
        pst.relname::text as tablename,
        pst.n_tup_ins,
        pst.n_tup_upd,
        pst.n_tup_del,
        pst.n_live_tup,
        pst.n_dead_tup,
        pst.last_analyze
    FROM pg_stat_user_tables pst
    WHERE pst.schemaname = 'finance'
    ORDER BY pst.n_live_tup DESC;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- MAINTENANCE PROCEDURES
-- =====================================================

-- Procedure to update table statistics
CREATE OR REPLACE FUNCTION update_statistics()
RETURNS text AS $$
DECLARE
    table_name text;
    result_msg text := '';
BEGIN
    FOR table_name IN 
        SELECT relname FROM pg_stat_user_tables 
        WHERE schemaname = 'finance'
    LOOP
        EXECUTE 'ANALYZE finance.' || table_name;
        result_msg := result_msg || 'Analyzed: ' || table_name || E'\n';
    END LOOP;
    
    result_msg := result_msg || 'Statistics update completed at: ' || CURRENT_TIMESTAMP;
    RETURN result_msg;
END;
$$ LANGUAGE plpgsql;

-- Procedure to reindex all tables (use with caution in production)
CREATE OR REPLACE FUNCTION reindex_finance_schema()
RETURNS text AS $$
DECLARE
    table_name text;
    result_msg text := '';
BEGIN
    FOR table_name IN 
        SELECT relname FROM pg_stat_user_tables 
        WHERE schemaname = 'finance'
    LOOP
        EXECUTE 'REINDEX TABLE finance.' || table_name;
        result_msg := result_msg || 'Reindexed: ' || table_name || E'\n';
    END LOOP;
    
    result_msg := result_msg || 'Reindex completed at: ' || CURRENT_TIMESTAMP;
    RETURN result_msg;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- PERFORMANCE MONITORING VIEWS
-- =====================================================

-- View for monitoring database performance
CREATE OR REPLACE VIEW view_performance_summary AS
SELECT 
    'Index Usage' as metric_type,
    COUNT(*) as total_count,
    COUNT(*) FILTER (WHERE idx_scan > 100) as high_usage,
    COUNT(*) FILTER (WHERE idx_scan = 0) as unused_count
FROM pg_stat_user_indexes 
WHERE schemaname = 'finance'
UNION ALL
SELECT 
    'Table Activity' as metric_type,
    COUNT(*) as total_count,
    COUNT(*) FILTER (WHERE n_tup_ins + n_tup_upd + n_tup_del > 1000) as high_activity,
    COUNT(*) FILTER (WHERE last_analyze < CURRENT_DATE - INTERVAL '7 days') as needs_analyze
FROM pg_stat_user_tables 
WHERE schemaname = 'finance';

-- =====================================================
-- COMMENTS ON PERFORMANCE OBJECTS
-- =====================================================

COMMENT ON FUNCTION analyze_query_performance() IS 'Monitor slow queries and execution statistics';
COMMENT ON FUNCTION check_index_usage() IS 'Analyze index usage patterns and efficiency';  
COMMENT ON FUNCTION find_unused_indexes() IS 'Identify indexes that may be candidates for removal';
COMMENT ON FUNCTION analyze_table_stats() IS 'Review table activity and statistics freshness';
COMMENT ON FUNCTION update_statistics() IS 'Update table statistics for optimal query planning';
COMMENT ON FUNCTION reindex_finance_schema() IS 'Rebuild all indexes (maintenance operation)';
COMMENT ON VIEW view_performance_summary IS 'High-level performance metrics overview';

-- System categories (frequently referenced)
CREATE INDEX idx_categories_system_only ON categories(category_type, category_name)
    WHERE is_system = TRUE;

-- =====================================================
-- COMPOSITE INDEXES FOR COMPLEX QUERIES
-- =====================================================

-- Transaction analysis by user, date range, and category
CREATE INDEX idx_transactions_analysis ON transactions(
    account_id, 
    transaction_date, 
    category_id, 
    transaction_type
) INCLUDE (amount, description);

-- Budget performance analysis
CREATE INDEX idx_budget_performance ON budget_categories(
    budget_id, 
    allocated_amount, 
    spent_amount
) INCLUDE (category_id);

-- Account balance tracking
CREATE INDEX idx_account_balance_history ON transactions(
    account_id, 
    transaction_date, 
    transaction_type
) INCLUDE (amount);

-- Cross-account transfer analysis
CREATE INDEX idx_transfer_analysis ON transfers(
    from_account_id, 
    to_account_id, 
    transfer_date
) INCLUDE (amount, fee_amount);

-- =====================================================
-- TEXT SEARCH INDEXES
-- =====================================================

-- Full-text search on transaction descriptions
CREATE INDEX idx_transactions_description_text ON transactions 
    USING gin(to_tsvector('english', description || ' ' || COALESCE(notes, '')));

-- Search on account names and bank names
CREATE INDEX idx_accounts_search_text ON accounts 
    USING gin(to_tsvector('english', account_name || ' ' || COALESCE(bank_name, '') || ' ' || COALESCE(notes, '')));

-- Search on category names and descriptions
CREATE INDEX idx_categories_search_text ON categories 
    USING gin(to_tsvector('english', category_name || ' ' || COALESCE(description, '')));

-- =====================================================
-- SPECIALIZED INDEXES
-- =====================================================

-- Hash index for exact reference number lookups
CREATE INDEX idx_transactions_reference_hash ON transactions USING hash(reference_number);
CREATE INDEX idx_transfers_reference_hash ON transfers USING hash(reference_number);

-- B-tree index for range queries on amounts
CREATE INDEX idx_transactions_amount_range ON transactions(amount) 
    WHERE amount > 1000; -- For large transaction analysis

-- Functional index for monthly grouping
CREATE INDEX idx_transactions_month_year ON transactions(
    EXTRACT(YEAR FROM transaction_date),
    EXTRACT(MONTH FROM transaction_date),
    transaction_type
);

-- =====================================================
-- INDEX MAINTENANCE NOTES
-- =====================================================

-- Monitor index usage with:
-- SELECT schemaname, tablename, attname, n_distinct, correlation 
-- FROM pg_stats WHERE schemaname = 'finance';

-- Check index usage:
-- SELECT indexrelname, idx_tup_read, idx_tup_fetch 
-- FROM pg_stat_user_indexes 
-- WHERE schemaname = 'finance';

-- Rebuild indexes periodically for optimal performance:
-- REINDEX INDEX CONCURRENTLY index_name;

COMMENT ON INDEX idx_transactions_account_date IS 'Primary index for account transaction history queries';
COMMENT ON INDEX idx_transactions_analysis IS 'Composite index for complex transaction analysis queries';
COMMENT ON INDEX idx_budget_performance IS 'Optimizes budget vs actual spending comparisons';
COMMENT ON INDEX idx_recurring_pending IS 'Efficiently finds due recurring transactions';
COMMENT ON INDEX idx_transactions_description_text IS 'Full-text search on transaction descriptions and notes';