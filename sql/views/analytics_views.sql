-- =====================================================
-- Personal Finance Tracker - Analytics Views
-- =====================================================
-- This script creates advanced analytics views for business intelligence,
-- predictive analysis, and detailed financial insights
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- ADVANCED ANALYTICS VIEWS
-- =====================================================

-- View: Cash Flow Analysis
CREATE OR REPLACE VIEW view_cash_flow_analysis AS
WITH daily_balances AS (
    SELECT 
        a.account_id,
        a.user_id,
        a.account_name,
        at.type_name,
        at.is_asset,
        dates.date_point,
        -- Calculate balance at end of each day
        (a.opening_balance + 
         COALESCE(SUM(
             CASE WHEN t.transaction_type = 'INCOME' THEN t.amount
                  WHEN t.transaction_type = 'EXPENSE' THEN -t.amount
                  ELSE 0 END
         ) FILTER (WHERE t.transaction_date <= dates.date_point), 0) +
         COALESCE(SUM(tr_in.amount - COALESCE(tr_in.fee_amount, 0)) 
                  FILTER (WHERE tr_in.transfer_date <= dates.date_point), 0) -
         COALESCE(SUM(tr_out.amount + COALESCE(tr_out.fee_amount, 0)) 
                  FILTER (WHERE tr_out.transfer_date <= dates.date_point), 0)
        ) as daily_balance
    FROM accounts a
    JOIN account_types at ON a.type_id = at.type_id
    CROSS JOIN (
        SELECT generate_series(
            CURRENT_DATE - INTERVAL '90 days',
            CURRENT_DATE,
            INTERVAL '1 day'
        )::DATE as date_point
    ) dates
    LEFT JOIN transactions t ON a.account_id = t.account_id
    LEFT JOIN transfers tr_in ON a.account_id = tr_in.to_account_id
    LEFT JOIN transfers tr_out ON a.account_id = tr_out.from_account_id
    WHERE a.is_active = TRUE
    GROUP BY a.account_id, a.user_id, a.account_name, at.type_name, 
             at.is_asset, a.opening_balance, dates.date_point
),
user_daily_totals AS (
    SELECT 
        user_id,
        date_point,
        SUM(CASE WHEN is_asset THEN daily_balance ELSE -ABS(daily_balance) END) as net_worth,
        SUM(CASE WHEN is_asset THEN daily_balance ELSE 0 END) as total_assets,
        SUM(CASE WHEN NOT is_asset THEN ABS(daily_balance) ELSE 0 END) as total_liabilities,
        -- Calculate day-over-day changes
        LAG(SUM(CASE WHEN is_asset THEN daily_balance ELSE -ABS(daily_balance) END)) 
            OVER (PARTITION BY user_id ORDER BY date_point) as prev_day_net_worth
    FROM daily_balances
    GROUP BY user_id, date_point
)
SELECT 
    user_id,
    date_point,
    net_worth,
    total_assets,
    total_liabilities,
    (net_worth - COALESCE(prev_day_net_worth, net_worth)) as daily_change,
    CASE 
        WHEN prev_day_net_worth IS NULL OR prev_day_net_worth = 0 THEN 0.0
        ELSE ROUND(((net_worth - prev_day_net_worth) / ABS(prev_day_net_worth)) * 100, 4)
    END as daily_change_percent,
    -- 7-day moving average
    AVG(net_worth) OVER (
        PARTITION BY user_id 
        ORDER BY date_point 
        ROWS 6 PRECEDING
    ) as net_worth_7d_avg,
    -- 30-day moving average
    AVG(net_worth) OVER (
        PARTITION BY user_id 
        ORDER BY date_point 
        ROWS 29 PRECEDING
    ) as net_worth_30d_avg
FROM user_daily_totals
ORDER BY user_id, date_point DESC;

