# Entity-Relationship Diagram Documentation

This document provides a comprehensive explanation of the database design for the Personal Finance Tracker system. It details all entities, their relationships, attributes, and the reasoning behind the normalized structure.

## Database Design Overview

**File:** `ER_Diagram.md`

**Purpose:** This document serves as the blueprint for the entire database structure, explaining how financial data is organized, related, and maintained to support a comprehensive personal finance tracking system.

**Design Philosophy:**
- **Normalization:** Structured to 3rd Normal Form (3NF) to eliminate data redundancy
- **Scalability:** Designed to handle multiple users and large transaction volumes
- **Integrity:** Ensures data consistency through proper relationships and constraints
- **Flexibility:** Supports various account types and financial scenarios
- **Security:** Implements user isolation and data protection

---

## Entity Descriptions

### 1. Users Entity
**Purpose:** Stores user account information and authentication details.

**Why It's Important:**
- Central entity that owns all financial data
- Provides user authentication and authorization
- Enables multi-user system with data isolation
- Supports user profile management

**Key Attributes Explained:**
- `user_id`: Primary key, auto-generated unique identifier
- `username`: Unique login identifier, used for authentication
- `email`: Unique contact method, used for notifications and recovery
- `password_hash`: Encrypted password storage (never store plain text)
- `first_name`, `last_name`: Personal identification for reports
- `is_active`: Soft delete flag, preserves data when users are deactivated
- `created_date`, `updated_date`: Audit trail for account lifecycle

**Business Rules:**
- Usernames must be unique across the system
- Email addresses must be unique and valid format
- Passwords must be properly hashed before storage
- Soft delete preserves financial history

### 2. Account_Types Entity
**Purpose:** Defines categories of financial accounts (checking, savings, credit card, etc.).

**Why It's Important:**
- Standardizes account categorization
- Enables proper financial reporting (assets vs liabilities)
- Supports account-specific business rules
- Allows for future expansion of account types

**Key Attributes Explained:**
- `type_id`: Primary key for account type identification
- `type_name`: Human-readable account type (e.g., "Checking Account")
- `description`: Detailed explanation of account type purpose
- `is_asset`: Critical flag determining if balances are positive (assets) or negative (liabilities)
- `is_active`: Allows deprecation of account types without data loss

**Asset vs Liability Classification:**
- **Assets (`is_asset = TRUE`):** Checking, Savings, Investment accounts
- **Liabilities (`is_asset = FALSE`):** Credit Cards, Loans, Mortgages

### 3. Accounts Entity
**Purpose:** Individual financial accounts owned by users.

**Why It's Important:**
- Represents real-world financial accounts
- Tracks account balances and history
- Enables multiple accounts per user
- Supports various currencies and account types

**Key Attributes Explained:**
- `account_id`: Primary key, unique account identifier
- `user_id`: Foreign key linking account to owner
- `type_id`: Foreign key defining account category
- `account_name`: User-defined descriptive name
- `opening_balance`: Initial account balance when created
- `current_balance`: Real-time balance (updated by triggers)
- `currency_code`: Supports multi-currency tracking (USD, EUR, etc.)
- `date_opened`: Account creation date for age calculations

**Balance Management:**
- Opening balance: Set once during account creation
- Current balance: Automatically maintained by database triggers
- Balance calculation: `current_balance = opening_balance + sum(transactions)`

### 4. Categories Entity
**Purpose:** Categorizes transactions for budgeting and reporting.

**Why It's Important:**
- Organizes spending and income into meaningful groups
- Enables budget creation by category
- Supports detailed financial analysis
- Provides consistent categorization across the system

**Key Attributes Explained:**
- `category_id`: Primary key for category identification
- `category_name`: Descriptive name (e.g., "Groceries", "Salary")
- `category_type`: Distinguishes between INCOME and EXPENSE categories
- `description`: Detailed explanation of what belongs in this category
- `is_active`: Allows category retirement without losing historical data

**Category Types:**
- **INCOME Categories:** Salary, Freelance, Investments, Gifts
- **EXPENSE Categories:** Food, Transportation, Entertainment, Utilities

