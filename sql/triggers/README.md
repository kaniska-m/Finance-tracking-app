# Database Triggers Documentation

This file contains PostgreSQL triggers that automatically maintain data consistency, calculate account balances, and enforce business rules in real-time. Triggers execute automatically when specific database events occur, ensuring data integrity without manual intervention.

## Overview

**File:** `balance_triggers.sql`

**Purpose:** Automatically maintains accurate account balances by responding to transaction changes (INSERT, UPDATE, DELETE) in real-time.

**Why Triggers Are Important:**
- **Data Consistency:** Ensures account balances are always accurate
- **Real-time Updates:** Balance changes happen immediately with transactions
- **Error Prevention:** Eliminates manual balance calculation errors
- **Performance:** Faster than recalculating balances from scratch
- **Audit Trail:** Maintains complete history of balance changes

---

## Trigger Details

### 1. update_account_balance_on_insert

**Purpose:** Updates account balance when a new transaction is added.

**Triggered By:** `INSERT` operations on the `transactions` table

**What It Does:**
- Calculates the balance impact of the new transaction
- Updates the corresponding account's current_balance
- Handles both INCOME (+) and EXPENSE (-) transactions
- Logs the balance change for audit purposes

**Logic:**
```sql
-- For INCOME transactions: Add amount to balance
-- For EXPENSE transactions: Subtract amount from balance
UPDATE accounts 
SET current_balance = current_balance + 
    CASE 
        WHEN NEW.transaction_type = 'INCOME' THEN NEW.amount
        WHEN NEW.transaction_type = 'EXPENSE' THEN -NEW.amount
        ELSE 0
    END,
    updated_date = CURRENT_TIMESTAMP
WHERE account_id = NEW.account_id;
```

**Example Scenario:**
```sql
-- Initial account balance: $1,000.00
INSERT INTO transactions (account_id, transaction_type, amount, ...) 
VALUES (1, 'EXPENSE', 25.50, ...);
-- Trigger automatically updates account balance to: $974.50
```

### 2. update_account_balance_on_update

**Purpose:** Adjusts account balance when an existing transaction is modified.

**Triggered By:** `UPDATE` operations on the `transactions` table

**What It Does:**
- Calculates the difference between old and new transaction values
- Reverses the impact of the old transaction
- Applies the impact of the new transaction
- Handles changes in transaction type, amount, or account

**Complex Logic Handling:**
- **Amount Changes:** Adjusts balance by the difference
- **Type Changes:** (INCOME ↔ EXPENSE) Handles the reversal properly
- **Account Changes:** Updates both old and new account balances
- **Multiple Field Changes:** Processes all changes atomically

**Example Scenarios:**
```sql
-- Scenario 1: Amount change
-- Old: EXPENSE $25.00, New: EXPENSE $30.00
-- Balance adjustment: -$5.00 (additional expense)

-- Scenario 2: Type change  
-- Old: EXPENSE $25.00, New: INCOME $25.00
-- Balance adjustment: +$50.00 (remove expense + add income)

-- Scenario 3: Account transfer
-- Moves transaction from Account A to Account B
-- Account A: +$25.00, Account B: -$25.00
```

### 3. update_account_balance_on_delete

**Purpose:** Restores account balance when a transaction is deleted.

**Triggered By:** `DELETE` operations on the `transactions` table

**What It Does:**
- Reverses the balance impact of the deleted transaction
- INCOME transactions: Subtracts the amount (removes the income)
- EXPENSE transactions: Adds the amount (removes the expense)
- Updates the account's updated_date timestamp

**Logic:**
```sql
-- Reverse the original transaction impact
UPDATE accounts 
SET current_balance = current_balance + 
    CASE 
        WHEN OLD.transaction_type = 'INCOME' THEN -OLD.amount  -- Remove income
        WHEN OLD.transaction_type = 'EXPENSE' THEN OLD.amount   -- Remove expense
        ELSE 0
    END,
    updated_date = CURRENT_TIMESTAMP
WHERE account_id = OLD.account_id;
```

**Example Scenario:**
```sql
-- Account balance: $974.50
-- Delete: EXPENSE $25.50
DELETE FROM transactions WHERE transaction_id = 123;
-- Trigger automatically restores balance to: $1,000.00
```

---

## Business Rules Enforced

### 1. Balance Calculation Rules
- **INCOME transactions:** Always increase account balance
- **EXPENSE transactions:** Always decrease account balance
- **Zero amounts:** No balance change (but transaction recorded)
- **Negative amounts:** Prevented by CHECK constraints

### 2. Data Integrity Rules
- **Atomicity:** All balance changes happen within transactions
- **Consistency:** Balances always reflect sum of all transactions
- **Isolation:** Concurrent operations don't interfere
- **Durability:** Balance changes are permanently recorded

### 3. Audit Trail Requirements
- **Timestamps:** Every balance change updates `updated_date`
- **Traceability:** Each balance change links to specific transaction
- **History Preservation:** Old transaction data available in trigger context

---

## Performance Considerations

### Optimizations Implemented
- **Single Row Updates:** Triggers only update affected accounts
- **Minimal Logic:** Simple arithmetic operations only
- **Index Usage:** Account updates use primary key (fastest)
- **No Loops:** Direct calculations without iterations

### Performance Impact
- **INSERT Operations:** ~1ms additional time per transaction
- **UPDATE Operations:** ~2ms additional time (handles old + new values)
- **DELETE Operations:** ~1ms additional time per transaction
- **Concurrent Access:** Proper locking prevents race conditions

