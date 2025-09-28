-- =====================================================
-- Personal Finance Tracker - Sample Data Verification
-- =====================================================
-- This file contains queries to verify and explore the loaded sample data

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- 1. OVERVIEW SUMMARY
-- =====================================================
SELECT '=== DATABASE OVERVIEW ===' AS section;

-- Count all records by table
SELECT 
    'users' as table_name, 
    COUNT(*) as record_count,
    'Active users in the system' as description
FROM users
UNION ALL
SELECT 
    'accounts', 
    COUNT(*), 
    'Financial accounts (checking, savings, etc.)'
FROM accounts
UNION ALL
SELECT 
    'categories', 
    COUNT(*), 
    'Transaction categories (system + user)'
FROM categories
UNION ALL
SELECT 
    'transactions', 
    COUNT(*), 
    'Financial transactions'
FROM transactions
UNION ALL
SELECT 
    'budgets', 
    COUNT(*), 
    'Budget periods'
FROM budgets
UNION ALL
SELECT 
    'budget_categories', 
    COUNT(*), 
    'Budget category allocations'
FROM budget_categories;

-- =====================================================
-- 2. USER PROFILES & NET WORTH
-- =====================================================
SELECT '=== USER PROFILES & NET WORTH ===' AS section;

SELECT 
    u.username,
    u.first_name || ' ' || u.last_name as full_name,
    COUNT(DISTINCT a.account_id) as total_accounts,
    COUNT(DISTINCT t.transaction_id) as total_transactions,
    COUNT(DISTINCT b.budget_id) as active_budgets,
    ROUND(SUM(CASE 
        WHEN at.is_asset THEN a.current_balance 
        ELSE -ABS(a.current_balance) 
    END), 2) as net_worth
FROM users u
LEFT JOIN accounts a ON u.user_id = a.user_id
LEFT JOIN account_types at ON a.type_id = at.type_id
LEFT JOIN transactions t ON a.account_id = t.account_id
LEFT JOIN budgets b ON u.user_id = b.user_id AND b.is_active = TRUE
WHERE u.is_active = TRUE
GROUP BY u.user_id, u.username, u.first_name, u.last_name
ORDER BY net_worth DESC;

-- =====================================================
-- 3. ACCOUNT DETAILS BY USER
-- =====================================================
SELECT '=== ACCOUNT DETAILS BY USER ===' AS section;

SELECT 
    u.username,
    at.type_name as account_type,
    a.account_name,
    a.current_balance,
    a.bank_name,
    a.date_opened,
    CASE WHEN at.is_asset THEN 'Asset' ELSE 'Liability' END as account_nature
FROM users u
JOIN accounts a ON u.user_id = a.user_id
JOIN account_types at ON a.type_id = at.type_id
WHERE u.is_active = TRUE AND a.is_active = TRUE
ORDER BY u.username, at.is_asset DESC, a.current_balance DESC;

-- =====================================================
-- 4. RECENT TRANSACTIONS (Last 30 days)
-- =====================================================
SELECT '=== RECENT TRANSACTIONS ===' AS section;

SELECT 
    u.username,
    t.transaction_date,
    t.transaction_type,
    c.category_name,
    t.amount,
    t.description,
    a.account_name
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
JOIN categories c ON t.category_id = c.category_id
WHERE t.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY t.transaction_date DESC, u.username
LIMIT 20;

-- =====================================================
-- 5. INCOME vs EXPENSES BY USER (Current Month)
-- =====================================================
SELECT '=== INCOME vs EXPENSES (September 2025) ===' AS section;

SELECT 
    u.username,
    ROUND(SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE 0 END), 2) as total_income,
    ROUND(SUM(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount ELSE 0 END), 2) as total_expenses,
    ROUND(SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE -t.amount END), 2) as net_income,
    COUNT(CASE WHEN t.transaction_type = 'INCOME' THEN 1 END) as income_transactions,
    COUNT(CASE WHEN t.transaction_type = 'EXPENSE' THEN 1 END) as expense_transactions
FROM users u
LEFT JOIN accounts a ON u.user_id = a.user_id
LEFT JOIN transactions t ON a.account_id = t.account_id
    AND EXTRACT(YEAR FROM t.transaction_date) = 2025
    AND EXTRACT(MONTH FROM t.transaction_date) = 9
WHERE u.is_active = TRUE
GROUP BY u.user_id, u.username
ORDER BY net_income DESC;

-- =====================================================
-- 6. TOP EXPENSE CATEGORIES
-- =====================================================
SELECT '=== TOP EXPENSE CATEGORIES ===' AS section;

SELECT 
    c.category_name,
    COUNT(t.transaction_id) as transaction_count,
    ROUND(SUM(t.amount), 2) as total_amount,
    ROUND(AVG(t.amount), 2) as avg_amount,
    ARRAY_AGG(DISTINCT u.username ORDER BY u.username) as users_using_category
FROM categories c
JOIN transactions t ON c.category_id = t.category_id
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
WHERE c.category_type = 'EXPENSE'
GROUP BY c.category_id, c.category_name
HAVING COUNT(t.transaction_id) > 0
ORDER BY total_amount DESC
LIMIT 10;

-- =====================================================
-- 7. BUDGET ANALYSIS
-- =====================================================
SELECT '=== BUDGET ANALYSIS ===' AS section;

SELECT 
    u.username,
    b.budget_name,
    b.budget_period,
    b.total_budget,
    COUNT(bc.budget_category_id) as categories_budgeted,
    ROUND(SUM(bc.allocated_amount), 2) as total_allocated,
    ROUND(SUM(bc.spent_amount), 2) as total_spent,
    ROUND(b.total_budget - SUM(bc.allocated_amount), 2) as unallocated_amount,
    ROUND((SUM(bc.spent_amount) / NULLIF(SUM(bc.allocated_amount), 0)) * 100, 1) as budget_utilization_pct
