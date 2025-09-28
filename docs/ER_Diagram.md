# Entity-Relationship Diagram - Personal Finance Tracker

## Entities and Attributes

### 1. Users
**Primary Entity for system users**
- user_id (PK) - SERIAL, unique identifier
- username - VARCHAR(50), unique username
- email - VARCHAR(100), unique email address  
- password_hash - VARCHAR(255), encrypted password
- first_name - VARCHAR(50), user's first name
- last_name - VARCHAR(50), user's last name
- date_created - TIMESTAMP, account creation date
- last_login - TIMESTAMP, last login time
- is_active - BOOLEAN, account status

### 2. Account_Types
**Lookup table for different account types**
- type_id (PK) - SERIAL, unique identifier
- type_name - VARCHAR(30), account type name
- description - TEXT, detailed description
- Examples: Checking, Savings, Credit Card, Investment, Cash

### 3. Accounts
**User's financial accounts**
- account_id (PK) - SERIAL, unique identifier
- user_id (FK) - References Users(user_id)
- type_id (FK) - References Account_Types(type_id)
- account_name - VARCHAR(100), user-defined account name
- account_number - VARCHAR(50), masked account number
- bank_name - VARCHAR(100), financial institution
- current_balance - DECIMAL(15,2), current account balance
- opening_balance - DECIMAL(15,2), initial balance
- date_opened - DATE, account opening date
- is_active - BOOLEAN, account status
- notes - TEXT, additional notes

### 4. Categories
**Transaction categorization system**
- category_id (PK) - SERIAL, unique identifier
- user_id (FK) - References Users(user_id), NULL for system categories
- parent_category_id (FK) - References Categories(category_id), for subcategories
- category_name - VARCHAR(50), category name
- category_type - VARCHAR(10), 'INCOME' or 'EXPENSE'
- description - TEXT, category description
- is_system - BOOLEAN, system-defined vs user-defined
- is_active - BOOLEAN, category status

### 5. Transactions
**Core financial transactions**
- transaction_id (PK) - SERIAL, unique identifier
- account_id (FK) - References Accounts(account_id)
- category_id (FK) - References Categories(category_id)
- transaction_type - VARCHAR(10), 'INCOME' or 'EXPENSE'
- amount - DECIMAL(15,2), transaction amount (positive)
- description - VARCHAR(200), transaction description
- transaction_date - DATE, when transaction occurred
- created_date - TIMESTAMP, when record was created
- reference_number - VARCHAR(50), check number, confirmation code, etc.
- notes - TEXT, additional transaction notes
- is_recurring - BOOLEAN, indicates if part of recurring series

### 6. Recurring_Transactions
**Template for recurring transactions**
- recurring_id (PK) - SERIAL, unique identifier
- account_id (FK) - References Accounts(account_id)
- category_id (FK) - References Categories(category_id)
- transaction_type - VARCHAR(10), 'INCOME' or 'EXPENSE'
- amount - DECIMAL(15,2), transaction amount
- description - VARCHAR(200), transaction description
- frequency - VARCHAR(20), 'DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY'
- start_date - DATE, when recurring series begins
- end_date - DATE, when recurring series ends (NULL for indefinite)
- next_due_date - DATE, next scheduled transaction
- is_active - BOOLEAN, series status

### 7. Budgets
**Budget planning and tracking**
- budget_id (PK) - SERIAL, unique identifier
- user_id (FK) - References Users(user_id)
- budget_name - VARCHAR(100), user-defined budget name
- budget_period - VARCHAR(20), 'WEEKLY', 'MONTHLY', 'QUARTERLY', 'YEARLY'
- start_date - DATE, budget period start
- end_date - DATE, budget period end
- total_budget - DECIMAL(15,2), total budget amount
- is_active - BOOLEAN, budget status

### 8. Budget_Categories
**Category-specific budget allocations**
- budget_category_id (PK) - SERIAL, unique identifier
- budget_id (FK) - References Budgets(budget_id)
- category_id (FK) - References Categories(category_id)
- allocated_amount - DECIMAL(15,2), budgeted amount for category
- spent_amount - DECIMAL(15,2), actual spent amount (calculated)
- notes - TEXT, category-specific budget notes

