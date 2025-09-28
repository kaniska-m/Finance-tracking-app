-- Create missing budget_performance view for Budget Management APIs
-- This view provides comprehensive budget performance metrics

SET search_path TO finance;

-- Create the budget_performance view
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

-- Add comment for documentation
COMMENT ON VIEW budget_performance IS 'Comprehensive budget performance metrics including spending, remaining amounts, and status indicators';

-- Grant appropriate permissions
GRANT SELECT ON budget_performance TO finance_user;

-- Verify the view was created successfully
SELECT 'budget_performance view created successfully' AS status;