-- =====================================================
-- Quick Sample Data Overview - Single Result View
-- =====================================================
-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- QUICK OVERVIEW - All Key Metrics in One View
-- =====================================================

-- 1. Record Counts Summary
SELECT 
    'RECORD COUNTS' as section,
    'users: ' || (SELECT COUNT(*) FROM users) ||
    ' | accounts: ' || (SELECT COUNT(*) FROM accounts) ||
    ' | transactions: ' || (SELECT COUNT(*) FROM transactions) ||
    ' | categories: ' || (SELECT COUNT(*) FROM categories) ||
    ' | budgets: ' || (SELECT COUNT(*) FROM budgets) as summary;

-- 2. User Overview with Net Worth
SELECT 
    'USER OVERVIEW' as section,
    u.username,
    u.first_name || ' ' || u.last_name as full_name,
    COUNT(DISTINCT a.account_id) as accounts,
    COUNT(DISTINCT t.transaction_id) as transactions,
    ROUND(SUM(CASE 
        WHEN at.is_asset THEN a.current_balance 
        ELSE -ABS(a.current_balance) 
    END), 2) as net_worth
FROM users u
LEFT JOIN accounts a ON u.user_id = a.user_id
LEFT JOIN account_types at ON a.type_id = at.type_id
LEFT JOIN transactions t ON a.account_id = t.account_id
WHERE u.is_active = TRUE
GROUP BY u.user_id, u.username, u.first_name, u.last_name
ORDER BY net_worth DESC;

-- 3. Account Summary
SELECT 
    'ACCOUNT SUMMARY' as section,
    u.username,
    at.type_name,
    a.account_name,
    a.current_balance,
    CASE WHEN at.is_asset THEN 'Asset' ELSE 'Liability' END as type
FROM users u
JOIN accounts a ON u.user_id = a.user_id
JOIN account_types at ON a.type_id = at.type_id
WHERE u.is_active = TRUE AND a.is_active = TRUE
ORDER BY u.username, a.current_balance DESC;

-- 4. Recent Transactions
SELECT 
    'RECENT TRANSACTIONS' as section,
    u.username,
    t.transaction_date,
    t.transaction_type,
    c.category_name,
    t.amount,
    t.description
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
JOIN categories c ON t.category_id = c.category_id
WHERE t.transaction_date >= '2025-09-01'
ORDER BY t.transaction_date DESC, u.username
LIMIT 15;

-- 5. Budget Summary
SELECT 
    'BUDGET SUMMARY' as section,
    u.username,
    b.budget_name,
    b.total_budget,
    COUNT(bc.budget_category_id) as categories_budgeted,
    ROUND(SUM(bc.allocated_amount), 2) as total_allocated
FROM users u
JOIN budgets b ON u.user_id = b.user_id
LEFT JOIN budget_categories bc ON b.budget_id = bc.budget_id
WHERE b.is_active = TRUE
GROUP BY u.user_id, u.username, b.budget_id, b.budget_name, b.total_budget
ORDER BY u.username;

-- 6. Top Spending Categories
SELECT 
    'TOP SPENDING' as section,
    c.category_name,
    COUNT(t.transaction_id) as transaction_count,
    ROUND(SUM(t.amount), 2) as total_spent
FROM categories c
JOIN transactions t ON c.category_id = t.category_id
WHERE c.category_type = 'EXPENSE'
GROUP BY c.category_id, c.category_name
HAVING COUNT(t.transaction_id) > 0
ORDER BY total_spent DESC
LIMIT 8;

-- 7. Final Summary
SELECT 
    'FINAL SUMMARY' as section,
    'Total Users: ' || (SELECT COUNT(*) FROM users WHERE is_active = TRUE) ||
    ' | Total Net Worth: $' || (
        SELECT ROUND(SUM(CASE WHEN at.is_asset THEN a.current_balance ELSE -ABS(a.current_balance) END), 2)
        FROM accounts a
        JOIN account_types at ON a.type_id = at.type_id
        JOIN users u ON a.user_id = u.user_id
        WHERE u.is_active = TRUE AND a.is_active = TRUE
    ) ||
    ' | Sept 2025 Income: $' || (
        SELECT ROUND(SUM(t.amount), 2)
        FROM transactions t
        JOIN accounts a ON t.account_id = a.account_id
        WHERE t.transaction_type = 'INCOME'
        AND EXTRACT(YEAR FROM t.transaction_date) = 2025
        AND EXTRACT(MONTH FROM t.transaction_date) = 9
    ) as summary;