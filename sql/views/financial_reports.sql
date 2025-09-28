-- =====================================================
-- Personal Finance Tracker - Financial Reports Views
-- =====================================================
-- This script creates database views for financial reporting,
-- analysis, and business intelligence queries
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- ACCOUNT SUMMARY VIEWS
-- =====================================================

-- View: Account Overview with Current Status
CREATE OR REPLACE VIEW view_account_overview AS
SELECT 
    a.account_id,
    a.user_id,
    u.username,
    u.first_name || ' ' || u.last_name as full_name,
    at.type_name as account_type,
    at.is_asset,
    a.account_name,
    a.bank_name,
    a.current_balance,
    a.opening_balance,
    (a.current_balance - a.opening_balance) as balance_change,
    a.date_opened,
    (CURRENT_DATE - a.date_opened) as days_open,
    a.is_active,
    -- Transaction statistics
    COALESCE(ts.total_transactions, 0) as total_transactions,
    COALESCE(ts.total_income, 0) as total_income,
    COALESCE(ts.total_expenses, 0) as total_expenses,
    COALESCE(ts.net_flow, 0) as net_transaction_flow,
    COALESCE(ts.first_transaction_date, a.date_opened) as first_transaction_date,
    ts.last_transaction_date,
    -- Balance validation
    calculate_account_balance(a.account_id) as calculated_balance,
    ABS(a.current_balance - calculate_account_balance(a.account_id)) as balance_variance
FROM accounts a
JOIN users u ON a.user_id = u.user_id
JOIN account_types at ON a.type_id = at.type_id
LEFT JOIN (
    SELECT 
        account_id,
        COUNT(*) as total_transactions,
        SUM(CASE WHEN transaction_type = 'INCOME' THEN amount ELSE 0 END) as total_income,
        SUM(CASE WHEN transaction_type = 'EXPENSE' THEN amount ELSE 0 END) as total_expenses,
        SUM(CASE WHEN transaction_type = 'INCOME' THEN amount ELSE -amount END) as net_flow,
        MIN(transaction_date) as first_transaction_date,
        MAX(transaction_date) as last_transaction_date
    FROM transactions
    GROUP BY account_id
) ts ON a.account_id = ts.account_id;

-- View: User Net Worth Summary
CREATE OR REPLACE VIEW view_user_net_worth AS
SELECT 
    u.user_id,
    u.username,
    u.first_name || ' ' || u.last_name as full_name,
    u.email,
    -- Asset accounts (positive balance adds to net worth)
    COALESCE(SUM(CASE WHEN at.is_asset = TRUE THEN a.current_balance ELSE 0 END), 0) as total_assets,
    -- Liability accounts (negative balance reduces net worth)
    COALESCE(SUM(CASE WHEN at.is_asset = FALSE THEN ABS(a.current_balance) ELSE 0 END), 0) as total_liabilities,
    -- Net worth calculation
    COALESCE(SUM(CASE 
        WHEN at.is_asset = TRUE THEN a.current_balance 
        ELSE -ABS(a.current_balance) 
    END), 0) as net_worth,
    -- Account counts
    COUNT(CASE WHEN at.is_asset = TRUE AND a.is_active = TRUE THEN 1 END) as active_asset_accounts,
    COUNT(CASE WHEN at.is_asset = FALSE AND a.is_active = TRUE THEN 1 END) as active_liability_accounts,
    COUNT(CASE WHEN a.is_active = TRUE THEN 1 END) as total_active_accounts,
    -- Activity indicators
    u.last_login,
    u.date_created as member_since
FROM users u
LEFT JOIN accounts a ON u.user_id = a.user_id AND a.is_active = TRUE
LEFT JOIN account_types at ON a.type_id = at.type_id
WHERE u.is_active = TRUE
GROUP BY u.user_id, u.username, u.first_name, u.last_name, u.email, u.last_login, u.date_created;

-- =====================================================
-- TRANSACTION ANALYSIS VIEWS
-- =====================================================