-- View: Spending Patterns and Seasonality
CREATE OR REPLACE VIEW view_spending_patterns AS
WITH transaction_details AS (
    SELECT 
        a.user_id,
        t.transaction_id,
        t.category_id,
        c.category_name,
        c.category_type,
        t.amount,
        t.transaction_date,
        EXTRACT(DOW FROM t.transaction_date) as day_of_week,
        EXTRACT(DAY FROM t.transaction_date) as day_of_month,
        EXTRACT(MONTH FROM t.transaction_date) as month_of_year,
        EXTRACT(QUARTER FROM t.transaction_date) as quarter_of_year,
        EXTRACT(HOUR FROM t.created_date) as hour_created
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN categories c ON t.category_id = c.category_id
    WHERE t.transaction_type = 'EXPENSE'
    AND t.transaction_date >= CURRENT_DATE - INTERVAL '24 months'
)
SELECT 
    user_id,
    category_id,
    category_name,
    -- Day of week patterns (0=Sunday, 6=Saturday)
    AVG(CASE WHEN day_of_week = 0 THEN amount END) as avg_sunday,
    AVG(CASE WHEN day_of_week = 1 THEN amount END) as avg_monday,
    AVG(CASE WHEN day_of_week = 2 THEN amount END) as avg_tuesday,
    AVG(CASE WHEN day_of_week = 3 THEN amount END) as avg_wednesday,
    AVG(CASE WHEN day_of_week = 4 THEN amount END) as avg_thursday,
    AVG(CASE WHEN day_of_week = 5 THEN amount END) as avg_friday,
    AVG(CASE WHEN day_of_week = 6 THEN amount END) as avg_saturday,
    -- Most common day of week
    MODE() WITHIN GROUP (ORDER BY day_of_week) as most_common_dow,
    -- Monthly patterns
    AVG(CASE WHEN month_of_year = 1 THEN amount END) as avg_january,
    AVG(CASE WHEN month_of_year = 2 THEN amount END) as avg_february,
    AVG(CASE WHEN month_of_year = 3 THEN amount END) as avg_march,
    AVG(CASE WHEN month_of_year = 4 THEN amount END) as avg_april,
    AVG(CASE WHEN month_of_year = 5 THEN amount END) as avg_may,
    AVG(CASE WHEN month_of_year = 6 THEN amount END) as avg_june,
    AVG(CASE WHEN month_of_year = 7 THEN amount END) as avg_july,
    AVG(CASE WHEN month_of_year = 8 THEN amount END) as avg_august,
    AVG(CASE WHEN month_of_year = 9 THEN amount END) as avg_september,
    AVG(CASE WHEN month_of_year = 10 THEN amount END) as avg_october,
    AVG(CASE WHEN month_of_year = 11 THEN amount END) as avg_november,
    AVG(CASE WHEN month_of_year = 12 THEN amount END) as avg_december,
    -- Quarterly patterns
    AVG(CASE WHEN quarter_of_year = 1 THEN amount END) as avg_q1,
    AVG(CASE WHEN quarter_of_year = 2 THEN amount END) as avg_q2,
    AVG(CASE WHEN quarter_of_year = 3 THEN amount END) as avg_q3,
    AVG(CASE WHEN quarter_of_year = 4 THEN amount END) as avg_q4,
    -- Time of day patterns (when transactions are created)
    AVG(CASE WHEN hour_created BETWEEN 6 AND 11 THEN amount END) as avg_morning,
    AVG(CASE WHEN hour_created BETWEEN 12 AND 17 THEN amount END) as avg_afternoon,
    AVG(CASE WHEN hour_created BETWEEN 18 AND 21 THEN amount END) as avg_evening,
    AVG(CASE WHEN hour_created BETWEEN 22 AND 23 OR hour_created BETWEEN 0 AND 5 THEN amount END) as avg_night,
    -- Statistical measures
    COUNT(*) as total_transactions,
    AVG(amount) as avg_amount,
    STDDEV(amount) as stddev_amount,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY amount) as median_amount,
    MIN(amount) as min_amount,
    MAX(amount) as max_amount
FROM transaction_details
GROUP BY user_id, category_id, category_name
HAVING COUNT(*) >= 5; -- Only include categories with at least 5 transactions

