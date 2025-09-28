-- =====================================================
-- Personal Finance Tracker - Budget Management
-- =====================================================
-- This script contains stored procedures for budget management
-- including creation, tracking, and analysis of budgets
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- BUDGET CREATION AND MANAGEMENT
-- =====================================================

-- Function to create a new budget
CREATE OR REPLACE FUNCTION create_budget(
    p_user_id INTEGER,
    p_budget_name VARCHAR(100),
    p_budget_period VARCHAR(20),
    p_start_date DATE,
    p_end_date DATE,
    p_total_budget DECIMAL(15,2),
    p_notes TEXT DEFAULT NULL
)
RETURNS INTEGER AS $$
DECLARE
    v_budget_id INTEGER;
BEGIN
    -- Validate user exists
    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id AND is_active = TRUE) THEN
        RAISE EXCEPTION 'User not found or inactive';
    END IF;
    
    -- Validate budget name
    IF LENGTH(TRIM(p_budget_name)) = 0 THEN
        RAISE EXCEPTION 'Budget name cannot be empty';
    END IF;
    
    -- Validate budget period
    IF p_budget_period NOT IN ('WEEKLY', 'MONTHLY', 'QUARTERLY', 'YEARLY') THEN
        RAISE EXCEPTION 'Invalid budget period. Must be WEEKLY, MONTHLY, QUARTERLY, or YEARLY';
    END IF;
    
    -- Validate dates
    IF p_end_date <= p_start_date THEN
        RAISE EXCEPTION 'End date must be after start date';
    END IF;
    
    -- Validate total budget is positive
    IF p_total_budget <= 0 THEN
        RAISE EXCEPTION 'Total budget must be positive';
    END IF;
    
    -- Check for overlapping budget periods
    IF EXISTS (
        SELECT 1 FROM budgets 
        WHERE user_id = p_user_id 
        AND is_active = TRUE
        AND (
            (p_start_date >= start_date AND p_start_date < end_date) OR
            (p_end_date > start_date AND p_end_date <= end_date) OR
            (p_start_date <= start_date AND p_end_date >= end_date)
        )
    ) THEN
        RAISE EXCEPTION 'Budget period overlaps with existing active budget';
    END IF;
    
    -- Check if budget name already exists for user
    IF EXISTS (
        SELECT 1 FROM budgets 
        WHERE user_id = p_user_id AND budget_name = p_budget_name
    ) THEN
        RAISE EXCEPTION 'Budget name already exists for this user';
    END IF;
    
    -- Insert new budget
    INSERT INTO budgets (
        user_id, budget_name, budget_period, start_date, 
        end_date, total_budget, notes, is_active
    )
    VALUES (
        p_user_id, p_budget_name, p_budget_period, p_start_date,
        p_end_date, p_total_budget, p_notes, TRUE
    )
    RETURNING budget_id INTO v_budget_id;
    
    RETURN v_budget_id;
END;
$$ LANGUAGE plpgsql;

