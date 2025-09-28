-- =====================================================
-- DATA VALIDATION AND INTEGRITY CHECK QUERIES
-- Personal Finance Tracker Database
-- =====================================================
-- These queries help you validate data integrity,
-- business rules, and identify potential data issues
-- =====================================================

-- Set search path
SET search_path TO finance, public;

\echo '================================================='
\echo 'DATA VALIDATION AND INTEGRITY CHECKS'
\echo '================================================='

-- =====================================================
-- SECTION 1: REFERENTIAL INTEGRITY CHECKS
-- =====================================================

\echo ''
\echo '=== SECTION 1: REFERENTIAL INTEGRITY CHECKS ==='

-- 1.1 Check for orphaned accounts (accounts without valid users)
\echo ''
\echo '--- Orphaned Accounts Check ---'
SELECT 
    'ORPHANED ACCOUNTS' as check_type,
    COUNT(*) as issue_count,
    'Accounts without valid users' as description
FROM accounts a
LEFT JOIN users u ON a.user_id = u.user_id
WHERE u.user_id IS NULL
HAVING COUNT(*) > 0

UNION ALL

-- 1.2 Check for orphaned transactions (transactions without valid accounts)
SELECT 
    'ORPHANED TRANSACTIONS' as check_type,
    COUNT(*) as issue_count,
    'Transactions without valid accounts' as description
FROM transactions t
LEFT JOIN accounts a ON t.account_id = a.account_id
WHERE a.account_id IS NULL
HAVING COUNT(*) > 0

UNION ALL

-- 1.3 Check for orphaned transactions (transactions without valid categories)
SELECT 
    'INVALID CATEGORIES' as check_type,
    COUNT(*) as issue_count,
    'Transactions without valid categories' as description
FROM transactions t
LEFT JOIN categories c ON t.category_id = c.category_id
WHERE c.category_id IS NULL
HAVING COUNT(*) > 0

UNION ALL

-- 1.4 Check for orphaned budget categories
SELECT 
    'ORPHANED BUDGET CATEGORIES' as check_type,
    COUNT(*) as issue_count,
    'Budget categories without valid budgets' as description
FROM budget_categories bc
LEFT JOIN budgets b ON bc.budget_id = b.budget_id
WHERE b.budget_id IS NULL
HAVING COUNT(*) > 0

UNION ALL

-- 1.5 Check for orphaned transfers
SELECT 
    'INVALID TRANSFER ACCOUNTS' as check_type,
    COUNT(*) as issue_count,
    'Transfers with invalid account references' as description
FROM transfers t
WHERE NOT EXISTS (SELECT 1 FROM accounts WHERE account_id = t.from_account_id)
   OR NOT EXISTS (SELECT 1 FROM accounts WHERE account_id = t.to_account_id)
HAVING COUNT(*) > 0;

-- =====================================================
-- SECTION 2: BUSINESS RULE VALIDATION
-- =====================================================

\echo ''
\echo '=== SECTION 2: BUSINESS RULE VALIDATION ==='

-- 2.1 Check for negative balances in accounts that don't allow them
\echo ''
\echo '--- Negative Balance Violations ---'
SELECT 
    a.account_id,
    a.account_name,
    a.current_balance,
    at.type_name,
    at.allows_negative_balance,
    u.username
FROM accounts a
JOIN account_types at ON a.type_id = at.type_id
JOIN users u ON a.user_id = u.user_id
WHERE a.current_balance < 0 
AND at.allows_negative_balance = FALSE
ORDER BY a.current_balance;

-- 2.2 Check for transactions with invalid amounts (zero or negative)
\echo ''
\echo '--- Invalid Transaction Amounts ---'
SELECT 
    t.transaction_id,
    t.amount,
    t.description,
    t.transaction_date,
    a.account_name,
    u.username
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
WHERE t.amount <= 0
ORDER BY t.transaction_date DESC;

