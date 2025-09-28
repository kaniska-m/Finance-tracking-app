-- =====================================================
-- Personal Finance Tracker - Account Operations
-- =====================================================
-- This script contains stored procedures for account management
-- including creation, updates, balance management, and queries
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- ACCOUNT MANAGEMENT PROCEDURES
-- =====================================================

-- Function to create a new account
CREATE OR REPLACE FUNCTION create_account(
    p_user_id INTEGER,
    p_type_id INTEGER,
    p_account_name VARCHAR(100),
    p_account_number VARCHAR(50) DEFAULT NULL,
    p_bank_name VARCHAR(100) DEFAULT NULL,
    p_opening_balance DECIMAL(15,2) DEFAULT 0.00,
    p_date_opened DATE DEFAULT CURRENT_DATE,
    p_notes TEXT DEFAULT NULL
)
RETURNS INTEGER AS $$
DECLARE
    v_account_id INTEGER;
    v_allows_negative BOOLEAN;
BEGIN
    -- Validate user exists and is active
    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id AND is_active = TRUE) THEN
        RAISE EXCEPTION 'User not found or inactive';
    END IF;
    
    -- Validate account type exists
    IF NOT EXISTS (SELECT 1 FROM account_types WHERE type_id = p_type_id) THEN
        RAISE EXCEPTION 'Invalid account type';
    END IF;
    
    -- Validate account name is not empty
    IF LENGTH(TRIM(p_account_name)) = 0 THEN
        RAISE EXCEPTION 'Account name cannot be empty';
    END IF;
    
    -- Check if account name already exists for this user
    IF EXISTS (
        SELECT 1 FROM accounts 
        WHERE user_id = p_user_id AND account_name = p_account_name
    ) THEN
        RAISE EXCEPTION 'Account name already exists for this user';
    END IF;
    
    -- Validate opening balance based on account type
    SELECT allows_negative_balance INTO v_allows_negative
    FROM account_types
    WHERE type_id = p_type_id;
    
    IF v_allows_negative = FALSE AND p_opening_balance < 0 THEN
        RAISE EXCEPTION 'This account type does not allow negative balances';
    END IF;
    
    -- Validate date opened is not in the future
    IF p_date_opened > CURRENT_DATE THEN
        RAISE EXCEPTION 'Account opening date cannot be in the future';
    END IF;
    
    -- Insert new account
    INSERT INTO accounts (
        user_id, type_id, account_name, account_number, bank_name,
        current_balance, opening_balance, date_opened, notes, is_active
    )
    VALUES (
        p_user_id, p_type_id, p_account_name, p_account_number, p_bank_name,
        p_opening_balance, p_opening_balance, p_date_opened, p_notes, TRUE
    )
    RETURNING account_id INTO v_account_id;
    
    -- Create initial balance transaction if opening balance is not zero
    IF p_opening_balance != 0 THEN
        PERFORM create_opening_balance_transaction(v_account_id, p_opening_balance, p_date_opened);
    END IF;
    
    RETURN v_account_id;
END;
$$ LANGUAGE plpgsql;