-- View: Monthly Transaction Summary
CREATE OR REPLACE VIEW view_monthly_transaction_summary AS
SELECT 
    a.user_id,
    EXTRACT(YEAR FROM t.transaction_date) as transaction_year,
    EXTRACT(MONTH FROM t.transaction_date) as transaction_month,
    TO_CHAR(t.transaction_date, 'YYYY-MM') as year_month,
    TO_CHAR(DATE_TRUNC('month', t.transaction_date), 'Mon YYYY') as month_name,
    DATE_TRUNC('month', t.transaction_date)::DATE as month_start_date,
    -- Income and expense totals
    SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE 0 END) as total_income,
    SUM(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount ELSE 0 END) as total_expenses,
    SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE -t.amount END) as net_income,
    -- Transaction counts
    COUNT(*) as total_transactions,
    COUNT(CASE WHEN t.transaction_type = 'INCOME' THEN 1 END) as income_transactions,
    COUNT(CASE WHEN t.transaction_type = 'EXPENSE' THEN 1 END) as expense_transactions,
    -- Average amounts
    AVG(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount END) as avg_income_amount,
    AVG(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount END) as avg_expense_amount,
    AVG(t.amount) as avg_transaction_amount,
    -- Min/Max amounts
    MAX(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount END) as max_income_amount,
    MAX(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount END) as max_expense_amount,
    MIN(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount END) as min_income_amount,
    MIN(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount END) as min_expense_amount
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
GROUP BY 
    a.user_id,
    EXTRACT(YEAR FROM t.transaction_date),
    EXTRACT(MONTH FROM t.transaction_date),
    DATE_TRUNC('month', t.transaction_date);

-- View: Category Spending Analysis
CREATE OR REPLACE VIEW view_category_spending_analysis AS
SELECT 
    a.user_id,
    c.category_id,
    c.category_name,
    pc.category_name as parent_category_name,
    c.category_type,
    c.is_system,
    -- Current month
    COALESCE(SUM(CASE 
        WHEN t.transaction_date >= DATE_TRUNC('month', CURRENT_DATE) 
        THEN t.amount ELSE 0 
    END), 0) as current_month_amount,
    COUNT(CASE 
        WHEN t.transaction_date >= DATE_TRUNC('month', CURRENT_DATE) 
        THEN 1 
    END) as current_month_transactions,
    -- Last month
    COALESCE(SUM(CASE 
        WHEN t.transaction_date >= DATE_TRUNC('month', CURRENT_DATE - INTERVAL '1 month')
        AND t.transaction_date < DATE_TRUNC('month', CURRENT_DATE)
        THEN t.amount ELSE 0 
    END), 0) as last_month_amount,
    -- Last 3 months
    COALESCE(SUM(CASE 
        WHEN t.transaction_date >= CURRENT_DATE - INTERVAL '3 months'
        THEN t.amount ELSE 0 
    END), 0) as last_3_months_amount,
    -- Last 12 months
    COALESCE(SUM(CASE 
        WHEN t.transaction_date >= CURRENT_DATE - INTERVAL '12 months'
        THEN t.amount ELSE 0 
    END), 0) as last_12_months_amount,
    -- All time
    COALESCE(SUM(t.amount), 0) as all_time_amount,
    COUNT(*) as total_transactions,
    MIN(t.transaction_date) as first_transaction_date,
    MAX(t.transaction_date) as last_transaction_date,
    AVG(t.amount) as avg_transaction_amount
FROM categories c
LEFT JOIN categories pc ON c.parent_category_id = pc.category_id
LEFT JOIN transactions t ON c.category_id = t.category_id
LEFT JOIN accounts a ON t.account_id = a.account_id
WHERE c.is_active = TRUE
GROUP BY 
    a.user_id, c.category_id, c.category_name, pc.category_name, 
    c.category_type, c.is_system
HAVING COUNT(*) > 0 OR a.user_id IS NULL; -- Include categories with no transactions for system categories

-- =====================================================
-- BUDGET TRACKING VIEWS
-- =====================================================

