# Integration Guide - Personal Finance Tracker API

## Overview
This guide provides comprehensive information for developers who want to integrate with the Personal Finance Tracker database system. It includes API patterns, code examples, and best practices for building applications on top of the database.

## Database Connection

### Connection Configuration
```javascript
// Node.js with pg (PostgreSQL client)
const { Pool } = require('pg');

const pool = new Pool({
    host: process.env.DB_HOST || 'localhost',
    port: process.env.DB_PORT || 5432,
    database: process.env.DB_NAME || 'personal_finance_tracker',
    user: process.env.DB_USER || 'finance_user',
    password: process.env.DB_PASSWORD,
    max: 20,
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 2000,
});
```

```python
# Python with psycopg2
import psycopg2
from psycopg2.pool import SimpleConnectionPool
import os

db_config = {
    'host': os.getenv('DB_HOST', 'localhost'),
    'port': os.getenv('DB_PORT', 5432),
    'database': os.getenv('DB_NAME', 'personal_finance_tracker'),
    'user': os.getenv('DB_USER', 'finance_user'),
    'password': os.getenv('DB_PASSWORD')
}

# Connection pool
connection_pool = SimpleConnectionPool(1, 20, **db_config)
```

```csharp
// C# with Npgsql
using Npgsql;

var connectionString = $"Host={Environment.GetEnvironmentVariable("DB_HOST") ?? "localhost"};" +
                      $"Port={Environment.GetEnvironmentVariable("DB_PORT") ?? "5432"};" +
                      $"Database={Environment.GetEnvironmentVariable("DB_NAME") ?? "personal_finance_tracker"};" +
                      $"Username={Environment.GetEnvironmentVariable("DB_USER") ?? "finance_user"};" +
                      $"Password={Environment.GetEnvironmentVariable("DB_PASSWORD")}";

var dataSource = NpgsqlDataSource.Create(connectionString);
```

### Environment Variables
Create a `.env` file with your database credentials:
```bash
DB_HOST=localhost
DB_PORT=5432
DB_NAME=personal_finance_tracker
DB_USER=finance_user
DB_PASSWORD=your_secure_password
```

## API Patterns and Functions

### User Management API

#### Create User
```javascript
// Node.js Example
async function createUser(email, fullName, dateOfBirth) {
    const client = await pool.connect();
    try {
        const result = await client.query(
            'SELECT register_user($1, $2, $3) as user_id',
            [email, fullName, dateOfBirth]
        );
        return result.rows[0].user_id;
    } catch (error) {
        if (error.code === '23505') { // Unique violation
            throw new Error('Email already exists');
        }
        throw error;
    } finally {
        client.release();
    }
}

// Usage
try {
    const userId = await createUser('john@example.com', 'John Doe', '1990-05-15');
    console.log('User created with ID:', userId);
} catch (error) {
    console.error('Error creating user:', error.message);
}
```

```python
# Python Example
def create_user(email, full_name, date_of_birth):
    conn = connection_pool.getconn()
    try:
        with conn.cursor() as cursor:
            cursor.execute(
                "SELECT register_user(%s, %s, %s) as user_id",
                (email, full_name, date_of_birth)
            )
            user_id = cursor.fetchone()[0]
            conn.commit()
            return user_id
    except psycopg2.IntegrityError:
        conn.rollback()
        raise ValueError("Email already exists")
    finally:
        connection_pool.putconn(conn)
```

#### Get User Information
```javascript
async function getUserByEmail(email) {
    const client = await pool.connect();
    try {
        const result = await client.query(
            'SELECT user_id, email, full_name, date_of_birth, created_at FROM users WHERE email = $1',
            [email]
        );
        return result.rows[0] || null;
    } finally {
        client.release();
    }
}
```

### Account Management API

#### Create Account
```javascript
async function createAccount(userId, accountName, accountType, initialBalance = 0) {
    const client = await pool.connect();
    try {
        const result = await client.query(
            'SELECT create_account($1, $2, $3, $4) as account_id',
            [userId, accountName, accountType, initialBalance]
        );
        return result.rows[0].account_id;
    } finally {
        client.release();
    }
}

// Usage
const accountId = await createAccount(1, 'Main Checking', 'Checking', 1000.00);
```

#### Get User Accounts
```javascript
async function getUserAccounts(userId) {
    const client = await pool.connect();
    try {
        const result = await client.query(`
            SELECT 
                account_id,
                account_name,
                account_type,
                balance,
                created_at,
                updated_at
            FROM accounts 
            WHERE user_id = $1 
            ORDER BY account_type, account_name
        `, [userId]);
        return result.rows;
    } finally {
        client.release();
    }
}
```

