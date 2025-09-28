-- Function to get account details for transfers (bypasses RLS)
CREATE OR REPLACE FUNCTION finance.get_account_for_transfer(p_account_id INTEGER)
RETURNS TABLE (
    account_id INTEGER,
    account_name VARCHAR(255),
    user_id INTEGER,
    current_balance finance.money_amount,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    email VARCHAR(255)
) 
SECURITY DEFINER
LANGUAGE plpgsql AS $$
BEGIN
    RETURN QUERY
    SELECT 
        a.account_id,
        a.account_name,
        a.user_id,
        a.current_balance,
        u.first_name,
        u.last_name,
        u.email
    FROM finance.accounts a
    JOIN finance.users u ON a.user_id = u.user_id
    WHERE a.account_id = p_account_id AND a.is_active = true;
END;
$$;