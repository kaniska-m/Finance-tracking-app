-- Simple Balance Fix - Update Only the 5 Problem Accounts
SET search_path TO finance, public;

-- Show the 5 accounts that need fixing
SELECT 
    'ACCOUNTS TO FIX' as status,
    u.username,
    a.account_name,
    a.current_balance as wrong_balance,
    (a.opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = a.account_id), 0)
    ) as correct_balance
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
ORDER BY u.username;

-- Fix the balances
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

-- Verify the fix worked
SELECT 
    'FINAL CHECK' as status,
    COUNT(*) as total_accounts,
    SUM(CASE WHEN current_balance = (opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = accounts.account_id), 0)
    ) THEN 1 ELSE 0 END) as correct_balances,
    CASE 
        WHEN SUM(CASE WHEN current_balance != (opening_balance + COALESCE(
            (SELECT SUM(CASE 
                WHEN t.transaction_type = 'INCOME' THEN t.amount 
                WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
            END)
            FROM transactions t 
            WHERE t.account_id = accounts.account_id), 0)
        ) THEN 1 ELSE 0 END) = 0 THEN '🎉 ALL FIXED!'
        ELSE '❌ Still have issues'
    END as final_status
FROM accounts;