#### Get Account Balance
```javascript
async function getAccountBalance(accountId) {
    const client = await pool.connect();
    try {
        const result = await client.query(
            'SELECT balance FROM accounts WHERE account_id = $1',
            [accountId]
        );
        return result.rows[0]?.balance || null;
    } finally {
        client.release();
    }
}
```

### Transaction Management API

#### Record Transaction
```javascript
async function recordTransaction(accountId, type, amount, description, categoryId) {
    const client = await pool.connect();
    try {
        const result = await client.query(
            'SELECT record_transaction($1, $2, $3, $4, $5) as transaction_id',
            [accountId, type, amount, description, categoryId]
        );
        return result.rows[0].transaction_id;
    } catch (error) {
        if (error.message.includes('insufficient funds')) {
            throw new Error('Insufficient funds for this transaction');
        }
        throw error;
    } finally {
        client.release();
    }
}

// Usage examples
await recordTransaction(1, 'income', 3500.00, 'Monthly Salary', 1);
await recordTransaction(1, 'expense', 125.50, 'Groceries - Walmart', 3);
```

#### Get Transactions
```javascript
async function getTransactions(userId, options = {}) {
    const {
        accountId = null,
        startDate = null,
        endDate = null,
        category = null,
        type = null,
        limit = 50,
        offset = 0
    } = options;

    let query = `
        SELECT 
            t.transaction_id,
            t.transaction_date,
            t.transaction_type,
            t.amount,
            t.description,
            a.account_name,
            c.category_name
        FROM transactions t
        JOIN accounts a ON t.account_id = a.account_id
        JOIN categories c ON t.category_id = c.category_id
        WHERE a.user_id = $1
    `;
    
    const params = [userId];
    let paramCount = 1;

    if (accountId) {
        query += ` AND t.account_id = $${++paramCount}`;
        params.push(accountId);
    }
    
    if (startDate) {
        query += ` AND t.transaction_date >= $${++paramCount}`;
        params.push(startDate);
    }
    
    if (endDate) {
        query += ` AND t.transaction_date <= $${++paramCount}`;
        params.push(endDate);
    }
    
    if (type) {
        query += ` AND t.transaction_type = $${++paramCount}`;
        params.push(type);
    }

    query += ` ORDER BY t.transaction_date DESC, t.transaction_id DESC`;
    query += ` LIMIT $${++paramCount} OFFSET $${++paramCount}`;
    params.push(limit, offset);

    const client = await pool.connect();
    try {
        const result = await client.query(query, params);
        return result.rows;
    } finally {
        client.release();
    }
}

// Usage
const recentTransactions = await getTransactions(1, {
    startDate: '2025-09-01',
    endDate: '2025-09-30',
    limit: 20
});
```

### Budget Management API

#### Create Budget
```javascript
async function createBudget(userId, budgetName, startDate, endDate, totalLimit) {
    const client = await pool.connect();
    try {
        const result = await client.query(
            'SELECT create_budget($1, $2, $3, $4, $5) as budget_id',
            [userId, budgetName, startDate, endDate, totalLimit]
        );
        return result.rows[0].budget_id;
    } finally {
        client.release();
    }
}
```

#### Add Budget Category Allocation
```javascript
async function addBudgetCategory(budgetId, categoryId, allocatedAmount) {
    const client = await pool.connect();
    try {
        await client.query(`
            INSERT INTO budget_categories (budget_id, category_id, allocated_amount)
            VALUES ($1, $2, $3)
        `, [budgetId, categoryId, allocatedAmount]);
        return true;
    } finally {
        client.release();
    }
}
```

#### Get Budget Performance
```javascript
async function getBudgetPerformance(userId, budgetId = null) {
    const client = await pool.connect();
    try {
        let query = 'SELECT * FROM budget_performance WHERE user_id = $1';
        const params = [userId];
        
        if (budgetId) {
            query += ' AND budget_id = $2';
            params.push(budgetId);
        }
        
        const result = await client.query(query, params);
        return result.rows;
    } finally {
        client.release();
    }
}
```

### Financial Reports API

#### Monthly Spending Analysis
```javascript
async function getMonthlySpendingAnalysis(userId, months = 12) {
    const client = await pool.connect();
    try {
        const result = await client.query(`
            SELECT * FROM monthly_spending_analysis 
            WHERE user_id = $1 
            ORDER BY spending_month DESC 
            LIMIT $2
        `, [userId, months]);
        return result.rows;
    } finally {
        client.release();
    }
}
```