-- View: Budget Performance Dashboard
CREATE OR REPLACE VIEW view_budget_performance AS
SELECT 
    b.budget_id,
    b.user_id,
    b.budget_name,
    b.budget_period,
    b.start_date,
    b.end_date,
    b.total_budget,
    b.is_active,
    -- Time calculations
    (b.end_date - b.start_date + 1) as total_days,
    GREATEST(0, CURRENT_DATE - b.start_date + 1) as days_elapsed,
    GREATEST(0, b.end_date - CURRENT_DATE) as days_remaining,
    CASE 
        WHEN b.end_date <= b.start_date THEN 100.0
        ELSE ROUND(
            (GREATEST(0, CURRENT_DATE - b.start_date + 1)::NUMERIC / 
             GREATEST(1, b.end_date - b.start_date + 1)::NUMERIC) * 100, 2
        )
    END as percent_time_elapsed,
    -- Budget totals
    COALESCE(budget_totals.total_allocated, 0) as total_allocated,
    COALESCE(budget_totals.total_spent, 0) as total_spent,
    (b.total_budget - COALESCE(budget_totals.total_allocated, 0)) as unallocated_amount,
    (COALESCE(budget_totals.total_allocated, 0) - COALESCE(budget_totals.total_spent, 0)) as remaining_amount,
    -- Performance metrics
    CASE 
        WHEN COALESCE(budget_totals.total_allocated, 0) = 0 THEN 0.0
        ELSE ROUND((COALESCE(budget_totals.total_spent, 0) / COALESCE(budget_totals.total_allocated, 1)) * 100, 2)
    END as percent_budget_used,
    CASE 
        WHEN b.total_budget = 0 THEN 0.0
        ELSE ROUND((COALESCE(budget_totals.total_spent, 0) / b.total_budget) * 100, 2)
    END as percent_total_budget_used,
    -- Status indicators
    (COALESCE(budget_totals.total_spent, 0) > COALESCE(budget_totals.total_allocated, 0)) as is_over_allocated_budget,
    (COALESCE(budget_totals.total_spent, 0) > b.total_budget) as is_over_total_budget,
    (CURRENT_DATE BETWEEN b.start_date AND b.end_date) as is_current_period,
    budget_totals.category_count
FROM budgets b
LEFT JOIN (
    SELECT 
        budget_id,
        SUM(allocated_amount) as total_allocated,
        SUM(spent_amount) as total_spent,
        COUNT(*) as category_count
    FROM budget_categories
    GROUP BY budget_id
) budget_totals ON b.budget_id = budget_totals.budget_id;

-- View: Budget Category Performance
CREATE OR REPLACE VIEW view_budget_category_performance AS
SELECT 
    bc.budget_category_id,
    bc.budget_id,
    b.user_id,
    b.budget_name,
    b.start_date,
    b.end_date,
    c.category_id,
    c.category_name,
    pc.category_name as parent_category_name,
    bc.allocated_amount,
    bc.spent_amount,
    (bc.allocated_amount - bc.spent_amount) as remaining_amount,
    -- Performance percentages
    CASE 
        WHEN bc.allocated_amount = 0 THEN 0.0
        ELSE ROUND((bc.spent_amount / bc.allocated_amount) * 100, 2)
    END as percent_spent,
    CASE 
        WHEN b.total_budget = 0 THEN 0.0
        ELSE ROUND((bc.allocated_amount / b.total_budget) * 100, 2)
    END as percent_of_total_budget,
    -- Status indicators
    (bc.spent_amount > bc.allocated_amount) as is_over_budget,
    (bc.spent_amount >= bc.allocated_amount * 0.9) as is_near_limit,
    (bc.spent_amount >= bc.allocated_amount * 0.8) as is_warning_level,
    -- Daily spending rate
    CASE 
        WHEN CURRENT_DATE < b.start_date THEN 0.0
        WHEN CURRENT_DATE > b.end_date THEN 
            CASE WHEN (b.end_date - b.start_date + 1) = 0 THEN 0 
                 ELSE bc.spent_amount / (b.end_date - b.start_date + 1) END
        ELSE 
            CASE WHEN (CURRENT_DATE - b.start_date + 1) = 0 THEN 0
                 ELSE bc.spent_amount / (CURRENT_DATE - b.start_date + 1) END
    END as daily_spending_rate,
    -- Projected spending
    CASE 
        WHEN CURRENT_DATE < b.start_date THEN bc.spent_amount
        WHEN CURRENT_DATE >= b.end_date THEN bc.spent_amount
        WHEN (CURRENT_DATE - b.start_date + 1) = 0 THEN bc.spent_amount
        ELSE (bc.spent_amount / (CURRENT_DATE - b.start_date + 1)) * (b.end_date - b.start_date + 1)
    END as projected_total_spending,
    -- Transaction statistics for this category in budget period
    transaction_stats.transaction_count,
    transaction_stats.avg_transaction_amount,
    transaction_stats.max_transaction_amount,
    transaction_stats.last_transaction_date,
    bc.notes
