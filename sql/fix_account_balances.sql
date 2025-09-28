-- Fix Account Balance Mismatches
-- This script recalculates and updates current_balance for all accounts
SET search_path TO finance, public;

-- Step 1: Show current balance issues (before fix)
SELECT 
    'BEFORE FIX - Balance Issues' as status,
    u.username,
    a.account_name,
    a.current_balance as stored_balance,
    (a.opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = a.account_id), 0)
    ) as calculated_balance,
    (a.opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = a.account_id), 0)
    ) - a.current_balance as difference
FROM users u
JOIN accounts a ON u.user_id = a.user_id
WHERE a.current_balance != (a.opening_balance + COALESCE(
    (SELECT SUM(CASE 
        WHEN t.transaction_type = 'INCOME' THEN t.amount 
        WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
    END)
    FROM transactions t 
    WHERE t.account_id = a.account_id), 0)
)
ORDER BY u.username, a.account_name;

-- Step 2: Update all account balances to correct values
UPDATE accounts 
SET current_balance = (
    opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = accounts.account_id), 0)
)
WHERE current_balance != (
    opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = accounts.account_id), 0)
);

-- Step 3: Show results after fix
SELECT 
    'AFTER FIX - All Balances Corrected' as status,
    COUNT(*) as total_accounts,
    SUM(CASE WHEN current_balance = (opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = accounts.account_id), 0)
    ) THEN 1 ELSE 0 END) as accounts_with_correct_balance,
    SUM(CASE WHEN current_balance != (opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = accounts.account_id), 0)
    ) THEN 1 ELSE 0 END) as accounts_with_issues
FROM accounts;

-- Step 4: Show updated account summary
SELECT 
    u.username,
    a.account_name,
    at.type_name,
    a.opening_balance,
    a.current_balance,
    (a.current_balance - a.opening_balance) as net_change,
    '✅ FIXED' as status
FROM users u
JOIN accounts a ON u.user_id = a.user_id
JOIN account_types at ON a.account_type_id = at.account_type_id
ORDER BY u.username, a.account_name;