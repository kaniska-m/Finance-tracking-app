-- =====================================================
-- Essential Financial Reports Views for Reports API
-- =====================================================

-- Set search path
SET search_path TO finance, public;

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
        SUM(CASE WHEN t.transaction_type = 'income' THEN t.amount ELSE 0 END) as total_income,
        SUM(CASE WHEN t.transaction_type = 'expense' THEN t.amount ELSE 0 END) as total_expenses,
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
        SUM(CASE WHEN t.transaction_type = 'income' THEN t.amount ELSE 0 END) as monthly_income,
        SUM(CASE WHEN t.transaction_type = 'expense' THEN t.amount ELSE 0 END) as monthly_expenses,
        SUM(CASE WHEN t.transaction_type = 'income' THEN t.amount ELSE -t.amount END) as monthly_net
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    WHERE t.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
    GROUP BY a.user_id
) monthly_summary ON u.user_id = monthly_summary.user_id;

-- View: Monthly Spending Analysis for Reports API
CREATE OR REPLACE VIEW monthly_spending_analysis AS
WITH monthly_data AS (
    SELECT 
        a.user_id,
        DATE_TRUNC('month', t.transaction_date) as spending_month,
        SUM(CASE WHEN t.transaction_type = 'income' THEN t.amount ELSE 0 END) as total_income,
        SUM(CASE WHEN t.transaction_type = 'expense' THEN t.amount ELSE 0 END) as total_expenses,
        SUM(CASE WHEN t.transaction_type = 'income' THEN t.amount ELSE -t.amount END) as net_income,
        COUNT(*) as transaction_count,
        AVG(t.amount) as avg_transaction_amount
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    GROUP BY a.user_id, DATE_TRUNC('month', t.transaction_date)
),
monthly_categories AS (
    SELECT 
        a.user_id,
        DATE_TRUNC('month', t.transaction_date) as spending_month,
        c.category_name,
        SUM(t.amount) as category_amount,
        ROW_NUMBER() OVER (
            PARTITION BY a.user_id, DATE_TRUNC('month', t.transaction_date) 
            ORDER BY SUM(t.amount) DESC
        ) as rn
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN categories c ON t.category_id = c.category_id
    WHERE t.transaction_type = 'expense'
    GROUP BY a.user_id, DATE_TRUNC('month', t.transaction_date), c.category_name
)
SELECT 
    md.user_id,
    md.spending_month,
    md.total_income,
    md.total_expenses,
    md.net_income,
    md.transaction_count,
    md.avg_transaction_amount,
    mc.category_name as top_spending_category,
    mc.category_amount as top_category_amount
FROM monthly_data md
LEFT JOIN monthly_categories mc ON md.user_id = mc.user_id 
    AND md.spending_month = mc.spending_month 
    AND mc.rn = 1
ORDER BY md.user_id, md.spending_month DESC;

-- Grant permissions to finance_user
GRANT SELECT ON user_financial_summary TO finance_user;
GRANT SELECT ON monthly_spending_analysis TO finance_user;

-- Comments
COMMENT ON VIEW user_financial_summary IS 'Complete financial summary for users including balances, transactions, and monthly metrics';
COMMENT ON VIEW monthly_spending_analysis IS 'Monthly spending analysis with top categories and trend data';