#### Financial Summary
```javascript
async function getFinancialSummary(userId) {
    const client = await pool.connect();
    try {
        const result = await client.query(
            'SELECT * FROM user_financial_summary WHERE user_id = $1',
            [userId]
        );
        return result.rows[0] || null;
    } finally {
        client.release();
    }
}
```

#### Category Spending
```javascript
async function getCategorySpending(userId, startDate, endDate) {
    const client = await pool.connect();
    try {
        const result = await client.query(`
            SELECT 
                c.category_name,
                SUM(t.amount) as total_spent,
                COUNT(*) as transaction_count,
                AVG(t.amount) as avg_transaction
            FROM transactions t
            JOIN accounts a ON t.account_id = a.account_id
            JOIN categories c ON t.category_id = c.category_id
            WHERE a.user_id = $1
                AND t.transaction_type = 'expense'
                AND t.transaction_date BETWEEN $2 AND $3
            GROUP BY c.category_name
            ORDER BY total_spent DESC
        `, [userId, startDate, endDate]);
        return result.rows;
    } finally {
        client.release();
    }
}
```

## RESTful API Implementation

### Express.js REST API Example

```javascript
const express = require('express');
const app = express();

app.use(express.json());

// Middleware for user authentication (simplified)
async function authenticateUser(req, res, next) {
    const userId = req.headers['user-id']; // In production, use proper JWT/session
    if (!userId) {
        return res.status(401).json({ error: 'Authentication required' });
    }
    req.userId = parseInt(userId);
    next();
}

// Users endpoints
app.post('/api/users', async (req, res) => {
    try {
        const { email, fullName, dateOfBirth } = req.body;
        const userId = await createUser(email, fullName, dateOfBirth);
        res.status(201).json({ userId, message: 'User created successfully' });
    } catch (error) {
        res.status(400).json({ error: error.message });
    }
});

app.get('/api/users/:email', async (req, res) => {
    try {
        const user = await getUserByEmail(req.params.email);
        if (!user) {
            return res.status(404).json({ error: 'User not found' });
        }
        res.json(user);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Accounts endpoints
app.get('/api/accounts', authenticateUser, async (req, res) => {
    try {
        const accounts = await getUserAccounts(req.userId);
        res.json(accounts);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

app.post('/api/accounts', authenticateUser, async (req, res) => {
    try {
        const { accountName, accountType, initialBalance } = req.body;
        const accountId = await createAccount(req.userId, accountName, accountType, initialBalance);
        res.status(201).json({ accountId, message: 'Account created successfully' });
    } catch (error) {
        res.status(400).json({ error: error.message });
    }
});

// Transactions endpoints
app.get('/api/transactions', authenticateUser, async (req, res) => {
    try {
        const options = {
            startDate: req.query.startDate,
            endDate: req.query.endDate,
            accountId: req.query.accountId ? parseInt(req.query.accountId) : null,
            type: req.query.type,
            limit: req.query.limit ? parseInt(req.query.limit) : 50,
            offset: req.query.offset ? parseInt(req.query.offset) : 0
        };
        
        const transactions = await getTransactions(req.userId, options);
        res.json(transactions);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

app.post('/api/transactions', authenticateUser, async (req, res) => {
    try {
        const { accountId, type, amount, description, categoryId } = req.body;
        const transactionId = await recordTransaction(accountId, type, amount, description, categoryId);
        res.status(201).json({ transactionId, message: 'Transaction recorded successfully' });
    } catch (error) {
        res.status(400).json({ error: error.message });
    }
});

// Reports endpoints
app.get('/api/reports/financial-summary', authenticateUser, async (req, res) => {
    try {
        const summary = await getFinancialSummary(req.userId);
        res.json(summary);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

app.get('/api/reports/monthly-spending', authenticateUser, async (req, res) => {
    try {
        const months = req.query.months ? parseInt(req.query.months) : 12;
        const analysis = await getMonthlySpendingAnalysis(req.userId, months);
        res.json(analysis);
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

app.listen(3000, () => {
    console.log('Personal Finance API running on port 3000');
});
```

## Python FastAPI Implementation

