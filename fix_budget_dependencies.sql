-- Fix Budget Management API Database Dependencies
-- Create missing functions and views required by the Budget APIs

SET search_path TO finance;

-- 1. Create a simplified create_budget function that matches the API expectations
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
    -- Validate inputs
    IF p_user_id IS NULL OR p_budget_name IS NULL OR p_start_date IS NULL OR p_end_date IS NULL OR p_total_limit IS NULL THEN
        RAISE EXCEPTION 'All parameters are required';
    END IF;
    
    IF LENGTH(TRIM(p_budget_name)) = 0 THEN
        RAISE EXCEPTION 'Budget name cannot be empty';
    END IF;
    
    IF p_end_date <= p_start_date THEN
        RAISE EXCEPTION 'End date must be after start date';
    END IF;
    
    IF p_total_limit <= 0 THEN
        RAISE EXCEPTION 'Total limit must be positive';
    END IF;

    -- Insert the new budget
    INSERT INTO budgets (user_id, budget_name, start_date, end_date, total_limit, created_at, updated_at)
    VALUES (p_user_id, p_budget_name, p_start_date, p_end_date, p_total_limit, NOW(), NOW())
    RETURNING budget_id INTO v_budget_id;
    
    RETURN v_budget_id;
END;
$$ LANGUAGE plpgsql;

-- 2. Create the budget_performance view
CREATE OR REPLACE VIEW budget_performance AS
SELECT 
    b.budget_id,
    b.user_id,
    b.budget_name,
    b.start_date,
    b.end_date,
    b.total_limit,
    b.created_at,
    b.updated_at,
    
    -- Calculate total spent amount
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
    b.total_limit - COALESCE(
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
        WHEN b.total_limit > 0 THEN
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
            ) / b.total_limit) * 100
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
        ) > b.total_limit THEN true
        ELSE false
    END AS is_over_budget,
    
    -- Calculate days remaining
    CASE 
        WHEN b.end_date >= CURRENT_DATE THEN 
            EXTRACT(DAY FROM (b.end_date - CURRENT_DATE))::INTEGER
        ELSE 0
    END AS days_remaining,
    
    -- Check if budget is currently active
    CASE 
        WHEN b.start_date <= CURRENT_DATE AND b.end_date >= CURRENT_DATE THEN true
        ELSE false
    END AS is_active

FROM budgets b;

-- Grant permissions
GRANT SELECT ON budget_performance TO finance_user;
GRANT EXECUTE ON FUNCTION create_budget(INTEGER, VARCHAR, DATE, DATE, DECIMAL) TO finance_user;

-- Verification
SELECT 'Budget Management database objects created successfully' AS status;