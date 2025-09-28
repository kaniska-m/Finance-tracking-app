-- =====================================================
-- Personal Finance Tracker - User Management Procedures
-- =====================================================
-- This script contains stored procedures for user management
-- including registration, authentication, and profile management
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- USER REGISTRATION AND AUTHENTICATION
-- =====================================================

-- Function to register a new user
CREATE OR REPLACE FUNCTION register_user(
    p_username VARCHAR(50),
    p_email VARCHAR(100),
    p_password VARCHAR(255),
    p_first_name VARCHAR(50),
    p_last_name VARCHAR(50)
)
RETURNS INTEGER AS $$
DECLARE
    v_user_id INTEGER;
    v_password_hash VARCHAR(255);
BEGIN
    -- Validate input parameters
    IF LENGTH(TRIM(p_username)) < 3 THEN
        RAISE EXCEPTION 'Username must be at least 3 characters long';
    END IF;
    
    IF LENGTH(TRIM(p_password)) < 8 THEN
        RAISE EXCEPTION 'Password must be at least 8 characters long';
    END IF;
    
    IF p_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
        RAISE EXCEPTION 'Invalid email format';
    END IF;
    
    -- Check if username or email already exists
    IF EXISTS (SELECT 1 FROM users WHERE username = p_username) THEN
        RAISE EXCEPTION 'Username already exists';
    END IF;
    
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        RAISE EXCEPTION 'Email already exists';
    END IF;
    
    -- Hash the password using pgcrypto
    v_password_hash := crypt(p_password, gen_salt('bf', 12));
    
    -- Insert new user
    INSERT INTO users (username, email, password_hash, first_name, last_name)
    VALUES (p_username, p_email, v_password_hash, p_first_name, p_last_name)
    RETURNING user_id INTO v_user_id;
    
    -- Create default categories for the new user
    PERFORM create_default_user_categories(v_user_id);
    
    RETURN v_user_id;
END;
$$ LANGUAGE plpgsql;

-- Function to authenticate user login
CREATE OR REPLACE FUNCTION authenticate_user(
    p_login VARCHAR(100), -- Can be username or email
    p_password VARCHAR(255)
)
RETURNS TABLE(
    user_id INTEGER,
    username VARCHAR(50),
    email VARCHAR(100),
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    is_active BOOLEAN
) AS $$
DECLARE
    v_user_record RECORD;
    v_stored_hash VARCHAR(255);
BEGIN
    -- Find user by username or email
    SELECT u.user_id, u.username, u.email, u.first_name, u.last_name, 
           u.is_active, u.password_hash
    INTO v_user_record
    FROM users u
    WHERE (u.username = p_login OR u.email = p_login)
    AND u.is_active = TRUE;
    
    -- Check if user exists
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Invalid credentials';
    END IF;
    
    -- Verify password
    IF v_user_record.password_hash != crypt(p_password, v_user_record.password_hash) THEN
        RAISE EXCEPTION 'Invalid credentials';
    END IF;
    
    -- Update last login time
    UPDATE users 
    SET last_login = current_timestamp_utc() 
    WHERE users.user_id = v_user_record.user_id;
    
    -- Return user information (excluding password hash)
    RETURN QUERY SELECT 
        v_user_record.user_id,
        v_user_record.username,
        v_user_record.email,
        v_user_record.first_name,
        v_user_record.last_name,
        v_user_record.is_active;
END;
$$ LANGUAGE plpgsql;

-- Function to change user password
CREATE OR REPLACE FUNCTION change_password(
    p_user_id INTEGER,
    p_current_password VARCHAR(255),
    p_new_password VARCHAR(255)
)
RETURNS BOOLEAN AS $$
DECLARE
    v_current_hash VARCHAR(255);
    v_new_hash VARCHAR(255);
BEGIN
    -- Validate new password
    IF LENGTH(TRIM(p_new_password)) < 8 THEN
        RAISE EXCEPTION 'New password must be at least 8 characters long';
    END IF;
    
    -- Get current password hash
    SELECT password_hash INTO v_current_hash
    FROM users
    WHERE user_id = p_user_id AND is_active = TRUE;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'User not found or inactive';
    END IF;
    
    -- Verify current password
    IF v_current_hash != crypt(p_current_password, v_current_hash) THEN
        RAISE EXCEPTION 'Current password is incorrect';
    END IF;
    
    -- Hash new password
    v_new_hash := crypt(p_new_password, gen_salt('bf', 12));
    
    -- Update password
    UPDATE users 
    SET password_hash = v_new_hash,
        last_login = current_timestamp_utc()
    WHERE user_id = p_user_id;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function to update user profile
