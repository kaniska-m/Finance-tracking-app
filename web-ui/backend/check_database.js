require('dotenv').config();
const { pool } = require('./config/database');

async function checkDatabase() {
    try {
        // First, let's see what database we're connected to
        const dbResult = await pool.query('SELECT current_database()');
        console.log('Current database:', dbResult.rows[0].current_database);
        
        // Check what tables exist
        const tablesResult = await pool.query(`
            SELECT table_name 
            FROM information_schema.tables 
            WHERE table_schema = 'public'
            ORDER BY table_name
        `);
        
        console.log('\nTables in public schema:');
        tablesResult.rows.forEach(row => {
            console.log(`- ${row.table_name}`);
        });
        
        // If budgets table exists, check existing budgets
        const budgetTableExists = tablesResult.rows.some(row => row.table_name === 'budgets');
        if (budgetTableExists) {
            const budgetsResult = await pool.query(`
                SELECT 
                    budget_id, 
                    budget_name, 
                    budget_period, 
                    start_date, 
                    end_date,
                    created_date
                FROM budgets 
                WHERE user_id = 1
                ORDER BY created_date DESC
            `);
            
            console.log('\nExisting budgets for user 1:');
            budgetsResult.rows.forEach(row => {
                console.log(`ID: ${row.budget_id}, Name: ${row.budget_name}, Period: ${row.budget_period}, Start: ${row.start_date}, End: ${row.end_date}`);
            });
        } else {
            console.log('\nBudgets table does not exist');
        }
        
        process.exit(0);
    } catch (error) {
        console.error('Error:', error.message);
        process.exit(1);
    }
}

checkDatabase();