-- Check if triggers are installed and working
SET search_path TO finance, public;

-- 1. List all triggers in the database
SELECT 
    n.nspname as schema_name,
    c.relname as table_name,
    t.tgname as trigger_name,
    'Trigger for ' || c.relname || ' table' as description,
    CASE 
        WHEN t.tgtype & 2 = 2 THEN 'BEFORE'
        WHEN t.tgtype & 4 = 4 THEN 'AFTER'
        ELSE 'INSTEAD OF'
    END as trigger_timing,
    CASE 
        WHEN t.tgtype & 4 = 4 THEN 'INSERT'
        WHEN t.tgtype & 8 = 8 THEN 'DELETE'  
        WHEN t.tgtype & 16 = 16 THEN 'UPDATE'
        ELSE 'MULTIPLE'
    END as trigger_event
FROM pg_trigger t
JOIN pg_class c ON t.tgrelid = c.oid
JOIN pg_namespace n ON c.relnamespace = n.oid
WHERE n.nspname = 'finance'
  AND NOT t.tgisinternal  -- Exclude internal system triggers
ORDER BY c.relname, t.tgname;

-- 2. Test trigger functionality - Check current balance
SELECT 
    u.username,
    a.account_name,
    a.current_balance as current_balance,
    COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
            ELSE 0 
        END) + a.opening_balance
        FROM transactions t 
        WHERE t.account_id = a.account_id), 
        a.opening_balance
    ) as calculated_balance,
    -- Check if trigger-maintained balance matches calculated balance
    CASE 
        WHEN a.current_balance = COALESCE(
            (SELECT SUM(CASE 
                WHEN t.transaction_type = 'INCOME' THEN t.amount 
                WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
                ELSE 0 
            END) + a.opening_balance
            FROM transactions t 
            WHERE t.account_id = a.account_id), 
            a.opening_balance
        ) THEN '✅ CORRECT'
        ELSE '❌ MISMATCH'
    END as balance_status
FROM users u
JOIN accounts a ON u.user_id = a.user_id
ORDER BY u.username, a.account_name;

-- 3. Show summary of trigger functionality test
SELECT 
    'Trigger Status Check Complete' as status,
    COUNT(*) as total_accounts_tested,
    SUM(CASE WHEN a.current_balance = COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
            ELSE 0 
        END) + a.opening_balance
        FROM transactions t 
        WHERE t.account_id = a.account_id), 
        a.opening_balance
    ) THEN 1 ELSE 0 END) as accounts_with_correct_balance,
    SUM(CASE WHEN a.current_balance != COALESCE(
        (SELECT SUM(CASE 
            WHEN t.transaction_type = 'INCOME' THEN t.amount 
            WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
            ELSE 0 
        END) + a.opening_balance
        FROM transactions t 
        WHERE t.account_id = a.account_id), 
        a.opening_balance
    ) THEN 1 ELSE 0 END) as accounts_with_balance_issues
FROM users u
JOIN accounts a ON u.user_id = a.user_id;