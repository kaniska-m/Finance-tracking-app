-- =====================================================
-- Personal Finance Tracker - Table Creation Script
-- =====================================================
-- This script creates all tables for the Personal Finance Tracker
-- Tables are created in dependency order to avoid foreign key issues
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- 1. USERS TABLE
-- =====================================================
CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email email_address UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    date_created TIMESTAMP WITH TIME ZONE DEFAULT current_timestamp_utc() NOT NULL,
    last_login TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    
    -- Constraints
    CONSTRAINT chk_users_names CHECK (
        LENGTH(TRIM(first_name)) > 0 AND 
        LENGTH(TRIM(last_name)) > 0
    ),
    CONSTRAINT chk_users_username CHECK (
        LENGTH(TRIM(username)) >= 3 AND
        username ~ '^[a-zA-Z0-9_]+$'
    )
);

COMMENT ON TABLE users IS 'System users with authentication and profile information';
COMMENT ON COLUMN users.password_hash IS 'Encrypted password using pgcrypto';
COMMENT ON COLUMN users.date_created IS 'Account creation timestamp in UTC';
COMMENT ON COLUMN users.last_login IS 'Last successful login timestamp';

-- =====================================================
-- 2. ACCOUNT TYPES TABLE
-- =====================================================
CREATE TABLE account_types (
    type_id SERIAL PRIMARY KEY,
    type_name VARCHAR(30) UNIQUE NOT NULL,
    description TEXT,
    allows_negative_balance BOOLEAN DEFAULT FALSE NOT NULL,
    is_asset BOOLEAN DEFAULT TRUE NOT NULL,
    
    -- Constraints
    CONSTRAINT chk_account_types_name CHECK (LENGTH(TRIM(type_name)) > 0)
);

COMMENT ON TABLE account_types IS 'Lookup table for different types of financial accounts';
COMMENT ON COLUMN account_types.allows_negative_balance IS 'True for credit cards, lines of credit, etc.';
COMMENT ON COLUMN account_types.is_asset IS 'True for assets (checking, savings), false for liabilities (credit cards)';

-- Insert default account types
INSERT INTO account_types (type_name, description, allows_negative_balance, is_asset) VALUES 
('Checking', 'Standard checking account for daily transactions', FALSE, TRUE),
('Savings', 'Interest-bearing savings account', FALSE, TRUE),
('Credit Card', 'Credit card account with revolving credit', TRUE, FALSE),
('Investment', 'Investment account for stocks, bonds, mutual funds', FALSE, TRUE),
('Cash', 'Physical cash on hand', FALSE, TRUE),
('Money Market', 'High-yield money market account', FALSE, TRUE),
('Certificate of Deposit', 'Time-locked certificate of deposit', FALSE, TRUE),
('Line of Credit', 'Personal or business line of credit', TRUE, FALSE),
('Loan', 'Personal, auto, or other installment loan', TRUE, FALSE),
('Retirement', '401k, IRA, or other retirement account', FALSE, TRUE);

-- =====================================================
-- 3. ACCOUNTS TABLE
-- =====================================================
CREATE TABLE accounts (
    account_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    type_id INTEGER NOT NULL REFERENCES account_types(type_id) ON DELETE RESTRICT,
    account_name VARCHAR(100) NOT NULL,
    account_number VARCHAR(50),
    bank_name VARCHAR(100),
    current_balance money_amount DEFAULT 0.00 NOT NULL,
    opening_balance money_amount DEFAULT 0.00 NOT NULL,
    date_opened DATE DEFAULT CURRENT_DATE NOT NULL,
    date_created TIMESTAMP WITH TIME ZONE DEFAULT current_timestamp_utc() NOT NULL,
    is_active account_status DEFAULT TRUE NOT NULL,
    notes TEXT,
    
    -- Constraints
    CONSTRAINT chk_accounts_name CHECK (LENGTH(TRIM(account_name)) > 0),
    CONSTRAINT chk_accounts_date_opened CHECK (date_opened <= CURRENT_DATE),
    CONSTRAINT uq_accounts_user_name UNIQUE (user_id, account_name)
);