-- View: Account Performance Metrics
CREATE OR REPLACE VIEW view_account_performance AS
WITH account_metrics AS (
    SELECT 
        a.account_id,
        a.user_id,
        a.account_name,
        at.type_name,
        at.is_asset,
        a.opening_balance,
        a.current_balance,
        a.date_opened,
        CURRENT_DATE - a.date_opened as days_open,
        -- Transaction counts and amounts
        COUNT(t.transaction_id) as total_transactions,
        COUNT(CASE WHEN t.transaction_type = 'INCOME' THEN 1 END) as income_count,
        COUNT(CASE WHEN t.transaction_type = 'EXPENSE' THEN 1 END) as expense_count,
        SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE 0 END) as total_income,
        SUM(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount ELSE 0 END) as total_expenses,
        -- Transfer activity
        COUNT(tr_in.transfer_id) as transfers_in_count,
        COUNT(tr_out.transfer_id) as transfers_out_count,
        COALESCE(SUM(tr_in.amount), 0) as total_transfers_in,
        COALESCE(SUM(tr_out.amount), 0) as total_transfers_out,
        -- Date ranges
        MIN(t.transaction_date) as first_transaction_date,
        MAX(t.transaction_date) as last_transaction_date,
        -- Recent activity (last 30 days)
        COUNT(CASE WHEN t.transaction_date >= CURRENT_DATE - INTERVAL '30 days' THEN 1 END) as recent_transactions,
        SUM(CASE 
            WHEN t.transaction_date >= CURRENT_DATE - INTERVAL '30 days' AND t.transaction_type = 'INCOME' 
            THEN t.amount ELSE 0 END) as recent_income,
        SUM(CASE 
            WHEN t.transaction_date >= CURRENT_DATE - INTERVAL '30 days' AND t.transaction_type = 'EXPENSE' 
            THEN t.amount ELSE 0 END) as recent_expenses
    FROM accounts a
    JOIN account_types at ON a.type_id = at.type_id
    LEFT JOIN transactions t ON a.account_id = t.account_id
    LEFT JOIN transfers tr_in ON a.account_id = tr_in.to_account_id
    LEFT JOIN transfers tr_out ON a.account_id = tr_out.from_account_id
    WHERE a.is_active = TRUE
    GROUP BY a.account_id, a.user_id, a.account_name, at.type_name, 
             at.is_asset, a.opening_balance, a.current_balance, a.date_opened
)
SELECT 
    *,
    -- Performance calculations
    (current_balance - opening_balance) as total_change,
    CASE 
        WHEN days_open = 0 THEN 0.0
        ELSE ROUND((current_balance - opening_balance) / GREATEST(days_open, 1), 2)
    END as avg_daily_change,
    CASE 
        WHEN opening_balance = 0 THEN 
            CASE WHEN current_balance > 0 THEN 100.0 ELSE 0.0 END
        ELSE ROUND(((current_balance - opening_balance) / ABS(opening_balance)) * 100, 2)
    END as total_return_percent,
    -- Activity ratios
    (total_income - total_expenses) as net_transaction_flow,
    CASE 
        WHEN total_transactions = 0 THEN 0.0
        ELSE ROUND(income_count::NUMERIC / total_transactions * 100, 2)
    END as income_transaction_percent,
    -- Velocity metrics
    CASE 
        WHEN days_open = 0 THEN 0.0
        ELSE ROUND(total_transactions::NUMERIC / GREATEST(days_open, 1), 3)
    END as transactions_per_day,
    CASE 
        WHEN total_transactions = 0 THEN 0.0
        ELSE ROUND((total_income + total_expenses) / total_transactions, 2)
    END as avg_transaction_amount,
    -- Recent activity indicators
    CASE 
        WHEN last_transaction_date IS NULL THEN 0
        ELSE CURRENT_DATE - last_transaction_date
    END as days_since_last_transaction,
    CASE 
        WHEN recent_transactions > 0 THEN TRUE 
        ELSE FALSE 
    END as has_recent_activity,
    (recent_income - recent_expenses) as recent_net_flow
FROM account_metrics;

-- =====================================================
-- PREDICTIVE ANALYTICS VIEWS
-- =====================================================