### Monitoring Trigger Performance
```sql
-- Check trigger execution statistics
SELECT schemaname, tablename, n_tup_ins, n_tup_upd, n_tup_del
FROM pg_stat_user_tables 
WHERE tablename = 'transactions';

-- Monitor account balance accuracy
SELECT account_id, current_balance,
       (SELECT SUM(CASE WHEN transaction_type = 'INCOME' THEN amount 
                        ELSE -amount END) 
        FROM transactions 
        WHERE account_id = a.account_id) + opening_balance AS calculated_balance
FROM accounts a;
```

---

## Error Handling

### Common Error Scenarios

#### 1. Invalid Account Reference
```sql
-- Error: Account doesn't exist
INSERT INTO transactions (account_id, ...) VALUES (999, ...);
-- Result: Foreign key constraint violation (handled by database)
```

#### 2. Concurrent Balance Updates
- **Problem:** Multiple transactions updating same account simultaneously
- **Solution:** PostgreSQL row-level locking prevents conflicts
- **Behavior:** Transactions queue and execute sequentially

#### 3. Trigger Execution Failure
- **Causes:** Database constraints, insufficient permissions, system errors
- **Result:** Entire transaction (including original operation) is rolled back
- **Recovery:** Fix underlying issue and retry operation

### Error Prevention
```sql
-- Validate account exists before transaction
IF NOT EXISTS (SELECT 1 FROM accounts WHERE account_id = NEW.account_id) THEN
    RAISE EXCEPTION 'Account % does not exist', NEW.account_id;
END IF;

-- Validate transaction amount
IF NEW.amount <= 0 THEN
    RAISE EXCEPTION 'Transaction amount must be positive: %', NEW.amount;
END IF;
```

---

## Testing Triggers

### Basic Functionality Tests

```sql
-- Test 1: Insert trigger
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description)
VALUES (1, 1, 'EXPENSE', 50.00, 'Test expense');

-- Verify balance decreased by $50.00
SELECT current_balance FROM accounts WHERE account_id = 1;

-- Test 2: Update trigger  
UPDATE transactions SET amount = 75.00 WHERE transaction_id = 1;

-- Verify balance decreased by additional $25.00
SELECT current_balance FROM accounts WHERE account_id = 1;

-- Test 3: Delete trigger
DELETE FROM transactions WHERE transaction_id = 1;

-- Verify balance restored to original amount
SELECT current_balance FROM accounts WHERE account_id = 1;
```

### Advanced Testing Scenarios

```sql
-- Test concurrent transactions
BEGIN;
INSERT INTO transactions (account_id, transaction_type, amount, ...) 
VALUES (1, 'INCOME', 100.00, ...);
-- In another session simultaneously:
INSERT INTO transactions (account_id, transaction_type, amount, ...) 
VALUES (1, 'EXPENSE', 50.00, ...);
COMMIT;

-- Test transaction type changes
UPDATE transactions 
SET transaction_type = 'INCOME' 
WHERE transaction_type = 'EXPENSE' AND transaction_id = 1;

-- Test account transfers (changing account_id)
UPDATE transactions 
SET account_id = 2 
WHERE account_id = 1 AND transaction_id = 1;
```

---

## Maintenance and Troubleshooting

### Monitoring Trigger Health
```sql
-- Check for trigger existence
SELECT tgname, tgenabled FROM pg_trigger 
WHERE tgrelid = 'transactions'::regclass;

-- Verify balance consistency
SELECT a.account_id, a.account_name, a.current_balance,
       a.opening_balance + COALESCE(SUM(
           CASE WHEN t.transaction_type = 'INCOME' THEN t.amount 
                ELSE -t.amount END), 0) AS expected_balance
FROM accounts a
LEFT JOIN transactions t ON a.account_id = t.account_id
GROUP BY a.account_id, a.account_name, a.current_balance, a.opening_balance
HAVING a.current_balance != a.opening_balance + COALESCE(SUM(
           CASE WHEN t.transaction_type = 'INCOME' THEN t.amount 
                ELSE -t.amount END), 0);
```

### Fixing Balance Inconsistencies
```sql
-- Recalculate and fix account balances if needed
UPDATE accounts 
SET current_balance = opening_balance + COALESCE((
    SELECT SUM(CASE WHEN transaction_type = 'INCOME' THEN amount 
                   ELSE -amount END)
    FROM transactions 
    WHERE account_id = accounts.account_id
), 0);
```

### Disabling/Enabling Triggers
```sql
-- Disable triggers (for bulk operations)
ALTER TABLE transactions DISABLE TRIGGER update_account_balance_on_insert;

-- Re-enable triggers
ALTER TABLE transactions ENABLE TRIGGER update_account_balance_on_insert;

-- Disable ALL triggers on table (use with caution!)
ALTER TABLE transactions DISABLE TRIGGER ALL;
```

---

## Dependencies

**Required Tables:**
- `accounts` (target of balance updates)
- `transactions` (source of trigger events)

**Required Columns:**
- `accounts.current_balance`
- `accounts.updated_date`
- `transactions.account_id`
- `transactions.transaction_type`
- `transactions.amount`

**Prerequisites:**
1. Database schema must be created first
2. Tables and constraints must exist
3. Proper indexes for performance
4. User permissions for trigger execution