### 9. Transfers
**Money transfers between accounts**
- transfer_id (PK) - SERIAL, unique identifier
- from_account_id (FK) - References Accounts(account_id)
- to_account_id (FK) - References Accounts(account_id)
- amount - DECIMAL(15,2), transfer amount
- transfer_date - DATE, when transfer occurred
- description - VARCHAR(200), transfer description
- fee_amount - DECIMAL(10,2), transfer fee if applicable
- reference_number - VARCHAR(50), confirmation or reference number

## Relationships

### One-to-Many Relationships
1. **Users → Accounts** (1:N)
   - One user can have multiple accounts
   - Each account belongs to exactly one user

2. **Users → Categories** (1:N)
   - One user can create multiple custom categories
   - Each custom category belongs to one user (system categories have NULL user_id)

3. **Users → Budgets** (1:N)
   - One user can have multiple budgets
   - Each budget belongs to exactly one user

4. **Account_Types → Accounts** (1:N)
   - One account type can be used by multiple accounts
   - Each account has exactly one type

5. **Accounts → Transactions** (1:N)
   - One account can have multiple transactions
   - Each transaction belongs to exactly one account

6. **Categories → Transactions** (1:N)
   - One category can be used by multiple transactions
   - Each transaction has exactly one category

7. **Categories → Categories** (1:N) - Self-referencing
   - One category can have multiple subcategories
   - Each subcategory has at most one parent category

8. **Accounts → Recurring_Transactions** (1:N)
   - One account can have multiple recurring transactions
   - Each recurring transaction belongs to exactly one account

9. **Categories → Recurring_Transactions** (1:N)
   - One category can be used by multiple recurring transactions
   - Each recurring transaction has exactly one category

10. **Budgets → Budget_Categories** (1:N)
    - One budget can have multiple category allocations
    - Each budget category belongs to exactly one budget

11. **Categories → Budget_Categories** (1:N)
    - One category can be used in multiple budgets
    - Each budget category references exactly one category

12. **Accounts → Transfers (From)** (1:N)
    - One account can be the source of multiple transfers
    - Each transfer has exactly one source account

13. **Accounts → Transfers (To)** (1:N)
    - One account can be the destination of multiple transfers
    - Each transfer has exactly one destination account

## Business Rules and Constraints

1. **Users**:
   - Username and email must be unique
   - Password must be hashed before storage
   - Users cannot be deleted if they have associated data

2. **Accounts**:
   - Account names must be unique per user
   - Current balance is automatically calculated
   - Credit card accounts may have negative balances
   - Deleted accounts must be marked inactive, not removed

3. **Transactions**:
   - Amount must be positive (direction indicated by transaction_type)
   - Transaction date cannot be in the future
   - Must belong to an active account
   - Category must match transaction type (income/expense)

4. **Categories**:
   - System categories cannot be deleted or modified
   - User categories can only be used by their owner
   - Parent categories cannot be deleted if they have subcategories
   - Category type (INCOME/EXPENSE) must be consistent with usage

5. **Budgets**:
   - Budget periods cannot overlap for the same user
   - Allocated amounts in budget categories cannot exceed total budget
   - End date must be after start date
   - Spent amounts are calculated, not manually entered

6. **Transfers**:
   - From and to accounts cannot be the same
   - Both accounts must belong to the same user
   - Transfer amount must be positive
   - Transfer date cannot be in the future

## Normalization Analysis

### First Normal Form (1NF)
- All tables have atomic values
- No repeating groups
- Each row is unique (primary keys established)

### Second Normal Form (2NF)
- All non-key attributes are fully functionally dependent on primary keys
- No partial dependencies exist

### Third Normal Form (3NF)
- No transitive dependencies
- Account_Types separated from Accounts
- Categories support hierarchical structure
- Budget_Categories provides many-to-many resolution between Budgets and Categories

## Indexing Strategy

### Primary Indexes
- All primary keys automatically indexed

### Foreign Key Indexes
- All foreign key columns indexed for join performance

### Query-Specific Indexes
- Transactions: (account_id, transaction_date) - for account statements
- Transactions: (category_id, transaction_date) - for category analysis
- Budget_Categories: (budget_id, category_id) - for budget reporting
- Users: (email) - for login operations
- Accounts: (user_id, is_active) - for user's active accounts