-- View: Budget Forecast and Projections
CREATE OR REPLACE VIEW view_budget_forecasts AS
WITH budget_analysis AS (
    SELECT 
        bc.budget_id,
        b.user_id,
        b.budget_name,
        b.start_date,
        b.end_date,
        bc.category_id,
        c.category_name,
        bc.allocated_amount,
        bc.spent_amount,
        -- Time calculations
        (b.end_date - b.start_date + 1) as total_budget_days,
        GREATEST(1, CURRENT_DATE - b.start_date + 1) as days_elapsed,
        GREATEST(0, b.end_date - CURRENT_DATE) as days_remaining,
        -- Historical spending rate (transactions per day)
        COALESCE(
            COUNT(t.transaction_id) FILTER (WHERE t.transaction_date <= CURRENT_DATE)::NUMERIC / 
            GREATEST(1, CURRENT_DATE - b.start_date + 1), 0
        ) as daily_transaction_rate,
        -- Average transaction amount in this period
        COALESCE(AVG(t.amount) FILTER (WHERE t.transaction_date <= CURRENT_DATE), 0) as avg_transaction_amount
    FROM budget_categories bc
    JOIN budgets b ON bc.budget_id = b.budget_id
    JOIN categories c ON bc.category_id = c.category_id
    LEFT JOIN transactions t ON bc.category_id = t.category_id
        AND t.transaction_type = 'EXPENSE'
        AND t.transaction_date >= b.start_date
        AND t.transaction_date <= b.end_date
        AND t.account_id IN (
            SELECT account_id FROM accounts WHERE user_id = b.user_id
        )
    WHERE b.is_active = TRUE
    AND CURRENT_DATE BETWEEN b.start_date AND b.end_date
    GROUP BY bc.budget_id, b.user_id, b.budget_name, b.start_date, b.end_date,
             bc.category_id, c.category_name, bc.allocated_amount, bc.spent_amount
)
SELECT 
    *,
    -- Current spending rate (amount per day)
    CASE 
        WHEN days_elapsed = 0 THEN 0.0
        ELSE ROUND(spent_amount / days_elapsed, 2)
    END as daily_spending_rate,
    -- Projected total spending based on current rate
    CASE 
        WHEN days_elapsed = 0 THEN spent_amount
        ELSE ROUND((spent_amount / days_elapsed) * total_budget_days, 2)
    END as projected_total_spending,
    -- Projected overage/underage
    CASE 
        WHEN days_elapsed = 0 THEN (allocated_amount - spent_amount)
        ELSE ROUND(allocated_amount - (spent_amount / days_elapsed) * total_budget_days, 2)
    END as projected_variance,
    -- Recommended daily spending to stay on budget
    CASE 
        WHEN days_remaining <= 0 THEN 0.0
        ELSE ROUND((allocated_amount - spent_amount) / GREATEST(days_remaining, 1), 2)
    END as recommended_daily_spending,
    -- Budget health indicators
    CASE 
        WHEN days_elapsed = 0 THEN 'NEW'
        WHEN (spent_amount / days_elapsed) * total_budget_days > allocated_amount * 1.1 THEN 'OVERSPENDING'
        WHEN (spent_amount / days_elapsed) * total_budget_days > allocated_amount THEN 'AT_RISK'
        WHEN (spent_amount / days_elapsed) * total_budget_days < allocated_amount * 0.8 THEN 'UNDERSPENDING'
        ELSE 'ON_TRACK'
    END as budget_health_status,
    -- Confidence level based on transaction frequency
    CASE 
        WHEN daily_transaction_rate >= 0.5 THEN 'HIGH'
        WHEN daily_transaction_rate >= 0.2 THEN 'MEDIUM'
        WHEN daily_transaction_rate >= 0.1 THEN 'LOW'
        ELSE 'VERY_LOW'
    END as forecast_confidence
FROM budget_analysis;