-- 2.3 Check for future-dated transactions (beyond allowed range)
\echo ''
\echo '--- Future-Dated Transactions ---'
SELECT 
    t.transaction_id,
    t.transaction_date,
    t.amount,
    t.description,
    CURRENT_DATE as today,
    t.transaction_date - CURRENT_DATE as days_in_future
FROM transactions t
WHERE t.transaction_date > CURRENT_DATE + INTERVAL '1 day'
ORDER BY t.transaction_date DESC;

-- 2.4 Check for transfers between the same account
\echo ''
\echo '--- Invalid Transfers (Same Account) ---'
SELECT 
    transfer_id,
    from_account_id,
    to_account_id,
    amount,
    description,
    transfer_date
FROM transfers
WHERE from_account_id = to_account_id;

-- 2.5 Check for budget periods that overlap for the same user
\echo ''
\echo '--- Overlapping Budget Periods ---'
SELECT DISTINCT
    b1.budget_id as budget_1_id,
    b1.budget_name as budget_1_name,
    b1.start_date as budget_1_start,
    b1.end_date as budget_1_end,
    b2.budget_id as budget_2_id,
    b2.budget_name as budget_2_name,
    b2.start_date as budget_2_start,
    b2.end_date as budget_2_end,
    u.username
FROM budgets b1
JOIN budgets b2 ON b1.user_id = b2.user_id AND b1.budget_id < b2.budget_id
JOIN users u ON b1.user_id = u.user_id
WHERE b1.is_active = TRUE 
AND b2.is_active = TRUE
AND (
    (b1.start_date <= b2.end_date AND b1.end_date >= b2.start_date)
);

-- =====================================================
-- SECTION 3: DATA CONSISTENCY CHECKS
-- =====================================================

\echo ''
\echo '=== SECTION 3: DATA CONSISTENCY CHECKS ==='

-- 3.1 Account balance consistency check
\echo ''
\echo '--- Account Balance Consistency ---'
SELECT 
    a.account_id,
    a.account_name,
    a.current_balance as stored_balance,
    (a.opening_balance + 
     COALESCE(income.total, 0) - 
     COALESCE(expenses.total, 0) +
     COALESCE(transfers_in.total, 0) -
     COALESCE(transfers_out.total, 0) -
     COALESCE(transfer_fees.total, 0)
    ) as calculated_balance,
    ABS(a.current_balance - (a.opening_balance + 
                            COALESCE(income.total, 0) - 
                            COALESCE(expenses.total, 0) +
                            COALESCE(transfers_in.total, 0) -
                            COALESCE(transfers_out.total, 0) -
                            COALESCE(transfer_fees.total, 0)
                           )) as difference,
    u.username
FROM accounts a
JOIN users u ON a.user_id = u.user_id
LEFT JOIN (
    SELECT account_id, SUM(amount) as total
    FROM transactions 
    WHERE transaction_type = 'INCOME'
    GROUP BY account_id
) income ON a.account_id = income.account_id
LEFT JOIN (
    SELECT account_id, SUM(amount) as total
    FROM transactions 
    WHERE transaction_type = 'EXPENSE'
    GROUP BY account_id
) expenses ON a.account_id = expenses.account_id
LEFT JOIN (
    SELECT to_account_id as account_id, SUM(amount) as total
    FROM transfers
    GROUP BY to_account_id
) transfers_in ON a.account_id = transfers_in.account_id
LEFT JOIN (
    SELECT from_account_id as account_id, SUM(amount) as total
    FROM transfers
    GROUP BY from_account_id
) transfers_out ON a.account_id = transfers_out.account_id
LEFT JOIN (
    SELECT from_account_id as account_id, SUM(fee_amount) as total
    FROM transfers
    WHERE fee_amount > 0
    GROUP BY from_account_id
) transfer_fees ON a.account_id = transfer_fees.account_id
WHERE ABS(a.current_balance - (a.opening_balance + 
                              COALESCE(income.total, 0) - 
                              COALESCE(expenses.total, 0) +
                              COALESCE(transfers_in.total, 0) -
                              COALESCE(transfers_out.total, 0) -
                              COALESCE(transfer_fees.total, 0)
                             )) > 0.01
