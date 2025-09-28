# Stored Procedures Documentation

This directory contains PostgreSQL stored procedures that provide the core business logic for the Personal Finance Tracker system. These procedures handle user management, account operations, transaction processing, and budget management with proper validation and error handling.

## Overview

All procedures include:
- Input validation and error handling
- Transaction safety with ROLLBACK on errors
- Detailed logging and audit trails
- Business rule enforcement
- Security checks and user permissions

---

## File Details

### user_management.sql

**Purpose:** Handles all user account operations including registration, authentication, and profile management.

**What it does:**
- User registration with validation
- Secure password authentication
- Profile updates and maintenance
- User account deactivation
- Email uniqueness verification

**Procedures Included:**

#### 1. CreateUser()
Creates a new user account with validation.
```sql
-- Usage Example:
CALL CreateUser(
    p_username => 'john_doe',
    p_email => 'john@example.com',
    p_password_hash => '$2a$12$hash...',
    p_first_name => 'John',
    p_last_name => 'Doe'
);
```

**Parameters:**
- `p_username` (VARCHAR) - Unique username
- `p_email` (VARCHAR) - Valid email address
- `p_password_hash` (VARCHAR) - Hashed password
- `p_first_name` (VARCHAR) - User's first name
- `p_last_name` (VARCHAR) - User's last name

**Validation:**
- Username uniqueness
- Email format and uniqueness
- Required field validation
- Password hash format

#### 2. AuthenticateUser()
Validates user login credentials.
```sql
-- Usage Example:
CALL AuthenticateUser(
    p_username => 'john_doe',
    p_password_hash => '$2a$12$hash...'
);
```

#### 3. UpdateUser()
Updates user profile information.
```sql
-- Usage Example:
CALL UpdateUser(
    p_user_id => 1,
    p_email => 'newemail@example.com',
    p_first_name => 'Jonathan'
);
```

#### 4. DeleteUser()
Soft deletes a user account (preserves data).
```sql
-- Usage Example:
CALL DeleteUser(p_user_id => 1);
```

**Error Handling:**
- Duplicate username/email detection
- Invalid user ID handling
- Constraint violation management
- Graceful error messages

---

### account_operations.sql

**Purpose:** Manages financial accounts including creation, updates, and account relationships.

**What it does:**
- Creates new financial accounts
- Updates account information
- Manages account types and categories
- Handles account closure and reactivation
- Validates account relationships

**Procedures Included:**

#### 1. CreateAccount()
Creates a new financial account for a user.
```sql
-- Usage Example:
CALL CreateAccount(
    p_user_id => 1,
    p_account_name => 'Chase Checking',
    p_type_id => 1,
    p_opening_balance => 1500.00,
    p_currency_code => 'USD'
);
```

**Parameters:**
- `p_user_id` (INTEGER) - Owner's user ID
- `p_account_name` (VARCHAR) - Descriptive account name
- `p_type_id` (INTEGER) - Account type reference
- `p_opening_balance` (DECIMAL) - Initial balance
- `p_currency_code` (VARCHAR) - Currency (USD, EUR, etc.)

**Business Rules:**
- Users can have multiple accounts
- Account names must be unique per user
- Opening balance validation based on account type
- Currency code validation

#### 2. UpdateAccount()
Updates account information and settings.
```sql
-- Usage Example:
CALL UpdateAccount(
    p_account_id => 1,
    p_account_name => 'Chase Primary Checking',
    p_currency_code => 'USD'
);
```

#### 3. DeleteAccount()
Closes an account (soft delete with balance validation).
```sql
-- Usage Example:
CALL DeleteAccount(p_account_id => 1);
```

#### 4. GetUserAccounts()
Retrieves all accounts for a specific user.
```sql
-- Usage Example:
CALL GetUserAccounts(p_user_id => 1);
```

**Validation Features:**
- Account ownership verification
- Balance consistency checks
- Account type compatibility
- Currency validation

---

### transaction_operations.sql

**Purpose:** Handles all financial transaction processing with automatic balance updates and validation.

**What it does:**
- Records income and expense transactions
- Processes account transfers
- Updates account balances automatically
- Validates transaction rules
- Maintains transaction history

**Procedures Included:**

#### 1. CreateTransaction()
Records a new financial transaction.
```sql
-- Usage Example:
CALL CreateTransaction(
    p_account_id => 1,
    p_category_id => 5,
    p_transaction_type => 'EXPENSE',
    p_amount => 45.99,
    p_description => 'Grocery shopping at Walmart',
    p_transaction_date => '2025-09-18'
);
```

**Parameters:**
- `p_account_id` (INTEGER) - Account receiving/sending money
- `p_category_id` (INTEGER) - Transaction category
- `p_transaction_type` (VARCHAR) - 'INCOME' or 'EXPENSE'
- `p_amount` (DECIMAL) - Transaction amount (positive)
- `p_description` (VARCHAR) - Transaction description
- `p_transaction_date` (DATE) - When transaction occurred

