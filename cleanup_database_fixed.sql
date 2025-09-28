-- =====================================================
-- Database Cleanup Script - Correct Order for Foreign Keys
-- =====================================================

SET search_path TO finance, public;

-- First, let's see what demo users exist
SELECT user_id, username, email FROM finance.users 
WHERE username IN ('john_doe', 'sarah_smith', 'mike_johnson', 'emily_brown', 'alex_wilson');

-- Step 1: Delete transactions first (they reference accounts)
DELETE FROM finance.transactions 
WHERE account_id IN (
    SELECT account_id FROM finance.accounts 
    WHERE user_id IN (
        SELECT user_id FROM finance.users 
        WHERE username IN ('john_doe', 'sarah_smith', 'mike_johnson', 'emily_brown', 'alex_wilson')
    )
);

-- Step 2: Delete budget_categories (they reference budgets)
DELETE FROM finance.budget_categories 
WHERE budget_id IN (
    SELECT budget_id FROM finance.budgets 
    WHERE user_id IN (
        SELECT user_id FROM finance.users 
        WHERE username IN ('john_doe', 'sarah_smith', 'mike_johnson', 'emily_brown', 'alex_wilson')
    )
);

-- Step 3: Delete budgets (they reference users)
DELETE FROM finance.budgets 
WHERE user_id IN (
    SELECT user_id FROM finance.users 
    WHERE username IN ('john_doe', 'sarah_smith', 'mike_johnson', 'emily_brown', 'alex_wilson')
);

-- Step 4: Delete accounts (they reference users)
DELETE FROM finance.accounts 
WHERE user_id IN (
    SELECT user_id FROM finance.users 
    WHERE username IN ('john_doe', 'sarah_smith', 'mike_johnson', 'emily_brown', 'alex_wilson')
);

-- Step 5: Delete user-specific categories (they reference users)
DELETE FROM finance.categories 
WHERE user_id IN (
    SELECT user_id FROM finance.users 
    WHERE username IN ('john_doe', 'sarah_smith', 'mike_johnson', 'emily_brown', 'alex_wilson')
);

-- Step 6: Finally delete the demo users
DELETE FROM finance.users 
WHERE username IN ('john_doe', 'sarah_smith', 'mike_johnson', 'emily_brown', 'alex_wilson');

-- Verify cleanup results
SELECT 
    'users' as table_name, 
    COUNT(*) as count,
    STRING_AGG(username, ', ') as remaining_users
FROM finance.users
WHERE is_active = true
UNION ALL
SELECT 'accounts', COUNT(*), 'user-specific' 
FROM finance.accounts
UNION ALL
SELECT 'budgets', COUNT(*), 'user-specific'
FROM finance.budgets
UNION ALL
SELECT 'transactions', COUNT(*), 'user-specific'
FROM finance.transactions
UNION ALL
SELECT 'account_types', COUNT(*), STRING_AGG(type_name, ', ')
FROM finance.account_types
UNION ALL
SELECT 'system_categories', COUNT(*), 'system data preserved'
FROM finance.categories WHERE is_system = true;