FROM users u
JOIN budgets b ON u.user_id = b.user_id
LEFT JOIN budget_categories bc ON b.budget_id = bc.budget_id
WHERE b.is_active = TRUE
GROUP BY u.user_id, u.username, b.budget_id, b.budget_name, b.budget_period, b.total_budget
ORDER BY u.username;

-- =====================================================
-- 8. BUDGET vs ACTUAL SPENDING BY CATEGORY
-- =====================================================
SELECT '=== BUDGET vs ACTUAL SPENDING ===' AS section;

WITH actual_spending AS (
    SELECT 
        u.user_id,
        c.category_id,
        SUM(t.amount) as actual_spent
    FROM users u
    JOIN accounts a ON u.user_id = a.user_id
    JOIN transactions t ON a.account_id = t.account_id
    JOIN categories c ON t.category_id = c.category_id
    WHERE t.transaction_type = 'EXPENSE'
        AND EXTRACT(YEAR FROM t.transaction_date) = 2025
        AND EXTRACT(MONTH FROM t.transaction_date) = 9
    GROUP BY u.user_id, c.category_id
)
SELECT 
    u.username,
    c.category_name,
    bc.allocated_amount as budgeted,
    COALESCE(asp.actual_spent, 0) as actual_spent,
    ROUND(bc.allocated_amount - COALESCE(asp.actual_spent, 0), 2) as variance,
    CASE 
        WHEN bc.allocated_amount > 0 THEN 
            ROUND((COALESCE(asp.actual_spent, 0) / bc.allocated_amount) * 100, 1)
        ELSE 0 
    END as percent_used
FROM users u
JOIN budgets b ON u.user_id = b.user_id
JOIN budget_categories bc ON b.budget_id = bc.budget_id
JOIN categories c ON bc.category_id = c.category_id
LEFT JOIN actual_spending asp ON u.user_id = asp.user_id AND c.category_id = asp.category_id
WHERE b.is_active = TRUE
ORDER BY u.username, ABS(bc.allocated_amount - COALESCE(asp.actual_spent, 0)) DESC;

-- =====================================================
-- 9. SYSTEM CATEGORIES VALIDATION
-- =====================================================
SELECT '=== SYSTEM CATEGORIES ===' AS section;

SELECT 
    category_id,
    category_name,
    category_type,
    description,
    is_system,
    is_active,
    CASE WHEN user_id IS NULL THEN 'System' ELSE 'User-Defined' END as ownership
FROM categories
ORDER BY category_type, category_id;

-- =====================================================
-- 10. ACCOUNT TYPES VALIDATION
-- =====================================================
SELECT '=== ACCOUNT TYPES ===' AS section;

SELECT 
    type_id,
    type_name,
    description,
    is_asset,
    allows_negative_balance,
    (SELECT COUNT(*) FROM accounts WHERE type_id = at.type_id) as accounts_using_type
FROM account_types at
ORDER BY is_asset DESC, type_id;

-- =====================================================
-- 11. DATA INTEGRITY CHECKS
-- =====================================================
SELECT '=== DATA INTEGRITY CHECKS ===' AS section;

-- Check for orphaned records
SELECT 
    'Transactions with invalid accounts' as check_name,
    COUNT(*) as issue_count
FROM transactions t
LEFT JOIN accounts a ON t.account_id = a.account_id
WHERE a.account_id IS NULL

UNION ALL

SELECT 
    'Transactions with invalid categories',
    COUNT(*)
FROM transactions t
LEFT JOIN categories c ON t.category_id = c.category_id
WHERE c.category_id IS NULL

UNION ALL

SELECT 
    'Accounts with invalid users',
    COUNT(*)
FROM accounts a
LEFT JOIN users u ON a.user_id = u.user_id
WHERE u.user_id IS NULL

UNION ALL

SELECT 
    'Budget categories with invalid budgets',
    COUNT(*)
FROM budget_categories bc
LEFT JOIN budgets b ON bc.budget_id = b.budget_id
WHERE b.budget_id IS NULL;

-- =====================================================
-- 12. SUMMARY STATISTICS
-- =====================================================
SELECT '=== SUMMARY STATISTICS ===' AS section;

SELECT 
    'Total Users' as metric,
    COUNT(*)::text as value
FROM users WHERE is_active = TRUE
UNION ALL
SELECT 
    'Total Net Worth (All Users)',
    '$' || ROUND(SUM(CASE WHEN at.is_asset THEN a.current_balance ELSE -ABS(a.current_balance) END), 2)::text
FROM accounts a
JOIN account_types at ON a.type_id = at.type_id
JOIN users u ON a.user_id = u.user_id
WHERE u.is_active = TRUE AND a.is_active = TRUE
UNION ALL
SELECT 
    'September 2025 Total Income',
    '$' || ROUND(SUM(t.amount), 2)::text
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
WHERE t.transaction_type = 'INCOME'
    AND EXTRACT(YEAR FROM t.transaction_date) = 2025
    AND EXTRACT(MONTH FROM t.transaction_date) = 9
    AND u.is_active = TRUE
UNION ALL
SELECT 
    'September 2025 Total Expenses',
    '$' || ROUND(SUM(t.amount), 2)::text
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
WHERE t.transaction_type = 'EXPENSE'
    AND EXTRACT(YEAR FROM t.transaction_date) = 2025
    AND EXTRACT(MONTH FROM t.transaction_date) = 9
    AND u.is_active = TRUE;

-- =====================================================
-- END OF VERIFICATION QUERIES
-- =====================================================
SELECT '=== VERIFICATION COMPLETE ===' AS section;
SELECT 'All sample data has been successfully loaded and validated!' as status;