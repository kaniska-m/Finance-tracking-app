-- =====================================================
-- Missing Balance Functions for Transaction Triggers
-- =====================================================
-- This script creates the missing balance functions needed by triggers
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- Function to refresh account balance based on transactions
CREATE OR REPLACE FUNCTION refresh_account_balance(p_account_id INTEGER)
RETURNS VOID AS $$
DECLARE
    v_total_income DECIMAL(15,2) := 0;
    v_total_expenses DECIMAL(15,2) := 0;
    v_opening_balance DECIMAL(15,2);
    v_new_balance DECIMAL(15,2);
BEGIN
    -- Get opening balance
    SELECT opening_balance INTO v_opening_balance
    FROM accounts 
    WHERE account_id = p_account_id;
    
    IF v_opening_balance IS NULL THEN
        RAISE EXCEPTION 'Account not found: %', p_account_id;
    END IF;
    
    -- Calculate total income
    SELECT COALESCE(SUM(amount), 0) INTO v_total_income
    FROM transactions 
    WHERE account_id = p_account_id 
    AND transaction_type = 'INCOME';
    
    -- Calculate total expenses  
    SELECT COALESCE(SUM(amount), 0) INTO v_total_expenses
    FROM transactions 
    WHERE account_id = p_account_id 
    AND transaction_type = 'EXPENSE';
    
    -- Calculate new balance
    v_new_balance := v_opening_balance + v_total_income - v_total_expenses;
    
    -- Update account balance
    UPDATE accounts 
    SET current_balance = v_new_balance
    WHERE account_id = p_account_id;
    
    -- Log the balance update
    RAISE NOTICE 'Account % balance updated: Opening=%, Income=%, Expenses=%, New Balance=%', 
        p_account_id, v_opening_balance, v_total_income, v_total_expenses, v_new_balance;
        
END;
$$ LANGUAGE plpgsql;

-- Function to update budget spent amounts (stub for now)
CREATE OR REPLACE FUNCTION update_budget_spent_amounts(
    p_user_id INTEGER, 
    p_category_id INTEGER, 
    p_transaction_date DATE
)
RETURNS VOID AS $$
BEGIN
    -- This is a stub function - budget functionality can be implemented later
    -- For now, just log the call
    RAISE NOTICE 'Budget update called for user=%, category=%, date=%', 
        p_user_id, p_category_id, p_transaction_date;
END;
$$ LANGUAGE plpgsql;