CREATE OR REPLACE FUNCTION update_user_profile(
    p_user_id INTEGER,
    p_first_name VARCHAR(50) DEFAULT NULL,
    p_last_name VARCHAR(50) DEFAULT NULL,
    p_email VARCHAR(100) DEFAULT NULL
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Validate email format if provided
    IF p_email IS NOT NULL AND p_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
        RAISE EXCEPTION 'Invalid email format';
    END IF;
    
    -- Check if email is already taken by another user
    IF p_email IS NOT NULL AND EXISTS (
        SELECT 1 FROM users 
        WHERE email = p_email AND user_id != p_user_id
    ) THEN
        RAISE EXCEPTION 'Email already exists';
    END IF;
    
    -- Update user profile
    UPDATE users 
    SET 
        first_name = COALESCE(p_first_name, first_name),
        last_name = COALESCE(p_last_name, last_name),
        email = COALESCE(p_email, email)
    WHERE user_id = p_user_id AND is_active = TRUE;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'User not found or inactive';
    END IF;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function to deactivate user account
CREATE OR REPLACE FUNCTION deactivate_user_account(
    p_user_id INTEGER,
    p_password VARCHAR(255)
)
RETURNS BOOLEAN AS $$
DECLARE
    v_password_hash VARCHAR(255);
BEGIN
    -- Get password hash for verification
    SELECT password_hash INTO v_password_hash
    FROM users
    WHERE user_id = p_user_id AND is_active = TRUE;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'User not found or already inactive';
    END IF;
    
    -- Verify password
    IF v_password_hash != crypt(p_password, v_password_hash) THEN
        RAISE EXCEPTION 'Invalid password';
    END IF;
    
    -- Deactivate user account
    UPDATE users 
    SET is_active = FALSE
    WHERE user_id = p_user_id;
    
    -- Deactivate all user accounts
    UPDATE accounts 
    SET is_active = FALSE
    WHERE user_id = p_user_id;
    
    -- Deactivate user budgets
    UPDATE budgets 
    SET is_active = FALSE
    WHERE user_id = p_user_id;
    
    -- Deactivate user categories
    UPDATE categories 
    SET is_active = FALSE
    WHERE user_id = p_user_id;
    
    -- Deactivate recurring transactions
    UPDATE recurring_transactions 
    SET is_active = FALSE
    WHERE account_id IN (
        SELECT account_id FROM accounts WHERE user_id = p_user_id
    );
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- USER CATEGORY MANAGEMENT
-- =====================================================

-- Function to create default categories for new user
CREATE OR REPLACE FUNCTION create_default_user_categories(
    p_user_id INTEGER
)
RETURNS VOID AS $$
BEGIN
    -- Create some common personal categories based on system categories
    -- Income subcategories
    INSERT INTO categories (user_id, parent_category_id, category_name, category_type, description, is_system, is_active)
    SELECT 
        p_user_id,
        c.category_id,
        'Regular Job',
        'INCOME',
        'Primary employment income',
        FALSE,
        TRUE
    FROM categories c 
    WHERE c.category_name = 'Salary' AND c.is_system = TRUE;
    
    INSERT INTO categories (user_id, parent_category_id, category_name, category_type, description, is_system, is_active)
    SELECT 
        p_user_id,
        c.category_id,
        'Side Projects',
        'INCOME',
        'Income from side projects and gigs',
        FALSE,
        TRUE
    FROM categories c 
    WHERE c.category_name = 'Freelance' AND c.is_system = TRUE;
    
    -- Expense subcategories
    INSERT INTO categories (user_id, parent_category_id, category_name, category_type, description, is_system, is_active)
    SELECT 
        p_user_id,
        c.category_id,
        'Groceries',
        'EXPENSE',
        'Food and household items',
        FALSE,
        TRUE
    FROM categories c 
    WHERE c.category_name = 'Food' AND c.is_system = TRUE;
    
    INSERT INTO categories (user_id, parent_category_id, category_name, category_type, description, is_system, is_active)
    SELECT 
        p_user_id,
        c.category_id,
        'Restaurants',
        'EXPENSE',
        'Dining out and takeout',
        FALSE,
        TRUE
    FROM categories c 
    WHERE c.category_name = 'Food' AND c.is_system = TRUE;
    
    INSERT INTO categories (user_id, parent_category_id, category_name, category_type, description, is_system, is_active)
    SELECT 
        p_user_id,
        c.category_id,
        'Gas',
        'EXPENSE',
        'Vehicle fuel costs',
        FALSE,
        TRUE
    FROM categories c 
    WHERE c.category_name = 'Transportation' AND c.is_system = TRUE;
    
    INSERT INTO categories (user_id, parent_category_id, category_name, category_type, description, is_system, is_active)
    SELECT 
        p_user_id,
        c.category_id,
        'Car Maintenance',
        'EXPENSE',
        'Vehicle repairs and maintenance',
        FALSE,
        TRUE
    FROM categories c 
    WHERE c.category_name = 'Transportation' AND c.is_system = TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function to create custom category
CREATE OR REPLACE FUNCTION create_user_category(
    p_user_id INTEGER,
    p_category_name VARCHAR(50),
    p_category_type VARCHAR(10),
    p_description TEXT DEFAULT NULL,
    p_parent_category_id INTEGER DEFAULT NULL
)
RETURNS INTEGER AS $$
DECLARE
    v_category_id INTEGER;
BEGIN
    -- Validate category type
    IF p_category_type NOT IN ('INCOME', 'EXPENSE') THEN
        RAISE EXCEPTION 'Category type must be INCOME or EXPENSE';
    END IF;
    
    -- Validate category name
    IF LENGTH(TRIM(p_category_name)) = 0 THEN
        RAISE EXCEPTION 'Category name cannot be empty';
    END IF;
    
    -- Check if category name already exists for this user and type
    IF EXISTS (
        SELECT 1 FROM categories 
        WHERE user_id = p_user_id 
        AND category_name = p_category_name 
        AND category_type = p_category_type
    ) THEN
        RAISE EXCEPTION 'Category name already exists for this type';
    END IF;
    
    -- Validate parent category if specified
    IF p_parent_category_id IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1 FROM categories 
            WHERE category_id = p_parent_category_id 
            AND category_type = p_category_type
            AND (user_id = p_user_id OR is_system = TRUE)
        ) THEN
            RAISE EXCEPTION 'Invalid parent category or type mismatch';
        END IF;
    END IF;
    
    -- Insert new category
    INSERT INTO categories (
        user_id, parent_category_id, category_name, 
        category_type, description, is_system, is_active
    )
    VALUES (
        p_user_id, p_parent_category_id, p_category_name, 
        p_category_type, p_description, FALSE, TRUE
    )
    RETURNING category_id INTO v_category_id;
    
    RETURN v_category_id;