COMMENT ON TABLE accounts IS 'User financial accounts (checking, savings, credit cards, etc.)';
COMMENT ON COLUMN accounts.current_balance IS 'Current account balance, updated by triggers';
COMMENT ON COLUMN accounts.opening_balance IS 'Initial account balance when opened';
COMMENT ON COLUMN accounts.account_number IS 'Masked or partial account number for reference';

-- =====================================================
-- 4. CATEGORIES TABLE (Hierarchical)
-- =====================================================
CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(user_id) ON DELETE CASCADE,
    parent_category_id INTEGER REFERENCES categories(category_id) ON DELETE RESTRICT,
    category_name VARCHAR(50) NOT NULL,
    category_type transaction_type NOT NULL,
    description TEXT,
    is_system BOOLEAN DEFAULT FALSE NOT NULL,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    
    -- Constraints
    CONSTRAINT chk_categories_name CHECK (LENGTH(TRIM(category_name)) > 0),
    CONSTRAINT chk_categories_user_system CHECK (
        (is_system = TRUE AND user_id IS NULL) OR 
        (is_system = FALSE AND user_id IS NOT NULL)
    ),
    CONSTRAINT uq_categories_user_name UNIQUE (user_id, category_name, category_type)
);

COMMENT ON TABLE categories IS 'Hierarchical transaction categories (system and user-defined)';
COMMENT ON COLUMN categories.user_id IS 'NULL for system categories, user_id for custom categories';
COMMENT ON COLUMN categories.parent_category_id IS 'Self-reference for subcategories';
COMMENT ON COLUMN categories.is_system IS 'True for system-defined categories that cannot be deleted';

-- Insert default system categories
INSERT INTO categories (category_name, category_type, description, is_system, user_id) VALUES 
-- Income Categories
('Salary', 'INCOME', 'Regular employment income', TRUE, NULL),
('Freelance', 'INCOME', 'Freelance and contract work', TRUE, NULL),
('Investment Income', 'INCOME', 'Dividends, interest, capital gains', TRUE, NULL),
('Business Income', 'INCOME', 'Income from business operations', TRUE, NULL),
('Other Income', 'INCOME', 'Miscellaneous income sources', TRUE, NULL),
-- Expense Categories
('Housing', 'EXPENSE', 'Rent, mortgage, utilities, maintenance', TRUE, NULL),
('Transportation', 'EXPENSE', 'Car payments, gas, public transit', TRUE, NULL),
('Food', 'EXPENSE', 'Groceries, restaurants, dining out', TRUE, NULL),
('Utilities', 'EXPENSE', 'Electric, gas, water, internet, phone', TRUE, NULL),
('Healthcare', 'EXPENSE', 'Medical, dental, insurance, medications', TRUE, NULL),
('Entertainment', 'EXPENSE', 'Movies, games, hobbies, recreation', TRUE, NULL),
('Shopping', 'EXPENSE', 'Clothing, electronics, personal items', TRUE, NULL),
('Education', 'EXPENSE', 'Tuition, books, courses, training', TRUE, NULL),
('Insurance', 'EXPENSE', 'Auto, health, life, property insurance', TRUE, NULL),
('Debt Payments', 'EXPENSE', 'Credit card, loan, mortgage payments', TRUE, NULL),
('Savings', 'EXPENSE', 'Transfers to savings accounts', TRUE, NULL),
('Taxes', 'EXPENSE', 'Income tax, property tax, other taxes', TRUE, NULL),
('Other Expenses', 'EXPENSE', 'Miscellaneous expenses', TRUE, NULL);

