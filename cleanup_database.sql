-- =====================================================
-- Database Cleanup Script
-- Remove sample/demo data, keep system data and real users
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- 1. IDENTIFY AND REMOVE DEMO USERS
-- =====================================================

-- Remove demo users and their cascading data
-- This will automatically remove their accounts, transactions, budgets due to CASCADE
DELETE FROM finance.users 
WHERE username IN (
    'john_doe', 'sarah_smith', 'mike_johnson', 
    'emily_brown', 'alex_wilson'
);

-- =====================================================
-- 2. CLEAN UP ORPHANED DATA (IF ANY)
-- =====================================================

-- Remove any accounts not belonging to active users
DELETE FROM finance.accounts 
WHERE user_id NOT IN (SELECT user_id FROM finance.users);

-- Remove any budgets not belonging to active users
DELETE FROM finance.budgets 
WHERE user_id NOT IN (SELECT user_id FROM finance.users);

-- Remove any user-specific categories not belonging to active users
DELETE FROM finance.categories 
WHERE user_id IS NOT NULL 
AND user_id NOT IN (SELECT user_id FROM finance.users);

-- =====================================================
-- 3. VERIFY WHAT REMAINS
-- =====================================================

-- Show remaining data summary
SELECT 
    'users' as table_name, 
    COUNT(*) as count,
    STRING_AGG(username, ', ') as usernames
FROM finance.users
WHERE is_active = true

UNION ALL

SELECT 
    'account_types' as table_name, 
    COUNT(*) as count,
    STRING_AGG(type_name, ', ') as names
FROM finance.account_types
WHERE is_active = true

UNION ALL

SELECT 
    'system_categories' as table_name, 
    COUNT(*) as count,
    STRING_AGG(category_name, ', ') as names
FROM finance.categories
WHERE is_system = true AND is_active = true

UNION ALL

SELECT 
    'user_accounts' as table_name, 
    COUNT(*) as count,
    'user-specific' as names
FROM finance.accounts

UNION ALL

SELECT 
    'user_budgets' as table_name, 
    COUNT(*) as count,
    'user-specific' as names  
FROM finance.budgets

UNION ALL

SELECT 
    'transactions' as table_name, 
    COUNT(*) as count,
    'user-specific' as names
FROM finance.transactions;

-- =====================================================
-- 4. SHOW USER-SPECIFIC DATA SUMMARY
-- =====================================================

SELECT 
    u.username,
    u.email,
    COUNT(DISTINCT a.account_id) as accounts,
    COUNT(DISTINCT b.budget_id) as budgets,
    COUNT(DISTINCT t.transaction_id) as transactions,
    COALESCE(SUM(a.current_balance), 0) as total_balance
FROM finance.users u
LEFT JOIN finance.accounts a ON u.user_id = a.user_id
LEFT JOIN finance.budgets b ON u.user_id = b.user_id  
LEFT JOIN finance.transactions t ON a.account_id = t.account_id
WHERE u.is_active = true
GROUP BY u.user_id, u.username, u.email
ORDER BY u.username;