-- Function to update account information
CREATE OR REPLACE FUNCTION update_account(
    p_account_id INTEGER,
    p_user_id INTEGER,
    p_account_name VARCHAR(100) DEFAULT NULL,
    p_account_number VARCHAR(50) DEFAULT NULL,
    p_bank_name VARCHAR(100) DEFAULT NULL,
    p_notes TEXT DEFAULT NULL,
    p_is_active BOOLEAN DEFAULT NULL
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Validate user owns the account
    IF NOT user_owns_account(p_account_id) OR NOT EXISTS (
        SELECT 1 FROM accounts WHERE account_id = p_account_id AND user_id = p_user_id
    ) THEN
        RAISE EXCEPTION 'Account not found or access denied';
    END IF;
    
    -- Check for account name conflicts if updating name
    IF p_account_name IS NOT NULL AND EXISTS (
        SELECT 1 FROM accounts 
        WHERE user_id = p_user_id 
        AND account_name = p_account_name 
        AND account_id != p_account_id
    ) THEN
        RAISE EXCEPTION 'Account name already exists';
    END IF;
    
    -- Update account
    UPDATE accounts 
    SET 
        account_name = COALESCE(p_account_name, account_name),
        account_number = COALESCE(p_account_number, account_number),
        bank_name = COALESCE(p_bank_name, bank_name),
        notes = COALESCE(p_notes, notes),
        is_active = COALESCE(p_is_active, is_active)
    WHERE account_id = p_account_id;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function to deactivate an account (soft delete)
CREATE OR REPLACE FUNCTION deactivate_account(
    p_account_id INTEGER,
    p_user_id INTEGER
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Validate user owns the account
    IF NOT user_owns_account(p_account_id) THEN
        RAISE EXCEPTION 'Account not found or access denied';
    END IF;
    
    -- Check if account has active recurring transactions
    IF EXISTS (
        SELECT 1 FROM recurring_transactions 
        WHERE account_id = p_account_id AND is_active = TRUE
    ) THEN
        RAISE EXCEPTION 'Cannot deactivate account with active recurring transactions';
    END IF;
    
    -- Deactivate account
    UPDATE accounts 
    SET is_active = FALSE
    WHERE account_id = p_account_id;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- BALANCE MANAGEMENT
-- =====================================================

-- Function to calculate account balance from transactions
CREATE OR REPLACE FUNCTION calculate_account_balance(p_account_id INTEGER)
RETURNS DECIMAL(15,2) AS $$
DECLARE
    v_opening_balance DECIMAL(15,2);
    v_income_total DECIMAL(15,2);
    v_expense_total DECIMAL(15,2);
    v_transfer_in DECIMAL(15,2);
    v_transfer_out DECIMAL(15,2);
    v_calculated_balance DECIMAL(15,2);
BEGIN
    -- Get opening balance
    SELECT opening_balance INTO v_opening_balance
    FROM accounts
    WHERE account_id = p_account_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Account not found';
    END IF;
    
    -- Calculate total income
    SELECT COALESCE(SUM(amount), 0) INTO v_income_total
    FROM transactions
    WHERE account_id = p_account_id AND transaction_type = 'INCOME';
    
    -- Calculate total expenses
    SELECT COALESCE(SUM(amount), 0) INTO v_expense_total
    FROM transactions
    WHERE account_id = p_account_id AND transaction_type = 'EXPENSE';
    
    -- Calculate transfers in
    SELECT COALESCE(SUM(amount - fee_amount), 0) INTO v_transfer_in
    FROM transfers
    WHERE to_account_id = p_account_id;
    
    -- Calculate transfers out
    SELECT COALESCE(SUM(amount + fee_amount), 0) INTO v_transfer_out
    FROM transfers
    WHERE from_account_id = p_account_id;
    
    -- Calculate final balance
    v_calculated_balance := v_opening_balance + v_income_total - v_expense_total + v_transfer_in - v_transfer_out;
    
    RETURN v_calculated_balance;
END;
$$ LANGUAGE plpgsql;

-- Function to refresh account balance
CREATE OR REPLACE FUNCTION refresh_account_balance(p_account_id INTEGER)
RETURNS DECIMAL(15,2) AS $$
DECLARE
    v_calculated_balance DECIMAL(15,2);
BEGIN
    -- Calculate balance
    v_calculated_balance := calculate_account_balance(p_account_id);
    
    -- Update account balance
    UPDATE accounts 
    SET current_balance = v_calculated_balance
    WHERE account_id = p_account_id;
    
    RETURN v_calculated_balance;
END;
$$ LANGUAGE plpgsql;

-- Function to create opening balance transaction
CREATE OR REPLACE FUNCTION create_opening_balance_transaction(
    p_account_id INTEGER,
    p_opening_balance DECIMAL(15,2),
    p_date_opened DATE
)
RETURNS INTEGER AS $$
DECLARE
    v_transaction_id INTEGER;
    v_category_id INTEGER;
    v_transaction_type VARCHAR(10);
BEGIN
    -- Determine transaction type and category based on balance sign
    IF p_opening_balance >= 0 THEN
        v_transaction_type := 'INCOME';
        -- Find "Other Income" system category
        SELECT category_id INTO v_category_id
        FROM categories
        WHERE category_name = 'Other Income' 
        AND category_type = 'INCOME' 
        AND is_system = TRUE;
    ELSE
        v_transaction_type := 'EXPENSE';
        -- Find "Other Expenses" system category
        SELECT category_id INTO v_category_id
        FROM categories
        WHERE category_name = 'Other Expenses' 
        AND category_type = 'EXPENSE' 
        AND is_system = TRUE;
        
        -- Make amount positive for expense
        p_opening_balance := ABS(p_opening_balance);
    END IF;
    
    -- Insert opening balance transaction
    INSERT INTO transactions (
        account_id, category_id, transaction_type, amount,
        description, transaction_date, reference_number, notes
    )
    VALUES (
        p_account_id, v_category_id, v_transaction_type, p_opening_balance,
        'Opening Balance', p_date_opened, 'OPENING-BALANCE', 
        'Automatic opening balance entry'
    )
    RETURNING transaction_id INTO v_transaction_id;
    
    RETURN v_transaction_id;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- ACCOUNT QUERIES AND REPORTS
-- =====================================================

-- Function to get user accounts with summary information
CREATE OR REPLACE FUNCTION get_user_accounts(
    p_user_id INTEGER,
    p_include_inactive BOOLEAN DEFAULT FALSE
)
RETURNS TABLE(
    account_id INTEGER,
    type_name VARCHAR(30),
    account_name VARCHAR(100),
    account_number VARCHAR(50),
    bank_name VARCHAR(100),
    current_balance DECIMAL(15,2),
    calculated_balance DECIMAL(15,2),
    balance_difference DECIMAL(15,2),
    date_opened DATE,
    is_active BOOLEAN,
    transaction_count INTEGER,
    last_transaction_date DATE
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        a.account_id,
        at.type_name,
        a.account_name,
        a.account_number,
        a.bank_name,
        a.current_balance,
        calculate_account_balance(a.account_id) as calculated_balance,
        (a.current_balance - calculate_account_balance(a.account_id)) as balance_difference,
        a.date_opened,
        a.is_active,
        COALESCE(t.transaction_count, 0)::INTEGER as transaction_count,
        t.last_transaction_date
    FROM accounts a
    JOIN account_types at ON a.type_id = at.type_id
    LEFT JOIN (
        SELECT 
            account_id,
            COUNT(*)::INTEGER as transaction_count,
            MAX(transaction_date) as last_transaction_date
        FROM transactions
        GROUP BY account_id
    ) t ON a.account_id = t.account_id
    WHERE a.user_id = p_user_id
    AND (p_include_inactive = TRUE OR a.is_active = TRUE)
    ORDER BY a.is_active DESC, at.type_name, a.account_name;
END;
$$ LANGUAGE plpgsql;

-- Function to get account details with recent transactions
CREATE OR REPLACE FUNCTION get_account_details(
    p_account_id INTEGER,
    p_user_id INTEGER,
    p_transaction_limit INTEGER DEFAULT 10
)
RETURNS TABLE(
    -- Account info
    account_id INTEGER,
    type_name VARCHAR(30),
    account_name VARCHAR(100),
    account_number VARCHAR(50),
    bank_name VARCHAR(100),
    current_balance DECIMAL(15,2),
    opening_balance DECIMAL(15,2),
    date_opened DATE,
    is_active BOOLEAN,
    notes TEXT,
    -- Summary stats
    total_income DECIMAL(15,2),
    total_expenses DECIMAL(15,2),
    net_change DECIMAL(15,2),
    transaction_count INTEGER,
    first_transaction_date DATE,
    last_transaction_date DATE
) AS $$
DECLARE
    v_account_record RECORD;
    v_stats RECORD;
BEGIN
    -- Validate user owns account
    IF NOT user_owns_account(p_account_id) THEN
        RAISE EXCEPTION 'Account not found or access denied';
    END IF;
    
    -- Get account information
    SELECT a.account_id, at.type_name, a.account_name, a.account_number,
           a.bank_name, a.current_balance, a.opening_balance, 
           a.date_opened, a.is_active, a.notes
    INTO v_account_record
    FROM accounts a
    JOIN account_types at ON a.type_id = at.type_id
    WHERE a.account_id = p_account_id;
    
    -- Get transaction statistics
    SELECT 
        COALESCE(SUM(CASE WHEN transaction_type = 'INCOME' THEN amount ELSE 0 END), 0) as total_income,
        COALESCE(SUM(CASE WHEN transaction_type = 'EXPENSE' THEN amount ELSE 0 END), 0) as total_expenses,
        COUNT(*)::INTEGER as transaction_count,
        MIN(transaction_date) as first_transaction_date,
        MAX(transaction_date) as last_transaction_date
    INTO v_stats
    FROM transactions
    WHERE account_id = p_account_id;
    
    RETURN QUERY
    SELECT 
        v_account_record.account_id,
        v_account_record.type_name,
        v_account_record.account_name,
        v_account_record.account_number,
        v_account_record.bank_name,
        v_account_record.current_balance,
        v_account_record.opening_balance,
        v_account_record.date_opened,
        v_account_record.is_active,
        v_account_record.notes,
        v_stats.total_income,
        v_stats.total_expenses,
        (v_stats.total_income - v_stats.total_expenses) as net_change,
        v_stats.transaction_count,
        v_stats.first_transaction_date,
        v_stats.last_transaction_date;
END;
$$ LANGUAGE plpgsql;

-- Function to get account balance history by month
CREATE OR REPLACE FUNCTION get_account_balance_history(
    p_account_id INTEGER,
    p_user_id INTEGER,
    p_months_back INTEGER DEFAULT 12
)
RETURNS TABLE(
    month_year TEXT,
    month_start_date DATE,
    starting_balance DECIMAL(15,2),
    total_income DECIMAL(15,2),
    total_expenses DECIMAL(15,2),
    net_change DECIMAL(15,2),
    ending_balance DECIMAL(15,2),
    transaction_count INTEGER
) AS $$
BEGIN
    -- Validate user owns account
    IF NOT user_owns_account(p_account_id) THEN
        RAISE EXCEPTION 'Account not found or access denied';
    END IF;
    
    RETURN QUERY
    WITH month_series AS (
        SELECT 
            date_trunc('month', CURRENT_DATE - (generate_series(0, p_months_back - 1) * INTERVAL '1 month'))::DATE as month_start
    ),
    monthly_transactions AS (
        SELECT 
            date_trunc('month', transaction_date)::DATE as month_start,
            SUM(CASE WHEN transaction_type = 'INCOME' THEN amount ELSE 0 END) as income,
            SUM(CASE WHEN transaction_type = 'EXPENSE' THEN amount ELSE 0 END) as expenses,
            COUNT(*)::INTEGER as trans_count
        FROM transactions
        WHERE account_id = p_account_id
        AND transaction_date >= CURRENT_DATE - (p_months_back * INTERVAL '1 month')
        GROUP BY date_trunc('month', transaction_date)::DATE
    ),
    cumulative_balance AS (
        SELECT 
            ms.month_start,
            TO_CHAR(ms.month_start, 'Mon YYYY') as month_year_text,
            COALESCE(mt.income, 0) as month_income,
            COALESCE(mt.expenses, 0) as month_expenses,
            COALESCE(mt.trans_count, 0) as month_trans_count,
            (COALESCE(mt.income, 0) - COALESCE(mt.expenses, 0)) as month_net_change
        FROM month_series ms
        LEFT JOIN monthly_transactions mt ON ms.month_start = mt.month_start
        ORDER BY ms.month_start
    )
    SELECT 
        cb.month_year_text,
        cb.month_start,
        0::DECIMAL(15,2) as starting_balance, -- Will be calculated in application or view
        cb.month_income,
        cb.month_expenses,
        cb.month_net_change,
        0::DECIMAL(15,2) as ending_balance, -- Will be calculated in application or view
        cb.month_trans_count
    FROM cumulative_balance cb
    ORDER BY cb.month_start DESC;
END;
$$ LANGUAGE plpgsql;

-- Function to get accounts by type summary
CREATE OR REPLACE FUNCTION get_accounts_by_type_summary(p_user_id INTEGER)
RETURNS TABLE(
    type_name VARCHAR(30),
    account_count INTEGER,
    total_balance DECIMAL(15,2),
    is_asset BOOLEAN,
    allows_negative_balance BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        at.type_name,
        COUNT(a.account_id)::INTEGER as account_count,
        COALESCE(SUM(a.current_balance), 0) as total_balance,
        at.is_asset,
        at.allows_negative_balance
    FROM account_types at
    LEFT JOIN accounts a ON at.type_id = a.type_id AND a.user_id = p_user_id AND a.is_active = TRUE
    GROUP BY at.type_id, at.type_name, at.is_asset, at.allows_negative_balance
    HAVING COUNT(a.account_id) > 0
    ORDER BY at.is_asset DESC, total_balance DESC;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- ACCOUNT VALIDATION HELPERS
-- =====================================================

-- Function to validate account access
CREATE OR REPLACE FUNCTION validate_account_access(
    p_account_id INTEGER,
    p_user_id INTEGER
)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM accounts 
        WHERE account_id = p_account_id 
        AND user_id = p_user_id 
        AND is_active = TRUE
    );
END;
$$ LANGUAGE plpgsql;

-- Function to get available account types
CREATE OR REPLACE FUNCTION get_account_types()
RETURNS TABLE(
    type_id INTEGER,
    type_name VARCHAR(30),
    description TEXT,
    allows_negative_balance BOOLEAN,
    is_asset BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        at.type_id,
        at.type_name,
        at.description,
        at.allows_negative_balance,
        at.is_asset
    FROM account_types at
    ORDER BY at.is_asset DESC, at.type_name;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON FUNCTION create_account(INTEGER, INTEGER, VARCHAR, VARCHAR, VARCHAR, DECIMAL, DATE, TEXT) IS 'Create a new financial account for a user';
COMMENT ON FUNCTION update_account(INTEGER, INTEGER, VARCHAR, VARCHAR, VARCHAR, TEXT, BOOLEAN) IS 'Update account information';
COMMENT ON FUNCTION deactivate_account(INTEGER, INTEGER) IS 'Deactivate an account (soft delete)';
COMMENT ON FUNCTION calculate_account_balance(INTEGER) IS 'Calculate account balance from all transactions and transfers';
COMMENT ON FUNCTION refresh_account_balance(INTEGER) IS 'Recalculate and update account balance';
COMMENT ON FUNCTION create_opening_balance_transaction(INTEGER, DECIMAL, DATE) IS 'Create opening balance transaction for new accounts';
COMMENT ON FUNCTION get_user_accounts(INTEGER, BOOLEAN) IS 'Get all accounts for a user with summary information';
COMMENT ON FUNCTION get_account_details(INTEGER, INTEGER, INTEGER) IS 'Get detailed account information with statistics';
COMMENT ON FUNCTION get_account_balance_history(INTEGER, INTEGER, INTEGER) IS 'Get monthly balance history for an account';
COMMENT ON FUNCTION get_accounts_by_type_summary(INTEGER) IS 'Get account summary grouped by account type';
COMMENT ON FUNCTION validate_account_access(INTEGER, INTEGER) IS 'Validate user has access to account';
COMMENT ON FUNCTION get_account_types() IS 'Get list of available account types';