ORDER BY difference DESC;

-- 3.2 Budget category spent amount consistency
\echo ''
\echo '--- Budget Category Spent Amount Consistency ---'
SELECT 
    bc.budget_category_id,
    b.budget_name,
    c.category_name,
    bc.allocated_amount,
    bc.spent_amount as stored_spent,
    COALESCE(calculated.actual_spent, 0) as calculated_spent,
    ABS(bc.spent_amount - COALESCE(calculated.actual_spent, 0)) as difference,
    u.username
FROM budget_categories bc
JOIN budgets b ON bc.budget_id = b.budget_id
JOIN categories c ON bc.category_id = c.category_id
JOIN users u ON b.user_id = u.user_id
LEFT JOIN (
    SELECT 
        bc_inner.budget_category_id,
        SUM(t.amount) as actual_spent
    FROM budget_categories bc_inner
    JOIN budgets b_inner ON bc_inner.budget_id = b_inner.budget_id
    JOIN transactions t ON t.category_id = bc_inner.category_id
    JOIN accounts a ON t.account_id = a.account_id
    WHERE a.user_id = b_inner.user_id
    AND t.transaction_type = 'EXPENSE'
    AND t.transaction_date >= b_inner.start_date
    AND t.transaction_date <= b_inner.end_date
    GROUP BY bc_inner.budget_category_id
) calculated ON bc.budget_category_id = calculated.budget_category_id
WHERE ABS(bc.spent_amount - COALESCE(calculated.actual_spent, 0)) > 0.01
ORDER BY difference DESC;

-- =====================================================
-- SECTION 4: DATA QUALITY CHECKS
-- =====================================================

\echo ''
\echo '=== SECTION 4: DATA QUALITY CHECKS ==='

-- 4.1 Check for duplicate usernames or emails
\echo ''
\echo '--- Duplicate User Credentials ---'
SELECT 'DUPLICATE USERNAMES' as issue_type, username as value, COUNT(*) as count
FROM users
GROUP BY username
HAVING COUNT(*) > 1

UNION ALL

SELECT 'DUPLICATE EMAILS' as issue_type, email as value, COUNT(*) as count
FROM users  
GROUP BY email
HAVING COUNT(*) > 1;

-- 4.2 Check for accounts with same name for same user
\echo ''
\echo '--- Duplicate Account Names ---'
SELECT 
    u.username,
    a.account_name,
    COUNT(*) as duplicate_count
FROM accounts a
JOIN users u ON a.user_id = u.user_id
GROUP BY u.username, a.account_name
HAVING COUNT(*) > 1;

-- 4.3 Check for suspicious transaction patterns
\echo ''
\echo '--- Suspicious Transaction Patterns ---'

-- Very large transactions (outliers)
SELECT 
    'LARGE TRANSACTION' as pattern_type,
    t.transaction_id,
    t.amount,
    t.description,
    t.transaction_date,
    a.account_name,
    u.username
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
WHERE t.amount > (
    SELECT AVG(amount) + (3 * STDDEV(amount))
    FROM transactions
    WHERE transaction_type = t.transaction_type
)
ORDER BY t.amount DESC
LIMIT 10;

-- 4.4 Check for inactive accounts with recent transactions
\echo ''
\echo '--- Transactions on Inactive Accounts ---'
SELECT 
    t.transaction_id,
    t.transaction_date,
    t.amount,
    t.description,
    a.account_name,
    a.is_active,
    u.username
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
WHERE a.is_active = FALSE
AND t.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY t.transaction_date DESC;

-- =====================================================
-- SECTION 5: CONSTRAINT VIOLATION CHECKS
-- =====================================================

\echo ''
\echo '=== SECTION 5: CONSTRAINT VIOLATION CHECKS ==='

-- 5.1 Check for invalid email formats (basic check)
\echo ''
\echo '--- Invalid Email Formats ---'
SELECT 
    user_id,
    username,
    email
FROM users
WHERE email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
ORDER BY user_id;