FROM budget_categories bc
JOIN budgets b ON bc.budget_id = b.budget_id
JOIN categories c ON bc.category_id = c.category_id
LEFT JOIN categories pc ON c.parent_category_id = pc.category_id
LEFT JOIN (
    SELECT 
        t.category_id,
        bc2.budget_id,
        COUNT(*) as transaction_count,
        AVG(t.amount) as avg_transaction_amount,
        MAX(t.amount) as max_transaction_amount,
        MAX(t.transaction_date) as last_transaction_date
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN budget_categories bc2 ON t.category_id = bc2.category_id
    JOIN budgets b2 ON bc2.budget_id = b2.budget_id AND a.user_id = b2.user_id
    WHERE t.transaction_type = 'EXPENSE'
    AND t.transaction_date >= b2.start_date
    AND t.transaction_date <= b2.end_date
    GROUP BY t.category_id, bc2.budget_id
) transaction_stats ON bc.category_id = transaction_stats.category_id 
                   AND bc.budget_id = transaction_stats.budget_id;

-- =====================================================
-- FINANCIAL TRENDS AND ANALYSIS
-- =====================================================

-- View: Income vs Expenses Trend
CREATE OR REPLACE VIEW view_income_expense_trends AS
WITH monthly_data AS (
    SELECT 
        a.user_id,
        DATE_TRUNC('month', t.transaction_date) as month_date,
        SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE 0 END) as monthly_income,
        SUM(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount ELSE 0 END) as monthly_expenses
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    WHERE t.transaction_date >= CURRENT_DATE - INTERVAL '24 months'
    GROUP BY a.user_id, DATE_TRUNC('month', t.transaction_date)
),
monthly_with_running AS (
    SELECT 
        user_id,
        month_date,
        TO_CHAR(month_date, 'YYYY-MM') as year_month,
        TO_CHAR(month_date, 'Mon YYYY') as month_name,
        monthly_income,
        monthly_expenses,
        (monthly_income - monthly_expenses) as net_income,
        -- Running totals
        SUM(monthly_income) OVER (
            PARTITION BY user_id 
            ORDER BY month_date 
            ROWS UNBOUNDED PRECEDING
        ) as cumulative_income,
        SUM(monthly_expenses) OVER (
            PARTITION BY user_id 
            ORDER BY month_date 
            ROWS UNBOUNDED PRECEDING
        ) as cumulative_expenses,
        -- Moving averages (3-month)
        AVG(monthly_income) OVER (
            PARTITION BY user_id 
            ORDER BY month_date 
            ROWS 2 PRECEDING
        ) as avg_income_3m,
        AVG(monthly_expenses) OVER (
            PARTITION BY user_id 
            ORDER BY month_date 
            ROWS 2 PRECEDING
        ) as avg_expenses_3m,
        -- Previous month comparison
        LAG(monthly_income) OVER (
            PARTITION BY user_id 
            ORDER BY month_date
        ) as prev_month_income,
        LAG(monthly_expenses) OVER (
            PARTITION BY user_id 
            ORDER BY month_date
        ) as prev_month_expenses
    FROM monthly_data
)
SELECT 
    user_id,
    month_date::DATE,
    year_month,
    month_name,
    monthly_income,
    monthly_expenses,
    net_income,
    cumulative_income,
    cumulative_expenses,
    (cumulative_income - cumulative_expenses) as cumulative_net_income,
    ROUND(avg_income_3m, 2) as avg_income_3m,
    ROUND(avg_expenses_3m, 2) as avg_expenses_3m,
    ROUND((avg_income_3m - avg_expenses_3m), 2) as avg_net_income_3m,
    -- Month-over-month change percentages
    CASE 
        WHEN prev_month_income IS NULL OR prev_month_income = 0 THEN NULL
        ELSE ROUND(((monthly_income - prev_month_income) / prev_month_income) * 100, 2)
    END as income_change_percent,
    CASE 
        WHEN prev_month_expenses IS NULL OR prev_month_expenses = 0 THEN NULL
        ELSE ROUND(((monthly_expenses - prev_month_expenses) / prev_month_expenses) * 100, 2)
    END as expense_change_percent,
    -- Savings rate
    CASE 
        WHEN monthly_income = 0 THEN 0.0
        ELSE ROUND((net_income / monthly_income) * 100, 2)
    END as savings_rate_percent
FROM monthly_with_running
ORDER BY user_id, month_date DESC;