END;
$$ LANGUAGE plpgsql;

-- Function to update user category
CREATE OR REPLACE FUNCTION update_user_category(
    p_category_id INTEGER,
    p_user_id INTEGER,
    p_category_name VARCHAR(50) DEFAULT NULL,
    p_description TEXT DEFAULT NULL,
    p_is_active BOOLEAN DEFAULT NULL
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Validate that category belongs to user and is not a system category
    IF NOT EXISTS (
        SELECT 1 FROM categories 
        WHERE category_id = p_category_id 
        AND user_id = p_user_id 
        AND is_system = FALSE
    ) THEN
        RAISE EXCEPTION 'Category not found or cannot be modified';
    END IF;
    
    -- Check for name conflicts if updating name
    IF p_category_name IS NOT NULL AND EXISTS (
        SELECT 1 FROM categories c1
        WHERE c1.user_id = p_user_id 
        AND c1.category_name = p_category_name 
        AND c1.category_id != p_category_id
        AND c1.category_type = (
            SELECT c2.category_type FROM categories c2 WHERE c2.category_id = p_category_id
        )
    ) THEN
        RAISE EXCEPTION 'Category name already exists';
    END IF;
    
    -- Update category
    UPDATE categories 
    SET 
        category_name = COALESCE(p_category_name, category_name),
        description = COALESCE(p_description, description),
        is_active = COALESCE(p_is_active, is_active)
    WHERE category_id = p_category_id;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Function to get user categories with hierarchy
CREATE OR REPLACE FUNCTION get_user_categories(
    p_user_id INTEGER,
    p_category_type VARCHAR(10) DEFAULT NULL,
    p_include_system BOOLEAN DEFAULT TRUE
)
RETURNS TABLE(
    category_id INTEGER,
    parent_category_id INTEGER,
    category_name VARCHAR(50),
    category_type VARCHAR(10),
    description TEXT,
    is_system BOOLEAN,
    is_active BOOLEAN,
    level INTEGER,
    path TEXT
) AS $$
BEGIN
    RETURN QUERY
    WITH RECURSIVE category_tree AS (
        -- Base case: root categories (no parent)
        SELECT 
            c.category_id,
            c.parent_category_id,
            c.category_name,
            c.category_type,
            c.description,
            c.is_system,
            c.is_active,
            0 as level,
            c.category_name as path
        FROM categories c
        WHERE c.parent_category_id IS NULL
        AND (
            (c.is_system = TRUE AND p_include_system = TRUE) OR
            (c.user_id = p_user_id)
        )
        AND (p_category_type IS NULL OR c.category_type = p_category_type)
        
        UNION ALL
        
        -- Recursive case: child categories
        SELECT 
            c.category_id,
            c.parent_category_id,
            c.category_name,
            c.category_type,
            c.description,
            c.is_system,
            c.is_active,
            ct.level + 1,
            ct.path || ' > ' || c.category_name
        FROM categories c
        INNER JOIN category_tree ct ON c.parent_category_id = ct.category_id
        WHERE (
            (c.is_system = TRUE AND p_include_system = TRUE) OR
            (c.user_id = p_user_id)
        )
        AND (p_category_type IS NULL OR c.category_type = p_category_type)
    )
    SELECT * FROM category_tree
    ORDER BY category_type, path;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- HELPER FUNCTIONS
-- =====================================================

-- Function to get user summary information
CREATE OR REPLACE FUNCTION get_user_summary(p_user_id INTEGER)
RETURNS TABLE(
    user_id INTEGER,
    username VARCHAR(50),
    full_name TEXT,
    email VARCHAR(100),
    member_since DATE,
    last_login TIMESTAMP WITH TIME ZONE,
    total_accounts INTEGER,
    active_accounts INTEGER,
    total_balance DECIMAL(15,2),
    transaction_count INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        u.user_id,
        u.username,
        u.first_name || ' ' || u.last_name as full_name,
        u.email,
        u.date_created::DATE as member_since,
        u.last_login,
        COUNT(a.account_id)::INTEGER as total_accounts,
        COUNT(CASE WHEN a.is_active THEN 1 END)::INTEGER as active_accounts,
        COALESCE(SUM(CASE WHEN a.is_active THEN a.current_balance ELSE 0 END), 0) as total_balance,
        COALESCE((
            SELECT COUNT(*)::INTEGER 
            FROM transactions t 
            JOIN accounts acc ON t.account_id = acc.account_id 
            WHERE acc.user_id = p_user_id
        ), 0) as transaction_count
    FROM users u
    LEFT JOIN accounts a ON u.user_id = a.user_id
    WHERE u.user_id = p_user_id
    GROUP BY u.user_id, u.username, u.first_name, u.last_name, 
             u.email, u.date_created, u.last_login;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON FUNCTION register_user(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) IS 'Register a new user with encrypted password and default categories';
COMMENT ON FUNCTION authenticate_user(VARCHAR, VARCHAR) IS 'Authenticate user login and return user information';
COMMENT ON FUNCTION change_password(INTEGER, VARCHAR, VARCHAR) IS 'Change user password with current password verification';
COMMENT ON FUNCTION update_user_profile(INTEGER, VARCHAR, VARCHAR, VARCHAR) IS 'Update user profile information';
COMMENT ON FUNCTION deactivate_user_account(INTEGER, VARCHAR) IS 'Deactivate user account and all associated data';
COMMENT ON FUNCTION create_default_user_categories(INTEGER) IS 'Create default category structure for new users';
COMMENT ON FUNCTION create_user_category(INTEGER, VARCHAR, VARCHAR, TEXT, INTEGER) IS 'Create a custom category for user';
COMMENT ON FUNCTION update_user_category(INTEGER, INTEGER, VARCHAR, TEXT, BOOLEAN) IS 'Update user-defined category';
COMMENT ON FUNCTION get_user_categories(INTEGER, VARCHAR, BOOLEAN) IS 'Get hierarchical list of user and system categories';
COMMENT ON FUNCTION get_user_summary(INTEGER) IS 'Get comprehensive user summary with account and transaction statistics';