-- =====================================================
-- 5. TRANSACTIONS TABLE
-- =====================================================
CREATE TABLE transactions (
    transaction_id SERIAL PRIMARY KEY,
    account_id INTEGER NOT NULL REFERENCES accounts(account_id) ON DELETE RESTRICT,
    category_id INTEGER NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    transaction_type transaction_type NOT NULL,
    amount positive_money NOT NULL,
    description VARCHAR(200) NOT NULL,
    transaction_date DATE NOT NULL,
    created_date TIMESTAMP WITH TIME ZONE DEFAULT current_timestamp_utc() NOT NULL,
    modified_date TIMESTAMP WITH TIME ZONE DEFAULT current_timestamp_utc() NOT NULL,
    reference_number VARCHAR(50) DEFAULT generate_reference_number(),
    notes TEXT,
    is_recurring BOOLEAN DEFAULT FALSE NOT NULL,
    
    -- Constraints
    CONSTRAINT chk_transactions_description CHECK (LENGTH(TRIM(description)) > 0),
    CONSTRAINT chk_transactions_date CHECK (transaction_date <= CURRENT_DATE + INTERVAL '1 day'),
    CONSTRAINT chk_transactions_amount CHECK (amount > 0)
);

COMMENT ON TABLE transactions IS 'All financial transactions (income and expenses)';
COMMENT ON COLUMN transactions.amount IS 'Always positive; direction determined by transaction_type';
COMMENT ON COLUMN transactions.reference_number IS 'Auto-generated or user-provided reference';
COMMENT ON COLUMN transactions.is_recurring IS 'True if part of a recurring transaction series';

-- =====================================================
-- 6. RECURRING TRANSACTIONS TABLE
-- =====================================================
CREATE TABLE recurring_transactions (
    recurring_id SERIAL PRIMARY KEY,
    account_id INTEGER NOT NULL REFERENCES accounts(account_id) ON DELETE CASCADE,
    category_id INTEGER NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    transaction_type transaction_type NOT NULL,
    amount positive_money NOT NULL,
    description VARCHAR(200) NOT NULL,
    frequency frequency_type NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE,
    next_due_date DATE NOT NULL,
    last_processed_date DATE,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    created_date TIMESTAMP WITH TIME ZONE DEFAULT current_timestamp_utc() NOT NULL,
    notes TEXT,
    
    -- Constraints
    CONSTRAINT chk_recurring_description CHECK (LENGTH(TRIM(description)) > 0),
    CONSTRAINT chk_recurring_dates CHECK (
        start_date <= next_due_date AND 
        (end_date IS NULL OR end_date >= start_date)
    ),
    CONSTRAINT chk_recurring_amount CHECK (amount > 0)
);

COMMENT ON TABLE recurring_transactions IS 'Templates for automatically recurring transactions';
COMMENT ON COLUMN recurring_transactions.next_due_date IS 'Next scheduled transaction date';
COMMENT ON COLUMN recurring_transactions.last_processed_date IS 'Last date transaction was automatically created';

-- =====================================================
-- 7. BUDGETS TABLE
-- =====================================================
CREATE TABLE budgets (
    budget_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    budget_name VARCHAR(100) NOT NULL,
    budget_period budget_period_type NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    total_budget positive_money NOT NULL,
    created_date TIMESTAMP WITH TIME ZONE DEFAULT current_timestamp_utc() NOT NULL,
    is_active BOOLEAN DEFAULT TRUE NOT NULL,
    notes TEXT,
    
    -- Constraints
    CONSTRAINT chk_budgets_name CHECK (LENGTH(TRIM(budget_name)) > 0),
    CONSTRAINT chk_budgets_dates CHECK (end_date > start_date),
    CONSTRAINT chk_budgets_amount CHECK (total_budget > 0),
    CONSTRAINT uq_budgets_user_period UNIQUE (user_id, start_date, end_date)
);