```python
from fastapi import FastAPI, HTTPException, Depends, Header
from pydantic import BaseModel
from typing import Optional, List
import asyncio
import asyncpg

app = FastAPI(title="Personal Finance Tracker API")

# Data models
class UserCreate(BaseModel):
    email: str
    full_name: str
    date_of_birth: str

class AccountCreate(BaseModel):
    account_name: str
    account_type: str
    initial_balance: float = 0.0

class TransactionCreate(BaseModel):
    account_id: int
    transaction_type: str
    amount: float
    description: str
    category_id: int

# Database connection
async def get_db_pool():
    return await asyncpg.create_pool(
        host=os.getenv('DB_HOST', 'localhost'),
        port=int(os.getenv('DB_PORT', 5432)),
        database=os.getenv('DB_NAME', 'personal_finance_tracker'),
        user=os.getenv('DB_USER', 'finance_user'),
        password=os.getenv('DB_PASSWORD')
    )

# Authentication dependency
async def get_current_user(user_id: Optional[str] = Header(None)):
    if not user_id:
        raise HTTPException(status_code=401, detail="Authentication required")
    return int(user_id)

# User endpoints
@app.post("/api/users")
async def create_user(user: UserCreate):
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        try:
            user_id = await conn.fetchval(
                "SELECT register_user($1, $2, $3)",
                user.email, user.full_name, user.date_of_birth
            )
            return {"user_id": user_id, "message": "User created successfully"}
        except asyncpg.UniqueViolationError:
            raise HTTPException(status_code=400, detail="Email already exists")

# Account endpoints
@app.get("/api/accounts")
async def get_accounts(user_id: int = Depends(get_current_user)):
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        accounts = await conn.fetch("""
            SELECT account_id, account_name, account_type, balance, created_at, updated_at
            FROM accounts 
            WHERE user_id = $1 
            ORDER BY account_type, account_name
        """, user_id)
        return [dict(account) for account in accounts]

@app.post("/api/accounts")
async def create_account(account: AccountCreate, user_id: int = Depends(get_current_user)):
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        account_id = await conn.fetchval(
            "SELECT create_account($1, $2, $3, $4)",
            user_id, account.account_name, account.account_type, account.initial_balance
        )
        return {"account_id": account_id, "message": "Account created successfully"}

# Transaction endpoints
@app.post("/api/transactions")
async def create_transaction(transaction: TransactionCreate, user_id: int = Depends(get_current_user)):
    pool = await get_db_pool()
    async with pool.acquire() as conn:
        try:
            transaction_id = await conn.fetchval(
                "SELECT record_transaction($1, $2, $3, $4, $5)",
                transaction.account_id, transaction.transaction_type,
                transaction.amount, transaction.description, transaction.category_id
            )
            return {"transaction_id": transaction_id, "message": "Transaction recorded successfully"}
        except Exception as e:
            if "insufficient funds" in str(e):
                raise HTTPException(status_code=400, detail="Insufficient funds")
            raise HTTPException(status_code=400, detail=str(e))

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
```

## Error Handling Patterns

### Common Error Scenarios
```javascript
// Comprehensive error handling
async function safeExecute(operation) {
    try {
        return await operation();
    } catch (error) {
        // PostgreSQL specific errors
        switch (error.code) {
            case '23505': // Unique violation
                throw new Error('Duplicate entry: This record already exists');
            case '23503': // Foreign key violation
                throw new Error('Invalid reference: Referenced record not found');
            case '23514': // Check constraint violation
                throw new Error('Invalid data: Data does not meet requirements');
            case '23502': // Not null violation
                throw new Error('Missing required field');
            case 'P0001': // Raised exception (custom business logic)
                throw new Error(error.message);
            default:
                console.error('Database error:', error);
                throw new Error('Database operation failed');
        }
    }
}

// Usage
const result = await safeExecute(async () => {
    return await recordTransaction(accountId, 'expense', 1000000, 'Large purchase', 2);
});
```

## Performance Optimization

### Connection Pooling Best Practices
```javascript
// Optimal pool configuration
const pool = new Pool({
    host: process.env.DB_HOST,
    port: process.env.DB_PORT,
    database: process.env.DB_NAME,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    max: 20,                    // Maximum pool size
    min: 2,                     // Minimum pool size
    idleTimeoutMillis: 30000,   // Close idle clients after 30 seconds
    connectionTimeoutMillis: 2000, // Return error after 2 seconds if unable to connect
    maxUses: 7500,              // Close connection after 7500 queries
});
```

### Query Optimization
```javascript
// Use prepared statements for repeated queries
const getAccountBalanceStmt = 'SELECT balance FROM accounts WHERE account_id = $1';
const getUserTransactionsStmt = `
    SELECT t.*, a.account_name, c.category_name 
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN categories c ON t.category_id = c.category_id
    WHERE a.user_id = $1 
    ORDER BY t.transaction_date DESC 
    LIMIT $2 OFFSET $3
