-- Simple Trigger and Balance Verification
SET search_path TO finance, public;

-- 1. Count total triggers installed
SELECT 
    'TRIGGER COUNT' as check_type,
    COUNT(*) as total_triggers,
    CASE 
        WHEN COUNT(*) >= 15 THEN '✅ COMPLETE SYSTEM'
        WHEN COUNT(*) >= 3 THEN '⚠️ PARTIAL SYSTEM' 
        ELSE '❌ MISSING TRIGGERS'
    END as status
FROM pg_trigger t
JOIN pg_class c ON t.tgrelid = c.oid
JOIN pg_namespace n ON c.relnamespace = n.oid
WHERE n.nspname = 'finance' AND NOT t.tgisinternal;

-- 2. Check balance accuracy
SELECT 
    'BALANCE CHECK' as check_type,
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
    ) THEN 1 ELSE 0 END) as balance_issues,
    CASE 
        WHEN SUM(CASE WHEN a.current_balance != (a.opening_balance + COALESCE(
            (SELECT SUM(CASE 
                WHEN t.transaction_type = 'INCOME' THEN t.amount 
                WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
            END)
            FROM transactions t 
            WHERE t.account_id = a.account_id), 0)
        ) THEN 1 ELSE 0 END) = 0 THEN '✅ ALL CORRECT'
        ELSE '❌ ISSUES FOUND'
    END as status
FROM accounts a;

-- 3. Show system status summary
SELECT 
    'SYSTEM STATUS' as check_type,
    CASE 
        WHEN (SELECT COUNT(*) FROM pg_trigger t
              JOIN pg_class c ON t.tgrelid = c.oid
              JOIN pg_namespace n ON c.relnamespace = n.oid
              WHERE n.nspname = 'finance' AND NOT t.tgisinternal) >= 15
         AND (SELECT SUM(CASE WHEN a.current_balance != (a.opening_balance + COALESCE(
                (SELECT SUM(CASE 
                    WHEN t.transaction_type = 'INCOME' THEN t.amount 
                    WHEN t.transaction_type = 'EXPENSE' THEN -t.amount 
                END)
                FROM transactions t 
                WHERE t.account_id = a.account_id), 0)
            ) THEN 1 ELSE 0 END) FROM accounts a) = 0
        THEN '🎉 FULLY OPERATIONAL - Ready for production!'
        ELSE '⚠️ Needs attention'
    END as overall_status;