-- View: Anomaly Detection
CREATE OR REPLACE VIEW view_transaction_anomalies AS
WITH transaction_stats AS (
    SELECT 
        t.transaction_id,
        a.user_id,
        t.account_id,
        a.account_name,
        t.category_id,
        c.category_name,
        t.transaction_type,
        t.amount,
        t.description,
        t.transaction_date,
        t.created_date,
        -- Calculate rolling statistics for anomaly detection
        AVG(t2.amount) OVER (
            PARTITION BY t.category_id, t.transaction_type 
            ORDER BY t2.transaction_date 
            ROWS BETWEEN 29 PRECEDING AND 1 PRECEDING
        ) as avg_amount_30d,
        STDDEV(t2.amount) OVER (
            PARTITION BY t.category_id, t.transaction_type 
            ORDER BY t2.transaction_date 
            ROWS BETWEEN 29 PRECEDING AND 1 PRECEDING
        ) as stddev_amount_30d,
        COUNT(*) OVER (
            PARTITION BY t.category_id, t.transaction_type 
            ORDER BY t2.transaction_date 
            ROWS BETWEEN 29 PRECEDING AND 1 PRECEDING
        ) as transaction_count_30d,
        -- Day of week and hour patterns
        EXTRACT(DOW FROM t.transaction_date) as day_of_week,
        EXTRACT(HOUR FROM t.created_date) as hour_of_day
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN categories c ON t.category_id = c.category_id
    JOIN transactions t2 ON t2.category_id = t.category_id 
        AND t2.transaction_type = t.transaction_type
        AND t2.transaction_date <= t.transaction_date
    WHERE t.transaction_date >= CURRENT_DATE - INTERVAL '90 days'
),
anomaly_calculations AS (
    SELECT 
        *,
        -- Z-score for amount (how many standard deviations from mean)
        CASE 
            WHEN stddev_amount_30d IS NULL OR stddev_amount_30d = 0 THEN 0
            ELSE ABS((amount - avg_amount_30d) / stddev_amount_30d)
        END as amount_z_score,
        -- Time-based anomalies
        CASE 
            WHEN hour_of_day BETWEEN 0 AND 5 THEN TRUE
            ELSE FALSE
        END as is_unusual_time,
        CASE 
            WHEN day_of_week IN (0, 6) THEN TRUE  -- Weekend
            ELSE FALSE
        END as is_weekend,
        -- Frequency anomalies
        CASE 
            WHEN transaction_count_30d = 0 THEN TRUE
            ELSE FALSE
        END as is_new_category
    FROM transaction_stats
    WHERE transaction_count_30d >= 3  -- Need enough history for meaningful statistics
)
SELECT 
    transaction_id,
    user_id,
    account_id,
    account_name,
    category_id,
    category_name,
    transaction_type,
    amount,
    description,
    transaction_date,
    created_date,
    avg_amount_30d,
    amount_z_score,
    -- Anomaly flags
    (amount_z_score > 2.5) as is_amount_anomaly,
    is_unusual_time,
    is_weekend,
    is_new_category,
    -- Overall anomaly score (0-100)
    LEAST(100, GREATEST(0, 
        (amount_z_score * 20) +  -- Amount contributes up to 50 points
        (CASE WHEN is_unusual_time THEN 15 ELSE 0 END) +
        (CASE WHEN is_new_category THEN 20 ELSE 0 END) +
        (CASE WHEN amount > avg_amount_30d * 3 THEN 15 ELSE 0 END)
    ))::INTEGER as anomaly_score,
    -- Risk classification
    CASE 
        WHEN amount_z_score > 3 AND amount > 1000 THEN 'HIGH_RISK'
        WHEN amount_z_score > 2.5 OR (is_unusual_time AND amount > 500) THEN 'MEDIUM_RISK'
        WHEN amount_z_score > 2 OR is_new_category THEN 'LOW_RISK'
        ELSE 'NORMAL'
    END as risk_level
FROM anomaly_calculations
WHERE (
    amount_z_score > 2 OR 
    is_unusual_time OR 
    is_new_category OR
    amount > avg_amount_30d * 2
)
ORDER BY anomaly_score DESC, transaction_date DESC;

-- =====================================================
-- COMPLEX ANALYTICAL FUNCTIONS
-- =====================================================

-- Function to get financial health score
CREATE OR REPLACE FUNCTION calculate_financial_health_score(p_user_id INTEGER)
RETURNS TABLE(
    user_id INTEGER,
    overall_score INTEGER,
    net_worth_score INTEGER,
    cash_flow_score INTEGER,
    savings_rate_score INTEGER,
    budget_adherence_score INTEGER,
    diversification_score INTEGER,
    activity_score INTEGER,
    score_details JSONB
) AS $$
DECLARE
    v_net_worth DECIMAL(15,2);
    v_monthly_income DECIMAL(15,2);
    v_monthly_expenses DECIMAL(15,2);
    v_savings_rate NUMERIC;
    v_budget_adherence NUMERIC;
    v_account_count INTEGER;
    v_recent_transactions INTEGER;
    v_scores RECORD;