-- Function to update budget information
CREATE OR REPLACE FUNCTION update_budget(
    p_budget_id INTEGER,
    p_user_id INTEGER,
    p_budget_name VARCHAR(100) DEFAULT NULL,
    p_start_date DATE DEFAULT NULL,
    p_end_date DATE DEFAULT NULL,
    p_total_budget DECIMAL(15,2) DEFAULT NULL,
    p_notes TEXT DEFAULT NULL,
    p_is_active BOOLEAN DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
    v_current_budget RECORD;
BEGIN
    -- Get current budget data and validate ownership
    SELECT * INTO v_current_budget 
    FROM budgets 
    WHERE budget_id = p_budget_id AND user_id = p_user_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Budget not found or access denied';
    END IF;
    
    -- Validate new dates if provided
    IF (p_start_date IS NOT NULL OR p_end_date IS NOT NULL) THEN
        IF COALESCE(p_end_date, v_current_budget.end_date) <= COALESCE(p_start_date, v_current_budget.start_date) THEN
            RAISE EXCEPTION 'End date must be after start date';
        END IF;
    END IF;
    
    -- Validate total budget if provided
    IF p_total_budget IS NOT NULL AND p_total_budget <= 0 THEN
        RAISE EXCEPTION 'Total budget must be positive';
    END IF;
    
    -- Check for budget name conflicts if updating name
    IF p_budget_name IS NOT NULL AND p_budget_name != v_current_budget.budget_name THEN
        IF EXISTS (
            SELECT 1 FROM budgets 
            WHERE user_id = p_user_id 
            AND budget_name = p_budget_name 
            AND budget_id != p_budget_id
        ) THEN
            RAISE EXCEPTION 'Budget name already exists';
        END IF;
    END IF;
    
    -- Check for overlapping periods if dates are being changed
    IF (p_start_date IS NOT NULL OR p_end_date IS NOT NULL) AND 
       COALESCE(p_is_active, v_current_budget.is_active) = TRUE THEN
        IF EXISTS (
            SELECT 1 FROM budgets 
            WHERE user_id = p_user_id 
            AND budget_id != p_budget_id
            AND is_active = TRUE
            AND (
                (COALESCE(p_start_date, v_current_budget.start_date) >= start_date AND 
                 COALESCE(p_start_date, v_current_budget.start_date) < end_date) OR
                (COALESCE(p_end_date, v_current_budget.end_date) > start_date AND 
                 COALESCE(p_end_date, v_current_budget.end_date) <= end_date) OR
                (COALESCE(p_start_date, v_current_budget.start_date) <= start_date AND 
                 COALESCE(p_end_date, v_current_budget.end_date) >= end_date)
            )
        ) THEN
            RAISE EXCEPTION 'Updated budget period would overlap with existing active budget';
        END IF;
    END IF;
    
    -- Update budget
    UPDATE budgets 
    SET 
        budget_name = COALESCE(p_budget_name, budget_name),
        start_date = COALESCE(p_start_date, start_date),
        end_date = COALESCE(p_end_date, end_date),
        total_budget = COALESCE(p_total_budget, total_budget),
        notes = COALESCE(p_notes, notes),
        is_active = COALESCE(p_is_active, is_active)
    WHERE budget_id = p_budget_id;
    
    -- Recalculate spent amounts if dates changed
    IF p_start_date IS NOT NULL OR p_end_date IS NOT NULL THEN
        PERFORM refresh_budget_spent_amounts(p_budget_id);
    END IF;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- BUDGET CATEGORY ALLOCATION
-- =====================================================

-- Function to add category allocation to budget
CREATE OR REPLACE FUNCTION add_budget_category_allocation(
    p_budget_id INTEGER,
    p_category_id INTEGER,
    p_allocated_amount DECIMAL(15,2),
    p_notes TEXT DEFAULT NULL
)
RETURNS INTEGER AS $$
DECLARE
    v_budget_category_id INTEGER;
    v_user_id INTEGER;
    v_budget_record RECORD;
BEGIN
    -- Get budget info and validate ownership
    SELECT b.*, u.user_id INTO v_budget_record
    FROM budgets b
    JOIN users u ON b.user_id = u.user_id
    WHERE b.budget_id = p_budget_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Budget not found';
    END IF;
    
    -- Validate user context matches budget owner
    IF v_budget_record.user_id != get_current_user_id() THEN
        RAISE EXCEPTION 'Access denied to budget';
    END IF;
    
    -- Validate allocated amount is positive
    IF p_allocated_amount <= 0 THEN
        RAISE EXCEPTION 'Allocated amount must be positive';
    END IF;
    
    -- Validate category exists and is accessible to user
    IF NOT EXISTS (
        SELECT 1 FROM categories 
        WHERE category_id = p_category_id 
        AND category_type = 'EXPENSE'
        AND (user_id = v_budget_record.user_id OR is_system = TRUE)
        AND is_active = TRUE
    ) THEN
        RAISE EXCEPTION 'Invalid category or category not accessible';
    END IF;
    
    -- Check if category is already allocated in this budget
    IF EXISTS (
        SELECT 1 FROM budget_categories 
        WHERE budget_id = p_budget_id AND category_id = p_category_id
    ) THEN
        RAISE EXCEPTION 'Category already allocated in this budget';
    END IF;
    
    -- Validate total allocation doesn't exceed budget
    IF NOT validate_budget_allocation(p_budget_id, p_allocated_amount) THEN
        RAISE EXCEPTION 'Total category allocations would exceed budget limit';
    END IF;
    
    -- Insert budget category allocation
    INSERT INTO budget_categories (
        budget_id, category_id, allocated_amount, notes
    )
    VALUES (
        p_budget_id, p_category_id, p_allocated_amount, p_notes
    )
    RETURNING budget_category_id INTO v_budget_category_id;
    
    -- Calculate initial spent amount
    PERFORM refresh_budget_category_spent_amount(v_budget_category_id);
    
    RETURN v_budget_category_id;
END;
$$ LANGUAGE plpgsql;

-- Function to update budget category allocation
CREATE OR REPLACE FUNCTION update_budget_category_allocation(
    p_budget_category_id INTEGER,
    p_allocated_amount DECIMAL(15,2) DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
    v_current_allocation RECORD;
    v_budget_record RECORD;
BEGIN
    -- Get current allocation and budget info
    SELECT bc.*, b.user_id INTO v_current_allocation
    FROM budget_categories bc
    JOIN budgets b ON bc.budget_id = b.budget_id
    WHERE bc.budget_category_id = p_budget_category_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Budget category allocation not found';
    END IF;
    
    -- Validate user access
    IF v_current_allocation.user_id != get_current_user_id() THEN
        RAISE EXCEPTION 'Access denied to budget category allocation';
    END IF;
    
    -- Validate new allocated amount if provided
    IF p_allocated_amount IS NOT NULL THEN
        IF p_allocated_amount <= 0 THEN
            RAISE EXCEPTION 'Allocated amount must be positive';
        END IF;
        
        -- Validate total allocation doesn't exceed budget
        IF NOT validate_budget_allocation(v_current_allocation.budget_id, p_allocated_amount, v_current_allocation.category_id) THEN
            RAISE EXCEPTION 'Updated allocation would exceed budget limit';
        END IF;
    END IF;
    
    -- Update allocation
    UPDATE budget_categories 
    SET 
        allocated_amount = COALESCE(p_allocated_amount, allocated_amount),
        notes = COALESCE(p_notes, notes)
    WHERE budget_category_id = p_budget_category_id;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function to remove budget category allocation
CREATE OR REPLACE FUNCTION remove_budget_category_allocation(p_budget_category_id INTEGER)
RETURNS BOOLEAN AS $$
DECLARE
    v_allocation_record RECORD;
BEGIN
    -- Get allocation info and validate ownership
    SELECT bc.*, b.user_id INTO v_allocation_record
    FROM budget_categories bc
    JOIN budgets b ON bc.budget_id = b.budget_id
    WHERE bc.budget_category_id = p_budget_category_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Budget category allocation not found';
    END IF;
    
    -- Validate user access
    IF v_allocation_record.user_id != get_current_user_id() THEN
        RAISE EXCEPTION 'Access denied to budget category allocation';
    END IF;
    
    -- Remove allocation
    DELETE FROM budget_categories WHERE budget_category_id = p_budget_category_id;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- BUDGET TRACKING AND ANALYSIS
-- =====================================================

-- Function to refresh spent amounts for all categories in a budget
CREATE OR REPLACE FUNCTION refresh_budget_spent_amounts(p_budget_id INTEGER)
RETURNS VOID AS $$
DECLARE
    v_budget_record RECORD;
    v_category_cursor CURSOR FOR 
        SELECT budget_category_id, category_id FROM budget_categories WHERE budget_id = p_budget_id;
    v_category_record RECORD;
    v_spent_amount DECIMAL(15,2);
BEGIN
    -- Get budget info
    SELECT * INTO v_budget_record FROM budgets WHERE budget_id = p_budget_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Budget not found';
    END IF;
    
    -- Update spent amounts for each category
    FOR v_category_record IN v_category_cursor LOOP
        -- Calculate spent amount for this category in budget period
        SELECT COALESCE(SUM(t.amount), 0) INTO v_spent_amount
        FROM transactions t
        JOIN accounts a ON t.account_id = a.account_id
        WHERE a.user_id = v_budget_record.user_id
        AND t.category_id = v_category_record.category_id
        AND t.transaction_type = 'EXPENSE'
        AND t.transaction_date >= v_budget_record.start_date
        AND t.transaction_date <= v_budget_record.end_date;
        
        -- Update spent amount
        UPDATE budget_categories 
        SET spent_amount = v_spent_amount
        WHERE budget_category_id = v_category_record.budget_category_id;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Function to refresh spent amount for a single budget category
CREATE OR REPLACE FUNCTION refresh_budget_category_spent_amount(p_budget_category_id INTEGER)
RETURNS DECIMAL(15,2) AS $$
DECLARE
    v_spent_amount DECIMAL(15,2);
    v_allocation_record RECORD;
    v_budget_record RECORD;
BEGIN
    -- Get budget category and budget info
    SELECT bc.*, b.user_id, b.start_date, b.end_date INTO v_allocation_record
    FROM budget_categories bc
    JOIN budgets b ON bc.budget_id = b.budget_id
    WHERE bc.budget_category_id = p_budget_category_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Budget category allocation not found';
    END IF;
    
    -- Calculate spent amount
    SELECT COALESCE(SUM(t.amount), 0) INTO v_spent_amount
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    WHERE a.user_id = v_allocation_record.user_id
    AND t.category_id = v_allocation_record.category_id
    AND t.transaction_type = 'EXPENSE'
    AND t.transaction_date >= v_allocation_record.start_date
    AND t.transaction_date <= v_allocation_record.end_date;
    
    -- Update spent amount
    UPDATE budget_categories 
    SET spent_amount = v_spent_amount
    WHERE budget_category_id = p_budget_category_id;
    
    RETURN v_spent_amount;
END;
$$ LANGUAGE plpgsql;

-- Function to update budget spent amounts when transactions change
CREATE OR REPLACE FUNCTION update_budget_spent_amounts(
    p_user_id INTEGER,
    p_category_id INTEGER,
    p_transaction_date DATE
)
RETURNS VOID AS $$
BEGIN
    -- Update all active budgets that include this date and category
    UPDATE budget_categories 
    SET spent_amount = (
        SELECT COALESCE(SUM(t.amount), 0)
        FROM transactions t
        JOIN accounts a ON t.account_id = a.account_id
        JOIN budgets b ON budget_categories.budget_id = b.budget_id
        WHERE a.user_id = p_user_id
        AND t.category_id = p_category_id
        AND t.transaction_type = 'EXPENSE'
        AND t.transaction_date >= b.start_date
        AND t.transaction_date <= b.end_date
    )
    WHERE budget_id IN (
        SELECT budget_id FROM budgets 
        WHERE user_id = p_user_id 
        AND is_active = TRUE
        AND p_transaction_date >= start_date 
        AND p_transaction_date <= end_date
    )
    AND category_id = p_category_id;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- BUDGET REPORTS AND ANALYSIS
-- =====================================================

-- Function to get budget summary
CREATE OR REPLACE FUNCTION get_budget_summary(
    p_budget_id INTEGER,
    p_user_id INTEGER
)
RETURNS TABLE(
    budget_id INTEGER,
    budget_name VARCHAR(100),
    budget_period VARCHAR(20),
    start_date DATE,
    end_date DATE,
    days_total INTEGER,
    days_elapsed INTEGER,
    days_remaining INTEGER,
    total_budget DECIMAL(15,2),
    total_allocated DECIMAL(15,2),
    total_spent DECIMAL(15,2),
    total_remaining DECIMAL(15,2),
    unallocated_budget DECIMAL(15,2),
    percent_time_elapsed NUMERIC(5,2),
    percent_budget_spent NUMERIC(5,2),
    is_over_budget BOOLEAN,
    category_count INTEGER
) AS $$
DECLARE
    v_budget_record RECORD;
    v_totals RECORD;
BEGIN
    -- Get budget info and validate ownership
    SELECT * INTO v_budget_record 
    FROM budgets 
    WHERE budget_id = p_budget_id AND user_id = p_user_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Budget not found or access denied';
    END IF;
    
    -- Calculate totals
    SELECT 
        COALESCE(SUM(allocated_amount), 0) as total_allocated,
        COALESCE(SUM(spent_amount), 0) as total_spent,
        COUNT(*)::INTEGER as category_count
    INTO v_totals
    FROM budget_categories
    WHERE budget_id = p_budget_id;
    
    RETURN QUERY
    SELECT 
        v_budget_record.budget_id,
        v_budget_record.budget_name,
        v_budget_record.budget_period,
        v_budget_record.start_date,
        v_budget_record.end_date,
        (v_budget_record.end_date - v_budget_record.start_date + 1)::INTEGER as days_total,
        GREATEST(0, CURRENT_DATE - v_budget_record.start_date + 1)::INTEGER as days_elapsed,
        GREATEST(0, v_budget_record.end_date - CURRENT_DATE)::INTEGER as days_remaining,
        v_budget_record.total_budget,
        v_totals.total_allocated,
        v_totals.total_spent,
        (v_totals.total_allocated - v_totals.total_spent) as total_remaining,
        (v_budget_record.total_budget - v_totals.total_allocated) as unallocated_budget,
        CASE 
            WHEN v_budget_record.end_date <= v_budget_record.start_date THEN 100.0
            ELSE ROUND(
                (GREATEST(0, CURRENT_DATE - v_budget_record.start_date + 1)::NUMERIC / 
                 GREATEST(1, v_budget_record.end_date - v_budget_record.start_date + 1)::NUMERIC) * 100, 2
            )
        END as percent_time_elapsed,
        CASE 
            WHEN v_totals.total_allocated = 0 THEN 0.0
            ELSE ROUND((v_totals.total_spent / v_totals.total_allocated) * 100, 2)
        END as percent_budget_spent,
        (v_totals.total_spent > v_totals.total_allocated) as is_over_budget,
        v_totals.category_count;
END;
$$ LANGUAGE plpgsql;

-- Function to get budget category details
CREATE OR REPLACE FUNCTION get_budget_category_details(
    p_budget_id INTEGER,
    p_user_id INTEGER
)
RETURNS TABLE(
    budget_category_id INTEGER,
    category_id INTEGER,
    category_name VARCHAR(50),
    parent_category_name VARCHAR(50),
    allocated_amount DECIMAL(15,2),
    spent_amount DECIMAL(15,2),
    remaining_amount DECIMAL(15,2),
    percent_spent NUMERIC(5,2),
    percent_of_total_budget NUMERIC(5,2),
    is_over_budget BOOLEAN,
    transaction_count INTEGER,
    avg_transaction_amount DECIMAL(15,2),
    notes TEXT
) AS $$
BEGIN
    -- Validate budget ownership
    IF NOT EXISTS (SELECT 1 FROM budgets WHERE budget_id = p_budget_id AND user_id = p_user_id) THEN
        RAISE EXCEPTION 'Budget not found or access denied';
    END IF;
    
    RETURN QUERY
    SELECT 
        bc.budget_category_id,
        c.category_id,
        c.category_name,
        pc.category_name as parent_category_name,
        bc.allocated_amount,
        bc.spent_amount,
        (bc.allocated_amount - bc.spent_amount) as remaining_amount,
        CASE 
            WHEN bc.allocated_amount = 0 THEN 0.0
            ELSE ROUND((bc.spent_amount / bc.allocated_amount) * 100, 2)
        END as percent_spent,
        CASE 
            WHEN b.total_budget = 0 THEN 0.0
            ELSE ROUND((bc.allocated_amount / b.total_budget) * 100, 2)
        END as percent_of_total_budget,
        (bc.spent_amount > bc.allocated_amount) as is_over_budget,
        COALESCE(tc.transaction_count, 0)::INTEGER as transaction_count,
        COALESCE(tc.avg_amount, 0) as avg_transaction_amount,
        bc.notes
    FROM budget_categories bc
    JOIN categories c ON bc.category_id = c.category_id
    LEFT JOIN categories pc ON c.parent_category_id = pc.category_id
    JOIN budgets b ON bc.budget_id = b.budget_id
    LEFT JOIN (
        SELECT 
            t.category_id,
            COUNT(*)::INTEGER as transaction_count,
            AVG(t.amount) as avg_amount
        FROM transactions t
        JOIN accounts a ON t.account_id = a.account_id
        JOIN budgets b2 ON b2.user_id = a.user_id
        WHERE b2.budget_id = p_budget_id
        AND t.transaction_type = 'EXPENSE'
        AND t.transaction_date >= b2.start_date
        AND t.transaction_date <= b2.end_date
        GROUP BY t.category_id
    ) tc ON bc.category_id = tc.category_id
    WHERE bc.budget_id = p_budget_id
    ORDER BY bc.allocated_amount DESC, c.category_name;
END;
$$ LANGUAGE plpgsql;

-- Function to get user budgets list
CREATE OR REPLACE FUNCTION get_user_budgets(
    p_user_id INTEGER,
    p_include_inactive BOOLEAN DEFAULT FALSE
)
RETURNS TABLE(
    budget_id INTEGER,
    budget_name VARCHAR(100),
    budget_period VARCHAR(20),
    start_date DATE,
    end_date DATE,
    total_budget DECIMAL(15,2),
    total_allocated DECIMAL(15,2),
    total_spent DECIMAL(15,2),
    percent_spent NUMERIC(5,2),
    is_active BOOLEAN,
    is_current BOOLEAN,
    category_count INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        b.budget_id,
        b.budget_name,
        b.budget_period,
        b.start_date,
        b.end_date,
        b.total_budget,
        COALESCE(SUM(bc.allocated_amount), 0) as total_allocated,
        COALESCE(SUM(bc.spent_amount), 0) as total_spent,
        CASE 
            WHEN COALESCE(SUM(bc.allocated_amount), 0) = 0 THEN 0.0
            ELSE ROUND((COALESCE(SUM(bc.spent_amount), 0) / COALESCE(SUM(bc.allocated_amount), 1)) * 100, 2)
        END as percent_spent,
        b.is_active,
        (CURRENT_DATE >= b.start_date AND CURRENT_DATE <= b.end_date) as is_current,
        COUNT(bc.budget_category_id)::INTEGER as category_count
    FROM budgets b
    LEFT JOIN budget_categories bc ON b.budget_id = bc.budget_id
    WHERE b.user_id = p_user_id
    AND (p_include_inactive = TRUE OR b.is_active = TRUE)
    GROUP BY b.budget_id, b.budget_name, b.budget_period, b.start_date, 
             b.end_date, b.total_budget, b.is_active
    ORDER BY b.start_date DESC;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON FUNCTION create_budget(INTEGER, VARCHAR, VARCHAR, DATE, DATE, DECIMAL, TEXT) IS 'Create a new budget for a user';
COMMENT ON FUNCTION update_budget(INTEGER, INTEGER, VARCHAR, DATE, DATE, DECIMAL, TEXT, BOOLEAN) IS 'Update budget information';
COMMENT ON FUNCTION add_budget_category_allocation(INTEGER, INTEGER, DECIMAL, TEXT) IS 'Add category allocation to budget';
COMMENT ON FUNCTION update_budget_category_allocation(INTEGER, DECIMAL, TEXT) IS 'Update budget category allocation amount';
COMMENT ON FUNCTION remove_budget_category_allocation(INTEGER) IS 'Remove category allocation from budget';
COMMENT ON FUNCTION refresh_budget_spent_amounts(INTEGER) IS 'Recalculate spent amounts for all categories in budget';
COMMENT ON FUNCTION refresh_budget_category_spent_amount(INTEGER) IS 'Recalculate spent amount for specific budget category';
COMMENT ON FUNCTION update_budget_spent_amounts(INTEGER, INTEGER, DATE) IS 'Update budget spent amounts when transactions change';
COMMENT ON FUNCTION get_budget_summary(INTEGER, INTEGER) IS 'Get comprehensive budget summary with progress metrics';
COMMENT ON FUNCTION get_budget_category_details(INTEGER, INTEGER) IS 'Get detailed breakdown of budget category allocations and spending';
COMMENT ON FUNCTION get_user_budgets(INTEGER, BOOLEAN) IS 'Get list of user budgets with summary information';