-- View: Top Spending Categories
CREATE OR REPLACE VIEW view_top_spending_categories AS
WITH category_spending AS (
    SELECT 
        a.user_id,
        c.category_id,
        c.category_name,
        pc.category_name as parent_category_name,
        -- Different time periods
        SUM(CASE 
            WHEN t.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
            THEN t.amount ELSE 0 
        END) as last_30_days,
        SUM(CASE 
            WHEN t.transaction_date >= DATE_TRUNC('month', CURRENT_DATE)
            THEN t.amount ELSE 0 
        END) as current_month,
        SUM(CASE 
            WHEN t.transaction_date >= CURRENT_DATE - INTERVAL '90 days'
            THEN t.amount ELSE 0 
        END) as last_90_days,
        SUM(CASE 
            WHEN t.transaction_date >= CURRENT_DATE - INTERVAL '12 months'
            THEN t.amount ELSE 0 
        END) as last_12_months,
        COUNT(*) as total_transactions,
        AVG(t.amount) as avg_transaction_amount,
        MAX(t.amount) as max_transaction_amount,
        MAX(t.transaction_date) as last_transaction_date
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN categories c ON t.category_id = c.category_id
    LEFT JOIN categories pc ON c.parent_category_id = pc.category_id
    WHERE t.transaction_type = 'EXPENSE'
    GROUP BY a.user_id, c.category_id, c.category_name, pc.category_name
),
user_totals AS (
    SELECT 
        user_id,
        SUM(last_30_days) as user_total_30_days,
        SUM(current_month) as user_total_current_month,
        SUM(last_90_days) as user_total_90_days,
        SUM(last_12_months) as user_total_12_months
    FROM category_spending
    GROUP BY user_id
)
SELECT 
    cs.*,
    -- Percentage of user's total spending
    CASE 
        WHEN ut.user_total_30_days = 0 THEN 0.0
        ELSE ROUND((cs.last_30_days / ut.user_total_30_days) * 100, 2)
    END as percent_of_30_days,
    CASE 
        WHEN ut.user_total_current_month = 0 THEN 0.0
        ELSE ROUND((cs.current_month / ut.user_total_current_month) * 100, 2)
    END as percent_of_current_month,
    CASE 
        WHEN ut.user_total_90_days = 0 THEN 0.0
        ELSE ROUND((cs.last_90_days / ut.user_total_90_days) * 100, 2)
    END as percent_of_90_days,
    CASE 
        WHEN ut.user_total_12_months = 0 THEN 0.0
        ELSE ROUND((cs.last_12_months / ut.user_total_12_months) * 100, 2)
    END as percent_of_12_months,
    -- Rankings within user
    ROW_NUMBER() OVER (PARTITION BY cs.user_id ORDER BY cs.last_30_days DESC) as rank_30_days,
    ROW_NUMBER() OVER (PARTITION BY cs.user_id ORDER BY cs.current_month DESC) as rank_current_month,
    ROW_NUMBER() OVER (PARTITION BY cs.user_id ORDER BY cs.last_12_months DESC) as rank_12_months
FROM category_spending cs
JOIN user_totals ut ON cs.user_id = ut.user_id
WHERE cs.last_12_months > 0;

-- =====================================================
-- USER FINANCIAL SUMMARY VIEW
-- =====================================================

-- View: Complete User Financial Summary for Reports API
CREATE OR REPLACE VIEW user_financial_summary AS
SELECT 
    u.user_id,
    u.username,
    u.email,
    -- Account totals
    COALESCE(acc_summary.total_balance, 0) as total_balance,
    COALESCE(acc_summary.accounts_count, 0) as accounts_count,
    -- Transaction totals (all time)
    COALESCE(txn_summary.total_income, 0) as total_income,
    COALESCE(txn_summary.total_expenses, 0) as total_expenses,
    COALESCE(txn_summary.total_income - txn_summary.total_expenses, 0) as net_worth,
    COALESCE(txn_summary.transactions_count, 0) as transactions_count,
    -- Budget and goal counts
    COALESCE(budget_summary.active_budgets_count, 0) as active_budgets_count,
    0 as active_goals_count, -- Placeholder for future goals feature
    -- Monthly metrics (last 30 days)
    COALESCE(monthly_summary.monthly_income, 0) as monthly_income,
    COALESCE(monthly_summary.monthly_expenses, 0) as monthly_expenses,
    COALESCE(monthly_summary.monthly_net, 0) as monthly_net,
    -- Analysis dates
    CURRENT_TIMESTAMP as last_updated