`;

// Batch operations for better performance
async function batchCreateTransactions(transactions) {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        
        const results = [];
        for (const tx of transactions) {
            const result = await client.query(
                'SELECT record_transaction($1, $2, $3, $4, $5)',
                [tx.accountId, tx.type, tx.amount, tx.description, tx.categoryId]
            );
            results.push(result.rows[0]);
        }
        
        await client.query('COMMIT');
        return results;
    } catch (error) {
        await client.query('ROLLBACK');
        throw error;
    } finally {
        client.release();
    }
}
```

## Security Considerations

### Input Validation
```javascript
const Joi = require('joi');

const transactionSchema = Joi.object({
    accountId: Joi.number().integer().positive().required(),
    type: Joi.string().valid('income', 'expense').required(),
    amount: Joi.number().positive().precision(2).required(),
    description: Joi.string().max(255).required(),
    categoryId: Joi.number().integer().positive().required()
});

async function validateAndRecordTransaction(data) {
    const { error, value } = transactionSchema.validate(data);
    if (error) {
        throw new Error(`Validation error: ${error.details[0].message}`);
    }
    
    return await recordTransaction(
        value.accountId, 
        value.type, 
        value.amount, 
        value.description, 
        value.categoryId
    );
}
```

### SQL Injection Prevention
```javascript
// Always use parameterized queries
// ✅ SAFE
const result = await client.query(
    'SELECT * FROM transactions WHERE account_id = $1 AND amount > $2',
    [accountId, minAmount]
);

// ❌ DANGEROUS - Never do this
const result = await client.query(
    `SELECT * FROM transactions WHERE account_id = ${accountId} AND amount > ${minAmount}`
);
```

### Rate Limiting
```javascript
const rateLimit = require('express-rate-limit');

const apiLimiter = rateLimit({
    windowMs: 15 * 60 * 1000, // 15 minutes
    max: 100, // Limit each IP to 100 requests per windowMs
    message: 'Too many requests from this IP, please try again later.'
});

app.use('/api/', apiLimiter);
```

## Testing Integration

### Unit Testing Example
```javascript
const { expect } = require('chai');
const { createUser, createAccount, recordTransaction } = require('./api');

describe('Financial Tracker API', () => {
    let testUserId, testAccountId;

    before(async () => {
        // Setup test user
        testUserId = await createUser('test@example.com', 'Test User', '1990-01-01');
        testAccountId = await createAccount(testUserId, 'Test Account', 'Checking', 1000);
    });

    it('should record income transaction', async () => {
        const transactionId = await recordTransaction(
            testAccountId, 'income', 500, 'Test Income', 1
        );
        expect(transactionId).to.be.a('number');
        
        // Verify balance update
        const balance = await getAccountBalance(testAccountId);
        expect(balance).to.equal(1500);
    });

    it('should prevent overdraft on checking account', async () => {
        try {
            await recordTransaction(testAccountId, 'expense', 2000, 'Overdraft Test', 2);
            expect.fail('Should have thrown overdraft error');
        } catch (error) {
            expect(error.message).to.include('insufficient funds');
        }
    });

    after(async () => {
        // Cleanup test data
        await cleanupTestUser(testUserId);
    });
});
```

## Deployment Considerations

### Environment Configuration
```bash
# Production environment variables
NODE_ENV=production
DB_HOST=your-production-db-host
DB_PORT=5432
DB_NAME=personal_finance_tracker
DB_USER=finance_user
DB_PASSWORD=your-secure-password
DB_SSL=require
API_PORT=3000
JWT_SECRET=your-jwt-secret
CORS_ORIGIN=https://your-frontend-domain.com
```

### Health Check Endpoint
```javascript
app.get('/health', async (req, res) => {
    try {
        // Check database connection
        const client = await pool.connect();
        await client.query('SELECT 1');
        client.release();
        
        res.json({
            status: 'healthy',
            database: 'connected',
            timestamp: new Date().toISOString()
        });
    } catch (error) {
        res.status(503).json({
            status: 'unhealthy',
            database: 'disconnected',
            error: error.message,
            timestamp: new Date().toISOString()
        });
    }
});
```

## Next Steps

1. **Authentication & Authorization**: Implement proper JWT-based authentication
2. **API Documentation**: Use tools like Swagger/OpenAPI for API documentation
3. **Monitoring**: Add logging, metrics, and monitoring (e.g., Prometheus, New Relic)
4. **Caching**: Implement Redis for frequently accessed data
5. **Microservices**: Consider splitting into domain-specific services as the application grows

This integration guide provides a solid foundation for building applications on top of the Personal Finance Tracker database system. The examples demonstrate best practices for security, performance, and maintainability.