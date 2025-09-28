-- =====================================================
-- Detailed User Profiles - Personal Finance Tracker
-- =====================================================
-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- USER PROFILES WITH DETAILED BREAKDOWN
-- =====================================================

SELECT 
    u.username,
    u.first_name || ' ' || u.last_name as full_name,
    u.email,
    COUNT(DISTINCT a.account_id) as total_accounts,
    COUNT(DISTINCT t.transaction_id) as total_transactions,
    COUNT(DISTINCT b.budget_id) as active_budgets,
    ROUND(SUM(CASE 
        WHEN at.is_asset THEN a.current_balance 
        ELSE -ABS(a.current_balance) 
    END), 2) as net_worth,
    -- Income for September 2025
    ROUND(COALESCE((
        SELECT SUM(t2.amount) 
        FROM transactions t2 
        JOIN accounts a2 ON t2.account_id = a2.account_id 
        WHERE a2.user_id = u.user_id 
        AND t2.transaction_type = 'INCOME'
        AND EXTRACT(YEAR FROM t2.transaction_date) = 2025
        AND EXTRACT(MONTH FROM t2.transaction_date) = 9
    ), 0), 2) as september_income,
    -- Expenses for September 2025
    ROUND(COALESCE((
        SELECT SUM(t3.amount) 
        FROM transactions t3 
        JOIN accounts a3 ON t3.account_id = a3.account_id 
        WHERE a3.user_id = u.user_id 
        AND t3.transaction_type = 'EXPENSE'
        AND EXTRACT(YEAR FROM t3.transaction_date) = 2025
        AND EXTRACT(MONTH FROM t3.transaction_date) = 9
    ), 0), 2) as september_expenses
FROM users u
LEFT JOIN accounts a ON u.user_id = a.user_id
LEFT JOIN account_types at ON a.type_id = at.type_id
LEFT JOIN transactions t ON a.account_id = t.account_id
LEFT JOIN budgets b ON u.user_id = b.user_id AND b.is_active = TRUE
WHERE u.is_active = TRUE
GROUP BY u.user_id, u.username, u.first_name, u.last_name, u.email
ORDER BY net_worth DESC;