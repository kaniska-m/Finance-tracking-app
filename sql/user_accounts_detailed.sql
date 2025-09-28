-- =====================================================
-- User Accounts Breakdown - Personal Finance Tracker
-- =====================================================
-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- ACCOUNTS BY USER WITH FULL DETAILS
-- =====================================================

SELECT 
    u.username,
    u.first_name || ' ' || u.last_name as full_name,
    at.type_name as account_type,
    a.account_name,
    a.bank_name,
    a.current_balance,
    a.opening_balance,
    a.date_opened,
    CASE WHEN at.is_asset THEN 'Asset' ELSE 'Liability' END as account_nature,
    CASE WHEN at.allows_negative_balance THEN 'Yes' ELSE 'No' END as allows_negative,
    -- Count of transactions for this account
    (SELECT COUNT(*) FROM transactions t WHERE t.account_id = a.account_id) as transaction_count,
    -- Most recent transaction date
    (SELECT MAX(transaction_date) FROM transactions t WHERE t.account_id = a.account_id) as last_transaction
FROM users u
JOIN accounts a ON u.user_id = a.user_id
JOIN account_types at ON a.type_id = at.type_id
WHERE u.is_active = TRUE AND a.is_active = TRUE
ORDER BY u.username, at.is_asset DESC, a.current_balance DESC;