FROM users u
LEFT JOIN (
    -- Account summary per user
    SELECT 
        user_id,
        SUM(current_balance) as total_balance,
        COUNT(*) as accounts_count
    FROM accounts 
    WHERE is_active = true
    GROUP BY user_id
) acc_summary ON u.user_id = acc_summary.user_id
LEFT JOIN (
    -- Transaction summary per user (all time)
    SELECT 
        a.user_id,
        SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE 0 END) as total_income,
        SUM(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount ELSE 0 END) as total_expenses,
        COUNT(*) as transactions_count
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    GROUP BY a.user_id
) txn_summary ON u.user_id = txn_summary.user_id
LEFT JOIN (
    -- Budget summary per user
    SELECT 
        user_id,
        COUNT(*) as active_budgets_count
    FROM budgets 
    WHERE is_active = true 
    AND end_date >= CURRENT_DATE
    GROUP BY user_id
) budget_summary ON u.user_id = budget_summary.user_id
LEFT JOIN (
    -- Monthly summary (last 30 days)
    SELECT 
        a.user_id,
        SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE 0 END) as monthly_income,
        SUM(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount ELSE 0 END) as monthly_expenses,
        SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE -t.amount END) as monthly_net
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    WHERE t.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
    GROUP BY a.user_id
) monthly_summary ON u.user_id = monthly_summary.user_id;

-- View: Monthly Spending Analysis for Reports API
CREATE OR REPLACE VIEW monthly_spending_analysis AS
SELECT 
    a.user_id,
    DATE_TRUNC('month', t.transaction_date) as spending_month,
    SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE 0 END) as total_income,
    SUM(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount ELSE 0 END) as total_expenses,
    SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE -t.amount END) as net_income,
    COUNT(*) as transaction_count,
    AVG(t.amount) as avg_transaction_amount,
    -- Top spending category for the month
    (
        SELECT c.category_name
        FROM transactions t2
        JOIN categories c ON t2.category_id = c.category_id
        WHERE t2.account_id IN (
            SELECT account_id FROM accounts WHERE user_id = a.user_id
        )
        AND DATE_TRUNC('month', t2.transaction_date) = DATE_TRUNC('month', t.transaction_date)
        AND t2.transaction_type = 'EXPENSE'
        GROUP BY c.category_name
        ORDER BY SUM(t2.amount) DESC
        LIMIT 1
    ) as top_spending_category,
    -- Top category amount
    (
        SELECT SUM(t2.amount)
        FROM transactions t2
        JOIN categories c ON t2.category_id = c.category_id
        WHERE t2.account_id IN (
            SELECT account_id FROM accounts WHERE user_id = a.user_id
        )
        AND DATE_TRUNC('month', t2.transaction_date) = DATE_TRUNC('month', t.transaction_date)
        AND t2.transaction_type = 'EXPENSE'
        GROUP BY c.category_name
        ORDER BY SUM(t2.amount) DESC
        LIMIT 1
    ) as top_category_amount
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
GROUP BY a.user_id, DATE_TRUNC('month', t.transaction_date)
ORDER BY a.user_id, spending_month DESC;

-- =====================================================
-- COMMENTS ON VIEWS
-- =====================================================

COMMENT ON VIEW view_account_overview IS 'Comprehensive account overview with balance validation and transaction statistics';
COMMENT ON VIEW view_user_net_worth IS 'User net worth calculation based on asset and liability accounts';
COMMENT ON VIEW view_monthly_transaction_summary IS 'Monthly aggregation of income and expenses with statistical analysis';
COMMENT ON VIEW view_category_spending_analysis IS 'Category-based spending analysis across multiple time periods';
COMMENT ON VIEW view_budget_performance IS 'Budget performance dashboard with time and spending metrics';
COMMENT ON VIEW view_budget_category_performance IS 'Detailed budget category performance with projections and alerts';
COMMENT ON VIEW view_income_expense_trends IS 'Monthly income and expense trends with moving averages and growth rates';
COMMENT ON VIEW view_top_spending_categories IS 'Top spending categories with percentage breakdowns and rankings';
COMMENT ON VIEW user_financial_summary IS 'Complete financial summary for users including balances, transactions, and monthly metrics';
COMMENT ON VIEW monthly_spending_analysis IS 'Monthly spending analysis with top categories and trend data';