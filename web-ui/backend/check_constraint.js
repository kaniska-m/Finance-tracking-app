require('dotenv').config();
const { pool } = require('./config/database');

async function checkConstraint() {
    try {
        // Check the constraint definition
        const constraintResult = await pool.query(`
            SELECT 
                conname, 
                pg_get_constraintdef(oid) as definition 
            FROM pg_constraint 
            WHERE conname = 'uq_budgets_user_period'
        `);
        
        console.log('Constraint details:');
        constraintResult.rows.forEach(row => {
            console.log(`${row.conname}: ${row.definition}`);
        });
        
        // Check existing budgets for user 1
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
        
        process.exit(0);
    } catch (error) {
        console.error('Error:', error.message);
        process.exit(1);
    }
}

checkConstraint();