### 5. Transactions Entity
**Purpose:** Records all financial transactions (income and expenses).

**Why It's Important:**
- Core entity storing all financial activity
- Basis for all balance calculations and reports
- Provides detailed transaction history
- Enables financial analysis and budgeting

**Key Attributes Explained:**
- `transaction_id`: Primary key, unique transaction identifier
- `account_id`: Links transaction to specific account
- `category_id`: Categorizes transaction for reporting
- `transaction_type`: Defines as INCOME or EXPENSE
- `amount`: Transaction amount (always positive, type determines effect)
- `description`: User-provided transaction details
- `transaction_date`: When transaction actually occurred
- `created_date`: When transaction was recorded in system

**Transaction Processing:**
- Amount is always positive (business rule enforced)
- Transaction type determines balance impact:
  - INCOME: Increases account balance (+amount)
  - EXPENSE: Decreases account balance (-amount)
- Automatic balance updates via database triggers

### 6. Budgets Entity
**Purpose:** Defines budget periods and overall budget information.

**Why It's Important:**
- Enables financial planning and spending control
- Provides framework for budget tracking
- Supports multiple budget periods (monthly, quarterly, etc.)
- Links budget goals to actual spending

**Key Attributes Explained:**
- `budget_id`: Primary key for budget identification
- `user_id`: Links budget to owner
- `budget_name`: User-defined descriptive name
- `start_date`, `end_date`: Defines budget time period
- `total_allocated`: Sum of all category allocations
- `total_spent`: Current spending against this budget
- `is_active`: Enables/disables budget without deletion

**Budget Period Flexibility:**
- Monthly budgets: start_date = first of month, end_date = last of month
- Custom periods: Any date range (vacation budgets, project budgets)
- Overlapping budgets: Allowed for different purposes

### 7. Budget_Categories Entity
**Purpose:** Links budgets to specific categories with allocated amounts.

**Why It's Important:**
- Creates many-to-many relationship between budgets and categories
- Stores specific allocation amounts per category
- Tracks actual spending vs allocated amounts
- Enables detailed budget performance analysis

**Key Attributes Explained:**
- `budget_category_id`: Primary key for this allocation
- `budget_id`: Links to specific budget
- `category_id`: Links to specific category
- `allocated_amount`: Budgeted amount for this category
- `spent_amount`: Current spending in this category (calculated field)

**Spending Calculation:**
- Automatically calculated from transactions within budget period
- Updated in real-time as transactions are added/modified
- Enables budget vs actual analysis

---

## Relationship Explanations

### 1. Users → Accounts (One-to-Many)
**Relationship:** One user can have multiple accounts, but each account belongs to exactly one user.

**Why This Design:**
- Users typically have multiple financial accounts (checking, savings, credit cards)
- Account ownership must be clearly defined for security
- Enables user-specific financial reporting
- Supports account-level permissions and access control

**Implementation:**
- `accounts.user_id` references `users.user_id`
- Foreign key constraint ensures referential integrity
- CASCADE options preserve data relationships

### 2. Account_Types → Accounts (One-to-Many)
**Relationship:** One account type can be used by multiple accounts, but each account has exactly one type.

**Why This Design:**
- Standardizes account categorization across all users
- Enables consistent reporting (all checking accounts behave similarly)
- Supports business rules specific to account types
- Allows for future account type expansion

**Implementation:**
- `accounts.type_id` references `account_types.type_id`
- Ensures all accounts have a valid type
- Prevents orphaned accounts with undefined types

### 3. Accounts → Transactions (One-to-Many)
**Relationship:** One account can have multiple transactions, but each transaction belongs to exactly one account.

**Why This Design:**
- Transactions must be recorded against specific accounts
- Enables accurate balance tracking per account
- Supports account-specific transaction history
- Maintains clear audit trail

**Implementation:**
- `transactions.account_id` references `accounts.account_id`
- Foreign key ensures transactions link to valid accounts
- Enables efficient queries for account activity

### 4. Categories → Transactions (One-to-Many)
**Relationship:** One category can be used by multiple transactions, but each transaction has exactly one category.

**Why This Design:**
- Transactions must be categorized for meaningful reporting
- Enables consistent categorization across users
- Supports category-based budgeting and analysis
- Maintains spending pattern analysis

