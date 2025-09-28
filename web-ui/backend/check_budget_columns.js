require('dotenv').config();
const { pool } = require('./config/database');

async function checkBudgetColumns() {
    try {
        const result = await pool.query(`
            SELECT column_name, data_type 
            FROM information_schema.columns 
            WHERE table_name = 'budgets' AND table_schema = 'finance' 
            ORDER BY ordinal_position
        `);
        
        console.log('Budgets table columns:');
        result.rows.forEach(row => {
            console.log(`- ${row.column_name}: ${row.data_type}`);
        });
        
    } catch (error) {
        console.log('Error:', error.message);
    }
}

checkBudgetColumns().then(() => process.exit(0));