-- 5.2 Check for invalid usernames (should only contain alphanumeric and underscore)
\echo ''
\echo '--- Invalid Username Formats ---'
SELECT 
    user_id,
    username,
    email
FROM users
WHERE username !~ '^[a-zA-Z0-9_]{3,}$'
ORDER BY user_id;

-- 5.3 Check for accounts opened in the future
\echo ''
\echo '--- Future Account Opening Dates ---'
SELECT 
    account_id,
    account_name,
    date_opened,
    CURRENT_DATE as today,
    date_opened - CURRENT_DATE as days_in_future,
    u.username
FROM accounts a
JOIN users u ON a.user_id = u.user_id
WHERE date_opened > CURRENT_DATE;

-- =====================================================
-- SECTION 6: SUMMARY REPORT
-- =====================================================

\echo ''
\echo '=== SECTION 6: DATA VALIDATION SUMMARY ==='

-- Create a summary of all validation results
WITH validation_summary AS (
    -- Count orphaned records
    SELECT 'Orphaned Accounts' as check_name,
           (SELECT COUNT(*) FROM accounts a LEFT JOIN users u ON a.user_id = u.user_id WHERE u.user_id IS NULL) as issue_count
    UNION ALL
    SELECT 'Orphaned Transactions',
           (SELECT COUNT(*) FROM transactions t LEFT JOIN accounts a ON t.account_id = a.account_id WHERE a.account_id IS NULL)
    UNION ALL
    SELECT 'Invalid Categories',
           (SELECT COUNT(*) FROM transactions t LEFT JOIN categories c ON t.category_id = c.category_id WHERE c.category_id IS NULL)
    UNION ALL
    -- Count business rule violations
    SELECT 'Negative Balance Violations',
           (SELECT COUNT(*) FROM accounts a JOIN account_types at ON a.type_id = at.type_id 
            WHERE a.current_balance < 0 AND at.allows_negative_balance = FALSE)
    UNION ALL
    SELECT 'Invalid Transaction Amounts',
           (SELECT COUNT(*) FROM transactions WHERE amount <= 0)
    UNION ALL
    SELECT 'Future Transactions',
           (SELECT COUNT(*) FROM transactions WHERE transaction_date > CURRENT_DATE + INTERVAL '1 day')
    UNION ALL
    SELECT 'Same-Account Transfers',
           (SELECT COUNT(*) FROM transfers WHERE from_account_id = to_account_id)
    UNION ALL
    -- Count data quality issues
    SELECT 'Duplicate Usernames',
           (SELECT COUNT(*) - COUNT(DISTINCT username) FROM users)
    UNION ALL
    SELECT 'Duplicate Emails',
           (SELECT COUNT(*) - COUNT(DISTINCT email) FROM users)
    UNION ALL
    SELECT 'Balance Inconsistencies',
           (SELECT COUNT(*) FROM accounts a
            WHERE ABS(a.current_balance - calculate_account_balance(a.account_id)) > 0.01)
)
SELECT 
    check_name,
    issue_count,
    CASE 
        WHEN issue_count = 0 THEN '✅ PASS'
        WHEN issue_count < 5 THEN '⚠️ WARNING'
        ELSE '❌ CRITICAL'
    END as status
FROM validation_summary
ORDER BY 
    CASE 
        WHEN issue_count = 0 THEN 3
        WHEN issue_count < 5 THEN 2
        ELSE 1
    END,
    check_name;

\echo ''
\echo '================================================='
\echo 'DATA VALIDATION COMPLETE'
\echo ''
\echo 'LEGEND:'
\echo '✅ PASS - No issues found'
\echo '⚠️ WARNING - Minor issues found (< 5)'  
\echo '❌ CRITICAL - Major issues found (>= 5)'
\echo ''
\echo 'ACTION ITEMS:'
\echo '• Fix any CRITICAL issues immediately'
\echo '• Investigate WARNING issues'
\echo '• Document any acceptable exceptions'
\echo '• Re-run validation after fixes'
\echo '================================================='