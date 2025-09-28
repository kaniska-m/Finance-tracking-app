-- CORRECTED Budget Management API Database Dependencies
-- Using the actual column names from the budgets table

SET search_path TO finance;

-- 1. Create simplified create_budget function with correct parameter mapping
CREATE OR REPLACE FUNCTION create_budget(
    p_user_id INTEGER,
    p_budget_name VARCHAR(100), 
    p_start_date DATE,
    p_end_date DATE,
    p_total_limit DECIMAL(15,2)
)
RETURNS INTEGER AS $$
DECLARE
    v_budget_id INTEGER;
BEGIN
    -- Insert the new budget (mapping total_limit to total_budget column)
    INSERT INTO budgets (user_id, budget_name, budget_period, start_date, end_date, total_budget, created_date, is_active)
    VALUES (p_user_id, p_budget_name, 'MONTHLY', p_start_date, p_end_date, p_total_limit, NOW(), true)
    RETURNING budget_id INTO v_budget_id;
    
    RETURN v_budget_id;
END;
$$ LANGUAGE plpgsql;

-- 2. Create budget_performance view with correct column names
CREATE OR REPLACE VIEW budget_performance AS
SELECT 
    b.budget_id,
    b.user_id,
    b.budget_name,
    b.start_date,
    b.end_date,
    b.total_budget AS total_limit,  -- Map total_budget to total_limit for API consistency
    b.created_date AS created_at,   -- Map created_date to created_at for API consistency
    b.created_date AS updated_at,   -- Use created_date as updated_at (no updated column exists)
    
    -- Calculate total spent amount (simplified for now)
    COALESCE(
        (SELECT SUM(t.amount) 
         FROM transactions t
         JOIN accounts a ON t.account_id = a.account_id
         JOIN budget_categories bc ON t.category_id = bc.category_id
         WHERE bc.budget_id = b.budget_id 
         AND a.user_id = b.user_id
         AND t.transaction_type = 'EXPENSE'
         AND t.transaction_date BETWEEN b.start_date AND b.end_date), 
        0
    ) AS total_spent,
    
    -- Calculate remaining amount
    b.total_budget - COALESCE(
        (SELECT SUM(t.amount) 
         FROM transactions t
         JOIN accounts a ON t.account_id = a.account_id
         JOIN budget_categories bc ON t.category_id = bc.category_id
         WHERE bc.budget_id = b.budget_id 
         AND a.user_id = b.user_id
         AND t.transaction_type = 'EXPENSE'
         AND t.transaction_date BETWEEN b.start_date AND b.end_date), 
        0
    ) AS remaining_amount,
    
    -- Calculate utilization percentage
    CASE 
        WHEN b.total_budget > 0 THEN
            (COALESCE(
                (SELECT SUM(t.amount) 
                 FROM transactions t
                 JOIN accounts a ON t.account_id = a.account_id
                 JOIN budget_categories bc ON t.category_id = bc.category_id
                 WHERE bc.budget_id = b.budget_id 
                 AND a.user_id = b.user_id
                 AND t.transaction_type = 'EXPENSE'
                 AND t.transaction_date BETWEEN b.start_date AND b.end_date), 
                0
            ) / b.total_budget) * 100
        ELSE 0
    END AS utilization_percentage,
    
    -- Check if over budget
    CASE 
        WHEN COALESCE(
            (SELECT SUM(t.amount) 
             FROM transactions t
             JOIN accounts a ON t.account_id = a.account_id
             JOIN budget_categories bc ON t.category_id = bc.category_id
             WHERE bc.budget_id = b.budget_id 
             AND a.user_id = b.user_id
             AND t.transaction_type = 'EXPENSE'
             AND t.transaction_date BETWEEN b.start_date AND b.end_date), 
            0
        ) > b.total_budget THEN true
        ELSE false
    END AS is_over_budget,
    
    -- Calculate days remaining
    CASE 
        WHEN b.end_date >= CURRENT_DATE THEN 
            EXTRACT(DAY FROM (b.end_date - CURRENT_DATE))::INTEGER
        ELSE 0
    END AS days_remaining,
    
    -- Check if budget is currently active (use both is_active column and date range)
    CASE 
        WHEN b.is_active = true 
         AND b.start_date <= CURRENT_DATE 
         AND b.end_date >= CURRENT_DATE THEN true
        ELSE false
    END AS is_active

FROM budgets b
WHERE b.is_active = true;  -- Only include active budgets

-- Grant permissions
GRANT SELECT ON budget_performance TO finance_user;
GRANT EXECUTE ON FUNCTION create_budget(INTEGER, VARCHAR, DATE, DATE, DECIMAL) TO finance_user;

-- Verification
SELECT 'Budget Management database objects created successfully with correct column names' AS status;