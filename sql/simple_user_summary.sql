-- Quick User Profile Summary
SET search_path TO finance, public;

SELECT 
    username,
    full_name,
    net_worth,
    september_income,
    september_expenses,
    (september_income - september_expenses) as net_september
FROM (
    SELECT 
        u.username,
        u.first_name || ' ' || u.last_name as full_name,
        ROUND(SUM(CASE 
            WHEN at.is_asset THEN a.current_balance 
            ELSE -ABS(a.current_balance) 
        END), 2) as net_worth,
        ROUND(COALESCE((
            SELECT SUM(t2.amount) 
            FROM transactions t2 
            JOIN accounts a2 ON t2.account_id = a2.account_id 
            WHERE a2.user_id = u.user_id 
            AND t2.transaction_type = 'INCOME'
            AND EXTRACT(YEAR FROM t2.transaction_date) = 2025
            AND EXTRACT(MONTH FROM t2.transaction_date) = 9
        ), 0), 2) as september_income,
        ROUND(COALESCE((
            SELECT SUM(t3.amount) 
            FROM transactions t3 
            JOIN accounts a3 ON t3.account_id = a3.account_id 
            WHERE a3.user_id = u.user_id 
            AND t3.transaction_type = 'EXPENSE'
            AND EXTRACT(YEAR FROM t3.transaction_date) = 2025
            AND EXTRACT(MONTH FROM t3.transaction_date) = 9
        ), 0), 2) as september_expenses
    FROM users u
    LEFT JOIN accounts a ON u.user_id = a.user_id
    LEFT JOIN account_types at ON a.type_id = at.type_id
    WHERE u.is_active = TRUE
    GROUP BY u.user_id, u.username, u.first_name, u.last_name
) subq
ORDER BY net_worth DESC;