**Automatic Features:**
- Balance updates via triggers
- Transaction categorization
- Audit trail creation
- Duplicate detection

#### 2. UpdateTransaction()
Modifies an existing transaction (with balance recalculation).
```sql
-- Usage Example:
CALL UpdateTransaction(
    p_transaction_id => 1,
    p_amount => 47.50,
    p_description => 'Grocery shopping at Walmart + tax'
);
```

#### 3. DeleteTransaction()
Removes a transaction and adjusts balances.
```sql
-- Usage Example:
CALL DeleteTransaction(p_transaction_id => 1);
```

#### 4. GetTransactionHistory()
Retrieves transaction history with filtering options.
```sql
-- Usage Example:
CALL GetTransactionHistory(
    p_account_id => 1,
    p_start_date => '2025-09-01',
    p_end_date => '2025-09-30',
    p_category_id => NULL
);
```

**Business Logic:**
- Transaction type validation
- Amount positivity checks
- Date range validation
- Category compatibility verification
- Balance calculation integrity

---

### budget_management.sql

**Purpose:** Provides comprehensive budget planning, monitoring, and analysis functionality.

**What it does:**
- Creates budget plans with category allocations
- Monitors spending against budgets
- Provides budget performance analysis
- Tracks budget periods and cycles
- Generates budget recommendations

**Procedures Included:**

#### 1. CreateBudget()
Creates a new budget with category allocations.
```sql
-- Usage Example:
CALL CreateBudget(
    p_user_id => 1,
    p_budget_name => 'September 2025 Budget',
    p_start_date => '2025-09-01',
    p_end_date => '2025-09-30',
    p_categories_json => '[
        {"category_id": 1, "allocated_amount": 500.00},
        {"category_id": 2, "allocated_amount": 200.00}
    ]'
);
```

**Parameters:**
- `p_user_id` (INTEGER) - Budget owner
- `p_budget_name` (VARCHAR) - Descriptive budget name
- `p_start_date` (DATE) - Budget period start
- `p_end_date` (DATE) - Budget period end
- `p_categories_json` (JSONB) - Category allocations array

**Features:**
- Multi-category budget allocation
- Flexible date periods
- JSON-based category configuration
- Budget validation rules

#### 2. UpdateBudget()
Updates budget information and allocations.
```sql
-- Usage Example:
CALL UpdateBudget(
    p_budget_id => 1,
    p_budget_name => 'September 2025 Revised Budget',
    p_categories_json => '[
        {"category_id": 1, "allocated_amount": 550.00}
    ]'
);
```

#### 3. CheckBudgetStatus()
Monitors current budget performance.
```sql
-- Usage Example:
CALL CheckBudgetStatus(p_budget_id => 1);
```

#### 4. GetBudgetAnalysis()
Provides detailed budget analysis and recommendations.
```sql
-- Usage Example:
CALL GetBudgetAnalysis(
    p_user_id => 1,
    p_month => 9,
    p_year => 2025
);
```

**Analysis Features:**
- Spending vs. allocation comparison
- Over/under budget calculations
- Category performance metrics
- Trend analysis
- Predictive spending alerts

**JSON Structure for Categories:**
```json
[
    {
        "category_id": 1,
        "allocated_amount": 500.00
    },
    {
        "category_id": 2,
        "allocated_amount": 200.00
    }
]
```

---

## Usage Guidelines

### Error Handling
All procedures include comprehensive error handling:
- Input validation with descriptive error messages
- Transaction rollback on failures
- Logging of error conditions
- User-friendly error reporting

### Security Considerations
- User ownership validation
- Permission-based access control
- SQL injection prevention
- Data sanitization

### Performance Tips
- Use appropriate indexes (created in schema)
- Batch operations when possible
- Avoid unnecessary procedure calls
- Monitor execution plans

### Testing Procedures

```sql
-- Test user creation
CALL CreateUser('test_user', 'test@example.com', 'hash123', 'Test', 'User');

-- Test account creation
CALL CreateAccount(1, 'Test Account', 1, 1000.00, 'USD');

-- Test transaction creation
CALL CreateTransaction(1, 1, 'EXPENSE', 50.00, 'Test transaction', CURRENT_DATE);

-- Test budget creation
CALL CreateBudget(1, 'Test Budget', CURRENT_DATE, CURRENT_DATE + INTERVAL '1 month', 
                  '[{"category_id": 1, "allocated_amount": 500.00}]');
```

## Dependencies

These procedures require:
1. Database schema (tables, indexes, constraints)
2. Proper user permissions
3. Valid reference data (account types, categories)
4. PostgreSQL 12+ with JSONB support