-- Quick fix for balance function
CREATE OR REPLACE FUNCTION finance.refresh_account_balance(p_account_id INTEGER) 
RETURNS VOID AS $$
BEGIN
    UPDATE finance.accounts 
    SET current_balance = (
        COALESCE(opening_balance, 0) + 
        COALESCE((SELECT SUM(amount) FROM finance.transactions WHERE account_id = p_account_id AND transaction_type = 'INCOME'), 0) - 
        COALESCE((SELECT SUM(amount) FROM finance.transactions WHERE account_id = p_account_id AND transaction_type = 'EXPENSE'), 0)
    )
    WHERE account_id = p_account_id;
END;
$$ LANGUAGE plpgsql;

-- Quick fix for budget function
CREATE OR REPLACE FUNCTION finance.update_budget_spent_amounts(
    p_user_id INTEGER, 
    p_category_id INTEGER, 
    p_transaction_date DATE
)
RETURNS VOID AS $$
BEGIN
    -- Stub function for now
    NULL;
END;
$$ LANGUAGE plpgsql;