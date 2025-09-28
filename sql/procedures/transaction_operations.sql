-- =====================================================
-- Personal Finance Tracker - Transaction Operations
-- =====================================================
-- This script contains stored procedures for transaction management
-- including creation, updates, transfers, and transaction queries
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- TRANSACTION MANAGEMENT PROCEDURES
-- =====================================================

-- Function to create a new transaction
CREATE OR REPLACE FUNCTION create_transaction(
    p_account_id INTEGER,
    p_category_id INTEGER,
    p_transaction_type VARCHAR(10),
    p_amount DECIMAL(15,2),
    p_description VARCHAR(200),
    p_transaction_date DATE DEFAULT CURRENT_DATE,
    p_reference_number VARCHAR(50) DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS INTEGER AS $$
DECLARE
    v_transaction_id INTEGER;
    v_user_id INTEGER;
BEGIN
    -- Get user_id for validation
    SELECT user_id INTO v_user_id FROM accounts WHERE account_id = p_account_id;
    
    -- Validate account ownership
    IF NOT user_owns_account(p_account_id) THEN
        RAISE EXCEPTION 'Account not found or access denied';
    END IF;
    
    -- Validate amount is positive
    IF p_amount <= 0 THEN
        RAISE EXCEPTION 'Transaction amount must be positive';
    END IF;
    
    -- Validate transaction type
    IF p_transaction_type NOT IN ('INCOME', 'EXPENSE') THEN
        RAISE EXCEPTION 'Transaction type must be INCOME or EXPENSE';
    END IF;
    
    -- Validate description is not empty
    IF LENGTH(TRIM(p_description)) = 0 THEN
        RAISE EXCEPTION 'Transaction description cannot be empty';
    END IF;
    
    -- Validate transaction date is not too far in the future
    IF p_transaction_date > CURRENT_DATE + INTERVAL '1 day' THEN
        RAISE EXCEPTION 'Transaction date cannot be more than 1 day in the future';
    END IF;
    
    -- Validate category type matches transaction type
    IF NOT validate_transaction_category(p_transaction_type, p_category_id) THEN
        RAISE EXCEPTION 'Transaction type does not match category type';
    END IF;
    
    -- Insert transaction
    INSERT INTO transactions (
        account_id, category_id, transaction_type, amount,
        description, transaction_date, reference_number, notes, is_recurring
    )
    VALUES (
        p_account_id, p_category_id, p_transaction_type, p_amount,
        p_description, p_transaction_date, 
        COALESCE(p_reference_number, generate_reference_number()), p_notes, FALSE
    )
    RETURNING transaction_id INTO v_transaction_id;
    
    -- Update account balance
    PERFORM refresh_account_balance(p_account_id);
    
    -- Update budget spent amounts if applicable
    PERFORM update_budget_spent_amounts(v_user_id, p_category_id, p_transaction_date);
    
    RETURN v_transaction_id;
END;
$$ LANGUAGE plpgsql;

-- Function to update an existing transaction
CREATE OR REPLACE FUNCTION update_transaction(
    p_transaction_id INTEGER,
    p_category_id INTEGER DEFAULT NULL,
    p_amount DECIMAL(15,2) DEFAULT NULL,
    p_description VARCHAR(200) DEFAULT NULL,
    p_transaction_date DATE DEFAULT NULL,
    p_reference_number VARCHAR(50) DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
    v_old_record RECORD;
    v_account_id INTEGER;
    v_user_id INTEGER;
BEGIN
    -- Get current transaction data
    SELECT * INTO v_old_record FROM transactions WHERE transaction_id = p_transaction_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transaction not found';
    END IF;
    
    -- Check account ownership
    IF NOT user_owns_account(v_old_record.account_id) THEN
        RAISE EXCEPTION 'Transaction not found or access denied';
    END IF;
    
    -- Validate new values if provided
    IF p_amount IS NOT NULL AND p_amount <= 0 THEN
        RAISE EXCEPTION 'Transaction amount must be positive';
    END IF;
    
    IF p_description IS NOT NULL AND LENGTH(TRIM(p_description)) = 0 THEN
        RAISE EXCEPTION 'Transaction description cannot be empty';
    END IF;
    
    IF p_transaction_date IS NOT NULL AND p_transaction_date > CURRENT_DATE + INTERVAL '1 day' THEN
        RAISE EXCEPTION 'Transaction date cannot be more than 1 day in the future';
    END IF;
    
    -- Validate category type if category is being changed
    IF p_category_id IS NOT NULL AND p_category_id != v_old_record.category_id THEN
        IF NOT validate_transaction_category(v_old_record.transaction_type, p_category_id) THEN
            RAISE EXCEPTION 'Category type does not match transaction type';
        END IF;
    END IF;
    
    -- Update transaction
    UPDATE transactions 
    SET 
        category_id = COALESCE(p_category_id, category_id),
        amount = COALESCE(p_amount, amount),
        description = COALESCE(p_description, description),
        transaction_date = COALESCE(p_transaction_date, transaction_date),
        reference_number = COALESCE(p_reference_number, reference_number),
        notes = COALESCE(p_notes, notes),
        modified_date = current_timestamp_utc()
    WHERE transaction_id = p_transaction_id;
    
    -- Update account balance
    PERFORM refresh_account_balance(v_old_record.account_id);
    
    -- Update budget spent amounts
    SELECT user_id INTO v_user_id FROM accounts WHERE account_id = v_old_record.account_id;
    PERFORM update_budget_spent_amounts(v_user_id, COALESCE(p_category_id, v_old_record.category_id), 
                                       COALESCE(p_transaction_date, v_old_record.transaction_date));
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function to delete a transaction
CREATE OR REPLACE FUNCTION delete_transaction(p_transaction_id INTEGER)
RETURNS BOOLEAN AS $$
DECLARE
    v_transaction_record RECORD;
    v_user_id INTEGER;
BEGIN
    -- Get transaction data
    SELECT * INTO v_transaction_record FROM transactions WHERE transaction_id = p_transaction_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transaction not found';
    END IF;
    
    -- Check account ownership
    IF NOT user_owns_account(v_transaction_record.account_id) THEN
        RAISE EXCEPTION 'Transaction not found or access denied';
    END IF;
    
    -- Delete transaction
    DELETE FROM transactions WHERE transaction_id = p_transaction_id;
    
    -- Update account balance
    PERFORM refresh_account_balance(v_transaction_record.account_id);
    
    -- Update budget spent amounts
    SELECT user_id INTO v_user_id FROM accounts WHERE account_id = v_transaction_record.account_id;
    PERFORM update_budget_spent_amounts(v_user_id, v_transaction_record.category_id, v_transaction_record.transaction_date);
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- TRANSFER OPERATIONS
-- =====================================================

-- Function to create a transfer between accounts
CREATE OR REPLACE FUNCTION create_transfer(
    p_from_account_id INTEGER,
    p_to_account_id INTEGER,
    p_amount DECIMAL(15,2),
    p_description VARCHAR(200),
    p_transfer_date DATE DEFAULT CURRENT_DATE,
    p_fee_amount DECIMAL(10,2) DEFAULT 0.00,
    p_reference_number VARCHAR(50) DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS INTEGER AS $$
DECLARE
    v_transfer_id INTEGER;
    v_user_id INTEGER;
BEGIN
    -- Validate accounts belong to current user
    IF NOT validate_transfer_accounts(p_from_account_id, p_to_account_id) THEN
        RAISE EXCEPTION 'Invalid transfer accounts or access denied';
    END IF;
    
    -- Validate amount is positive
    IF p_amount <= 0 THEN
        RAISE EXCEPTION 'Transfer amount must be positive';
    END IF;
    
    -- Validate fee amount is not negative
    IF p_fee_amount < 0 THEN
        RAISE EXCEPTION 'Transfer fee cannot be negative';
    END IF;
    
    -- Validate description is not empty
    IF LENGTH(TRIM(p_description)) = 0 THEN
        RAISE EXCEPTION 'Transfer description cannot be empty';
    END IF;
    
    -- Validate transfer date
    IF p_transfer_date > CURRENT_DATE + INTERVAL '1 day' THEN
        RAISE EXCEPTION 'Transfer date cannot be more than 1 day in the future';
    END IF;
    
    -- Create transfer record
    INSERT INTO transfers (
        from_account_id, to_account_id, amount, transfer_date,
        description, fee_amount, reference_number, notes
    )
    VALUES (
        p_from_account_id, p_to_account_id, p_amount, p_transfer_date,
        p_description, p_fee_amount, 
        COALESCE(p_reference_number, generate_reference_number()), p_notes
    )
    RETURNING transfer_id INTO v_transfer_id;
    
    -- Update both account balances
    PERFORM refresh_account_balance(p_from_account_id);
    PERFORM refresh_account_balance(p_to_account_id);
    
    RETURN v_transfer_id;
END;
$$ LANGUAGE plpgsql;

-- Function to update a transfer
CREATE OR REPLACE FUNCTION update_transfer(
    p_transfer_id INTEGER,
    p_amount DECIMAL(15,2) DEFAULT NULL,
    p_description VARCHAR(200) DEFAULT NULL,
    p_transfer_date DATE DEFAULT NULL,
    p_fee_amount DECIMAL(10,2) DEFAULT NULL,
    p_reference_number VARCHAR(50) DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
    v_transfer_record RECORD;
BEGIN
    -- Get current transfer data
    SELECT * INTO v_transfer_record FROM transfers WHERE transfer_id = p_transfer_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transfer not found';
    END IF;
    
    -- Validate account ownership
    IF NOT validate_transfer_accounts(v_transfer_record.from_account_id, v_transfer_record.to_account_id) THEN
        RAISE EXCEPTION 'Transfer not found or access denied';
    END IF;
    
    -- Validate new values if provided
    IF p_amount IS NOT NULL AND p_amount <= 0 THEN
        RAISE EXCEPTION 'Transfer amount must be positive';
    END IF;
    
    IF p_fee_amount IS NOT NULL AND p_fee_amount < 0 THEN
        RAISE EXCEPTION 'Transfer fee cannot be negative';
    END IF;
    
    IF p_description IS NOT NULL AND LENGTH(TRIM(p_description)) = 0 THEN
        RAISE EXCEPTION 'Transfer description cannot be empty';
    END IF;
    
    IF p_transfer_date IS NOT NULL AND p_transfer_date > CURRENT_DATE + INTERVAL '1 day' THEN
        RAISE EXCEPTION 'Transfer date cannot be more than 1 day in the future';
    END IF;
    
    -- Update transfer
    UPDATE transfers 
    SET 
        amount = COALESCE(p_amount, amount),
        description = COALESCE(p_description, description),
        transfer_date = COALESCE(p_transfer_date, transfer_date),
        fee_amount = COALESCE(p_fee_amount, fee_amount),
        reference_number = COALESCE(p_reference_number, reference_number),
        notes = COALESCE(p_notes, notes)
    WHERE transfer_id = p_transfer_id;
    
    -- Update both account balances
    PERFORM refresh_account_balance(v_transfer_record.from_account_id);
    PERFORM refresh_account_balance(v_transfer_record.to_account_id);
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function to delete a transfer
CREATE OR REPLACE FUNCTION delete_transfer(p_transfer_id INTEGER)
RETURNS BOOLEAN AS $$
DECLARE
    v_transfer_record RECORD;
BEGIN
    -- Get transfer data
    SELECT * INTO v_transfer_record FROM transfers WHERE transfer_id = p_transfer_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transfer not found';
    END IF;
    
    -- Validate account ownership
    IF NOT validate_transfer_accounts(v_transfer_record.from_account_id, v_transfer_record.to_account_id) THEN
        RAISE EXCEPTION 'Transfer not found or access denied';
    END IF;
    
    -- Delete transfer
    DELETE FROM transfers WHERE transfer_id = p_transfer_id;
    
    -- Update both account balances
    PERFORM refresh_account_balance(v_transfer_record.from_account_id);
    PERFORM refresh_account_balance(v_transfer_record.to_account_id);
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- TRANSACTION QUERIES
-- =====================================================

-- Function to get transactions for an account
CREATE OR REPLACE FUNCTION get_account_transactions(
    p_account_id INTEGER,
    p_limit INTEGER DEFAULT 50,
    p_offset INTEGER DEFAULT 0,
    p_start_date DATE DEFAULT NULL,
    p_end_date DATE DEFAULT NULL,
    p_category_id INTEGER DEFAULT NULL,
    p_transaction_type VARCHAR(10) DEFAULT NULL
)
RETURNS TABLE(
    transaction_id INTEGER,
    category_name VARCHAR(50),
    transaction_type VARCHAR(10),
    amount DECIMAL(15,2),
    description VARCHAR(200),
    transaction_date DATE,
    reference_number VARCHAR(50),
    notes TEXT,
    running_balance DECIMAL(15,2)
) AS $$
BEGIN
    -- Validate account ownership
    IF NOT user_owns_account(p_account_id) THEN
        RAISE EXCEPTION 'Account not found or access denied';
    END IF;
    
    RETURN QUERY
    WITH filtered_transactions AS (
        SELECT 
            t.transaction_id,
            c.category_name,
            t.transaction_type,
            t.amount,
            t.description,
            t.transaction_date,
            t.reference_number,
            t.notes,
            ROW_NUMBER() OVER (ORDER BY t.transaction_date DESC, t.transaction_id DESC) as row_num
        FROM transactions t
        JOIN categories c ON t.category_id = c.category_id
        WHERE t.account_id = p_account_id
        AND (p_start_date IS NULL OR t.transaction_date >= p_start_date)
        AND (p_end_date IS NULL OR t.transaction_date <= p_end_date)
        AND (p_category_id IS NULL OR t.category_id = p_category_id)
        AND (p_transaction_type IS NULL OR t.transaction_type = p_transaction_type)
    )
    SELECT 
        ft.transaction_id,
        ft.category_name,
        ft.transaction_type,
        ft.amount,
        ft.description,
        ft.transaction_date,
        ft.reference_number,
        ft.notes,
        0::DECIMAL(15,2) as running_balance -- Would need complex calculation for true running balance
    FROM filtered_transactions ft
    WHERE ft.row_num > p_offset AND ft.row_num <= p_offset + p_limit
    ORDER BY ft.transaction_date DESC, ft.transaction_id DESC;
END;
$$ LANGUAGE plpgsql;

-- Function to get transaction summary by category
CREATE OR REPLACE FUNCTION get_transaction_summary_by_category(
    p_user_id INTEGER,
    p_start_date DATE,
    p_end_date DATE,
    p_transaction_type VARCHAR(10) DEFAULT NULL
)
RETURNS TABLE(
    category_id INTEGER,
    category_name VARCHAR(50),
    parent_category_name VARCHAR(50),
    transaction_type VARCHAR(10),
    transaction_count INTEGER,
    total_amount DECIMAL(15,2),
    avg_amount DECIMAL(15,2),
    min_amount DECIMAL(15,2),
    max_amount DECIMAL(15,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        c.category_id,
        c.category_name,
        pc.category_name as parent_category_name,
        c.category_type as transaction_type,
        COUNT(t.transaction_id)::INTEGER as transaction_count,
        COALESCE(SUM(t.amount), 0) as total_amount,
        COALESCE(AVG(t.amount), 0) as avg_amount,
        COALESCE(MIN(t.amount), 0) as min_amount,
        COALESCE(MAX(t.amount), 0) as max_amount
    FROM categories c
    LEFT JOIN categories pc ON c.parent_category_id = pc.category_id
    LEFT JOIN transactions t ON c.category_id = t.category_id
        AND t.account_id IN (SELECT account_id FROM accounts WHERE user_id = p_user_id)
        AND t.transaction_date >= p_start_date 
        AND t.transaction_date <= p_end_date
    WHERE (c.user_id = p_user_id OR c.is_system = TRUE)
    AND c.is_active = TRUE
    AND (p_transaction_type IS NULL OR c.category_type = p_transaction_type)
    GROUP BY c.category_id, c.category_name, pc.category_name, c.category_type
    HAVING (COUNT(t.transaction_id) > 0 OR p_transaction_type IS NOT NULL)
    ORDER BY c.category_type, total_amount DESC;
END;
$$ LANGUAGE plpgsql;

-- Function to get monthly spending trends
CREATE OR REPLACE FUNCTION get_monthly_spending_trends(
    p_user_id INTEGER,
    p_months_back INTEGER DEFAULT 12
)
RETURNS TABLE(
    month_year TEXT,
    month_start DATE,
    total_income DECIMAL(15,2),
    total_expenses DECIMAL(15,2),
    net_income DECIMAL(15,2),
    transaction_count INTEGER,
    avg_transaction_amount DECIMAL(15,2)
) AS $$
BEGIN
    RETURN QUERY
    WITH month_series AS (
        SELECT 
            date_trunc('month', CURRENT_DATE - (generate_series(0, p_months_back - 1) * INTERVAL '1 month'))::DATE as month_start
    ),
    monthly_data AS (
        SELECT 
            date_trunc('month', t.transaction_date)::DATE as month_start,
            SUM(CASE WHEN t.transaction_type = 'INCOME' THEN t.amount ELSE 0 END) as income,
            SUM(CASE WHEN t.transaction_type = 'EXPENSE' THEN t.amount ELSE 0 END) as expenses,
            COUNT(*)::INTEGER as trans_count,
            AVG(t.amount) as avg_amount
        FROM transactions t
        JOIN accounts a ON t.account_id = a.account_id
        WHERE a.user_id = p_user_id
        AND t.transaction_date >= CURRENT_DATE - (p_months_back * INTERVAL '1 month')
        GROUP BY date_trunc('month', t.transaction_date)::DATE
    )
    SELECT 
        TO_CHAR(ms.month_start, 'Mon YYYY') as month_year,
        ms.month_start,
        COALESCE(md.income, 0) as total_income,
        COALESCE(md.expenses, 0) as total_expenses,
        COALESCE(md.income - md.expenses, 0) as net_income,
        COALESCE(md.trans_count, 0) as transaction_count,
        COALESCE(md.avg_amount, 0) as avg_transaction_amount
    FROM month_series ms
    LEFT JOIN monthly_data md ON ms.month_start = md.month_start
    ORDER BY ms.month_start DESC;
END;
$$ LANGUAGE plpgsql;

-- Function to search transactions
CREATE OR REPLACE FUNCTION search_transactions(
    p_user_id INTEGER,
    p_search_text TEXT,
    p_limit INTEGER DEFAULT 50,
    p_offset INTEGER DEFAULT 0
)
RETURNS TABLE(
    transaction_id INTEGER,
    account_name VARCHAR(100),
    category_name VARCHAR(50),
    transaction_type VARCHAR(10),
    amount DECIMAL(15,2),
    description VARCHAR(200),
    transaction_date DATE,
    reference_number VARCHAR(50),
    relevance_rank REAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        t.transaction_id,
        a.account_name,
        c.category_name,
        t.transaction_type,
        t.amount,
        t.description,
        t.transaction_date,
        t.reference_number,
        ts_rank_cd(
            to_tsvector('english', t.description || ' ' || COALESCE(t.notes, '') || ' ' || t.reference_number),
            plainto_tsquery('english', p_search_text)
        ) as relevance_rank
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN categories c ON t.category_id = c.category_id
    WHERE a.user_id = p_user_id
    AND (
        to_tsvector('english', t.description || ' ' || COALESCE(t.notes, '') || ' ' || t.reference_number) @@ 
        plainto_tsquery('english', p_search_text)
        OR
        t.description ILIKE '%' || p_search_text || '%'
        OR
        t.reference_number ILIKE '%' || p_search_text || '%'
        OR
        c.category_name ILIKE '%' || p_search_text || '%'
        OR
        a.account_name ILIKE '%' || p_search_text || '%'
    )
    ORDER BY relevance_rank DESC, t.transaction_date DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON FUNCTION create_transaction(INTEGER, INTEGER, VARCHAR, DECIMAL, VARCHAR, DATE, VARCHAR, TEXT) IS 'Create a new financial transaction';
COMMENT ON FUNCTION update_transaction(INTEGER, INTEGER, DECIMAL, VARCHAR, DATE, VARCHAR, TEXT) IS 'Update an existing transaction';
COMMENT ON FUNCTION delete_transaction(INTEGER) IS 'Delete a transaction and update account balance';
COMMENT ON FUNCTION create_transfer(INTEGER, INTEGER, DECIMAL, VARCHAR, DATE, DECIMAL, VARCHAR, TEXT) IS 'Create a transfer between user accounts';
COMMENT ON FUNCTION update_transfer(INTEGER, DECIMAL, VARCHAR, DATE, DECIMAL, VARCHAR, TEXT) IS 'Update an existing transfer';
COMMENT ON FUNCTION delete_transfer(INTEGER) IS 'Delete a transfer and update account balances';
COMMENT ON FUNCTION get_account_transactions(INTEGER, INTEGER, INTEGER, DATE, DATE, INTEGER, VARCHAR) IS 'Get transactions for an account with filtering options';
COMMENT ON FUNCTION get_transaction_summary_by_category(INTEGER, DATE, DATE, VARCHAR) IS 'Get transaction summary grouped by category';
COMMENT ON FUNCTION get_monthly_spending_trends(INTEGER, INTEGER) IS 'Get monthly income and expense trends for analysis';
COMMENT ON FUNCTION search_transactions(INTEGER, TEXT, INTEGER, INTEGER) IS 'Full-text search across transactions with relevance ranking';