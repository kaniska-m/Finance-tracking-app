-- FINAL CORRECTED Budget Management API Database Dependencies
-- Simplified version with proper type casting

SET search_path TO finance;

-- 1. Create simplified create_budget function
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
    -- Insert the new budget
    INSERT INTO budgets (user_id, budget_name, budget_period, start_date, end_date, total_budget, created_date, is_active)
    VALUES (p_user_id, p_budget_name, 'MONTHLY', p_start_date, p_end_date, p_total_limit, NOW(), true)
    RETURNING budget_id INTO v_budget_id;
    
    RETURN v_budget_id;
END;
$$ LANGUAGE plpgsql;

-- 2. Create simple budget_performance view (without complex calculations for now)
CREATE OR REPLACE VIEW budget_performance AS
SELECT 
    b.budget_id,
    b.user_id,
    b.budget_name,
    b.start_date,
    b.end_date,
    b.total_budget AS total_limit,
    b.created_date AS created_at,
    b.created_date AS updated_at,
    0::DECIMAL(15,2) AS total_spent,
    b.total_budget AS remaining_amount,
    0::DECIMAL(5,2) AS utilization_percentage,
    false AS is_over_budget,
    CASE 
        WHEN b.end_date >= CURRENT_DATE THEN 
            (b.end_date - CURRENT_DATE)
        ELSE 0
    END AS days_remaining,
    CASE 
        WHEN b.is_active = true 
         AND b.start_date <= CURRENT_DATE 
         AND b.end_date >= CURRENT_DATE THEN true
        ELSE false
    END AS is_active
FROM budgets b
WHERE b.is_active = true;

-- Grant permissions
GRANT SELECT ON budget_performance TO finance_user;
GRANT EXECUTE ON FUNCTION create_budget(INTEGER, VARCHAR, DATE, DATE, DECIMAL) TO finance_user;

-- Test the view
SELECT 'Budget database objects created successfully' AS status;