BEGIN
    -- Calculate base metrics
    SELECT COALESCE(SUM(CASE WHEN at.is_asset THEN a.current_balance ELSE -ABS(a.current_balance) END), 0)
    INTO v_net_worth
    FROM accounts a
    JOIN account_types at ON a.type_id = at.type_id
    WHERE a.user_id = p_user_id AND a.is_active = TRUE;
    
    -- Get recent monthly averages (last 3 months)
    SELECT 
        AVG(monthly_income) as avg_income,
        AVG(monthly_expenses) as avg_expenses
    INTO v_monthly_income, v_monthly_expenses
    FROM view_monthly_transaction_summary
    WHERE user_id = p_user_id
    AND month_date >= CURRENT_DATE - INTERVAL '3 months';
    
    -- Calculate savings rate
    IF COALESCE(v_monthly_income, 0) > 0 THEN
        v_savings_rate := ((v_monthly_income - v_monthly_expenses) / v_monthly_income) * 100;
    ELSE
        v_savings_rate := 0;
    END IF;
    
    -- Get budget adherence (percentage of budgets not overspent)
    SELECT 
        AVG(CASE WHEN total_spent <= total_allocated THEN 100 ELSE 
                 GREATEST(0, 100 - ((total_spent - total_allocated) / total_allocated * 100))
            END)
    INTO v_budget_adherence
    FROM view_budget_performance
    WHERE user_id = p_user_id AND is_active = TRUE;
    
    -- Get account diversification
    SELECT COUNT(DISTINCT type_id)
    INTO v_account_count
    FROM accounts
    WHERE user_id = p_user_id AND is_active = TRUE;
    
    -- Get recent activity
    SELECT COUNT(*)
    INTO v_recent_transactions
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    WHERE a.user_id = p_user_id
    AND t.transaction_date >= CURRENT_DATE - INTERVAL '30 days';
    
    -- Calculate component scores (0-100)
    SELECT
        -- Net worth score (0-20 points)
        LEAST(20, GREATEST(0, 
            CASE WHEN v_net_worth >= 50000 THEN 20
                 WHEN v_net_worth >= 25000 THEN 15
                 WHEN v_net_worth >= 10000 THEN 12
                 WHEN v_net_worth >= 5000 THEN 8
                 WHEN v_net_worth >= 1000 THEN 5
                 WHEN v_net_worth >= 0 THEN 3
                 ELSE 0
            END
        )) as nw_score,
        
        -- Cash flow score (0-25 points)
        LEAST(25, GREATEST(0,
            CASE WHEN v_savings_rate >= 20 THEN 25
                 WHEN v_savings_rate >= 15 THEN 20
                 WHEN v_savings_rate >= 10 THEN 15
                 WHEN v_savings_rate >= 5 THEN 10
                 WHEN v_savings_rate >= 0 THEN 5
                 ELSE 0
            END
        )) as cf_score,
        
        -- Savings rate score (0-20 points) 
        LEAST(20, GREATEST(0, v_savings_rate)) as sr_score,
        
        -- Budget adherence score (0-20 points)
        LEAST(20, GREATEST(0, COALESCE(v_budget_adherence, 0) / 5)) as ba_score,
        
        -- Diversification score (0-10 points)
        LEAST(10, v_account_count * 2) as div_score,
        
        -- Activity score (0-5 points)
        LEAST(5, v_recent_transactions / 2) as act_score
    
    INTO v_scores;
    
    RETURN QUERY
    SELECT 
        p_user_id,
        (v_scores.nw_score + v_scores.cf_score + v_scores.sr_score + 
         v_scores.ba_score + v_scores.div_score + v_scores.act_score)::INTEGER as overall_score,
        v_scores.nw_score::INTEGER,
        v_scores.cf_score::INTEGER,
        v_scores.sr_score::INTEGER,
        v_scores.ba_score::INTEGER,
        v_scores.div_score::INTEGER,
        v_scores.act_score::INTEGER,
        jsonb_build_object(
            'net_worth', v_net_worth,
            'monthly_income', v_monthly_income,
            'monthly_expenses', v_monthly_expenses,
            'savings_rate', v_savings_rate,
            'budget_adherence', v_budget_adherence,
            'account_count', v_account_count,
            'recent_transactions', v_recent_transactions
        ) as score_details;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- COMMENTS ON ANALYTICS VIEWS
-- =====================================================

COMMENT ON VIEW view_cash_flow_analysis IS 'Daily cash flow and net worth tracking with moving averages';
COMMENT ON VIEW view_spending_patterns IS 'Seasonal and temporal spending pattern analysis for budget optimization';
COMMENT ON VIEW view_account_performance IS 'Account performance metrics and activity analysis';
COMMENT ON VIEW view_budget_forecasts IS 'Predictive budget analysis with spending projections and recommendations';
COMMENT ON VIEW view_transaction_anomalies IS 'Anomaly detection for unusual transactions and potential fraud';
COMMENT ON FUNCTION calculate_financial_health_score(INTEGER) IS 'Comprehensive financial health scoring algorithm';