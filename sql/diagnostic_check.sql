-- Detailed Diagnostic - Find the Issue
SET search_path TO finance, public;

-- 1. Check trigger count specifically
SELECT 
    'Current trigger count' as info,
    COUNT(*) as trigger_count
FROM pg_trigger t
JOIN pg_class c ON t.tgrelid = c.oid
JOIN pg_namespace n ON c.relnamespace = n.oid
WHERE n.nspname = 'finance' AND NOT t.tgisinternal;

-- 2. List all triggers by name
SELECT 
    c.relname as table_name,
    t.tgname as trigger_name
FROM pg_trigger t
JOIN pg_class c ON t.tgrelid = c.oid
JOIN pg_namespace n ON c.relnamespace = n.oid
WHERE n.nspname = 'finance' AND NOT t.tgisinternal
ORDER BY c.relname, t.tgname;

-- 3. Check which accounts still have balance issues
SELECT 
    u.username,
    a.account_name,
    a.current_balance as stored,
    (a.opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = a.account_id), 0)
    ) as calculated,
    'MISMATCH' as issue
FROM users u
JOIN accounts a ON u.user_id = a.user_id
WHERE a.current_balance != (a.opening_balance + COALESCE(
    (SELECT SUM(CASE 
        WHEN t.transaction_type = 'INCOME' THEN t.amount 
        WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
    END)
    FROM transactions t 
    WHERE t.account_id = a.account_id), 0)
);

-- 4. Summary count
SELECT 
    'Balance Summary' as info,
    COUNT(*) as total_accounts,
    SUM(CASE WHEN a.current_balance = (a.opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = a.account_id), 0)
    ) THEN 1 ELSE 0 END) as correct_balances,
    SUM(CASE WHEN a.current_balance != (a.opening_balance + COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
        END)
        FROM transactions t 
        WHERE t.account_id = a.account_id), 0)
    ) THEN 1 ELSE 0 END) as problem_accounts
FROM accounts a;