COMMENT ON TABLE budgets IS 'User budget periods with total allocation amounts';
COMMENT ON COLUMN budgets.budget_period IS 'Duration type (weekly, monthly, quarterly, yearly)';
COMMENT ON COLUMN budgets.total_budget IS 'Total amount allocated for this budget period';

-- =====================================================
-- 8. BUDGET CATEGORIES TABLE
-- =====================================================
CREATE TABLE budget_categories (
    budget_category_id SERIAL PRIMARY KEY,
    budget_id INTEGER NOT NULL REFERENCES budgets(budget_id) ON DELETE CASCADE,
    category_id INTEGER NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    allocated_amount positive_money NOT NULL,
    spent_amount money_amount DEFAULT 0.00 NOT NULL,
    notes TEXT,
    
    -- Constraints
    CONSTRAINT chk_budget_categories_allocated CHECK (allocated_amount > 0),
    CONSTRAINT uq_budget_categories UNIQUE (budget_id, category_id)
);

COMMENT ON TABLE budget_categories IS 'Category-specific budget allocations and spending tracking';
COMMENT ON COLUMN budget_categories.spent_amount IS 'Calculated amount spent in this category for budget period';
COMMENT ON COLUMN budget_categories.allocated_amount IS 'Amount budgeted for this category';

-- =====================================================
-- 9. TRANSFERS TABLE
-- =====================================================
CREATE TABLE transfers (
    transfer_id SERIAL PRIMARY KEY,
    from_account_id INTEGER NOT NULL REFERENCES accounts(account_id) ON DELETE RESTRICT,
    to_account_id INTEGER NOT NULL REFERENCES accounts(account_id) ON DELETE RESTRICT,
    amount positive_money NOT NULL,
    transfer_date DATE NOT NULL,
    description VARCHAR(200) NOT NULL,
    fee_amount money_amount DEFAULT 0.00 NOT NULL,
    reference_number VARCHAR(50) DEFAULT generate_reference_number(),
    created_date TIMESTAMP WITH TIME ZONE DEFAULT current_timestamp_utc() NOT NULL,
    notes TEXT,
    
    -- Constraints
    CONSTRAINT chk_transfers_accounts CHECK (from_account_id != to_account_id),
    CONSTRAINT chk_transfers_amount CHECK (amount > 0),
    CONSTRAINT chk_transfers_fee CHECK (fee_amount >= 0),
    CONSTRAINT chk_transfers_date CHECK (transfer_date <= CURRENT_DATE + INTERVAL '1 day'),
    CONSTRAINT chk_transfers_description CHECK (LENGTH(TRIM(description)) > 0)
);

COMMENT ON TABLE transfers IS 'Money transfers between user accounts';
COMMENT ON COLUMN transfers.fee_amount IS 'Transfer fee charged by financial institution';
COMMENT ON COLUMN transfers.reference_number IS 'Bank confirmation or reference number';

-- =====================================================
-- 10. AUDIT LOG TABLE
-- =====================================================
CREATE TABLE audit_log (
    log_id SERIAL PRIMARY KEY,
    table_name VARCHAR(50) NOT NULL,
    operation VARCHAR(10) NOT NULL, -- INSERT, UPDATE, DELETE
    record_id INTEGER NOT NULL,
    user_id INTEGER REFERENCES users(user_id),
    old_values JSONB,
    new_values JSONB,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT current_timestamp_utc() NOT NULL,
    
    -- Constraints
    CONSTRAINT chk_audit_operation CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE'))
);

COMMENT ON TABLE audit_log IS 'Audit trail for all data changes';
COMMENT ON COLUMN audit_log.old_values IS 'JSON representation of record before change';
COMMENT ON COLUMN audit_log.new_values IS 'JSON representation of record after change';

-- =====================================================
-- Row Level Security Setup
-- =====================================================

-- Enable RLS on user-specific tables
ALTER TABLE accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE recurring_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE budget_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE transfers ENABLE ROW LEVEL SECURITY;

-- Note: RLS policies will be defined in a separate script