**Implementation:**
- `transactions.category_id` references `categories.category_id`
- Ensures all transactions are properly categorized
- Enables category-based reporting and budgeting

### 5. Users → Budgets (One-to-Many)
**Relationship:** One user can have multiple budgets, but each budget belongs to exactly one user.

**Why This Design:**
- Users need multiple budgets for different periods/purposes
- Budget data must be isolated by user for security
- Enables historical budget tracking
- Supports various budgeting strategies

**Implementation:**
- `budgets.user_id` references `users.user_id`
- Ensures budget ownership and data isolation
- Enables user-specific budget management

### 6. Budgets ↔ Categories (Many-to-Many via Budget_Categories)
**Relationship:** One budget can include multiple categories, and one category can be used in multiple budgets.

**Why This Design:**
- Budgets typically span multiple spending categories
- Categories are reused across different budget periods
- Enables flexible budget structure
- Supports partial category budgeting (not all categories in every budget)

**Implementation:**
- `budget_categories` serves as junction table
- `budget_categories.budget_id` references `budgets.budget_id`
- `budget_categories.category_id` references `categories.category_id`
- Stores allocation amount specific to budget-category combination

---

## Normalization Explanation

### First Normal Form (1NF)
**Achieved by:**
- All attributes contain atomic (single) values
- No repeating groups or arrays in columns
- Each row is uniquely identified by primary key

**Example:** Instead of storing multiple account numbers in one field, each account is a separate row.

### Second Normal Form (2NF)
**Achieved by:**
- All non-key attributes are fully dependent on the primary key
- Elimination of partial dependencies
- Proper table separation based on functional dependencies

**Example:** Transaction details depend on transaction_id, not partially on account_id + date.

### Third Normal Form (3NF)
**Achieved by:**
- Elimination of transitive dependencies
- Non-key attributes depend only on primary key, not on other non-key attributes
- Separate lookup tables for reference data

**Example:** Account type information stored in separate account_types table, not repeated in accounts table.

---

## Data Integrity Measures

### Primary Keys
- Ensure unique identification of each record
- Enable efficient indexing and lookups
- Support referential integrity

### Foreign Keys
- Maintain relationships between tables
- Prevent orphaned records
- Enable cascading updates/deletes where appropriate

### Check Constraints
- Enforce business rules at database level
- Validate data ranges and formats
- Ensure data quality

### Unique Constraints
- Prevent duplicate usernames and emails
- Ensure account name uniqueness per user
- Maintain data consistency

---

## Scalability Considerations

### Indexing Strategy
- Primary keys automatically indexed
- Foreign keys indexed for join performance
- Date fields indexed for time-based queries
- Composite indexes for common query patterns

### Partitioning Opportunities
- Transaction table can be partitioned by date
- User data can be partitioned for multi-tenancy
- Archive old data to maintain performance

### Performance Optimization
- Triggers for real-time balance calculations
- Views for common reporting queries
- Stored procedures for complex operations
- Proper normalization reduces data redundancy

---

## Security Design

### User Data Isolation
- Row-level security policies
- User-based data access controls
- Account ownership verification

### Audit Trails
- Created/updated timestamps on all tables
- Soft delete preserves historical data
- Transaction immutability (updates create new records)

### Access Control
- Role-based permissions
- Stored procedure security
- View-based data access

---

## Future Extensibility

### Additional Entity Potential
- **Transfers:** Account-to-account money transfers
- **Investments:** Stock/bond tracking
- **Goals:** Savings goals and progress
- **Recurring Transactions:** Automatic transaction templates
- **Tags:** Additional transaction categorization

### Relationship Extensions
- **Users ↔ Users:** Family account sharing
- **Accounts ↔ Accounts:** Linked accounts (checking/savings)
- **Categories ↔ Categories:** Category hierarchies

### Business Rule Enhancements
- Multi-currency conversion
- Investment performance tracking
- Advanced budgeting algorithms
- Financial goal progress tracking

This ER diagram serves as the foundation for a robust, scalable personal finance management system that can grow with user needs while maintaining data integrity and performance.