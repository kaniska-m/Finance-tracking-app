require('dotenv').config();
const { pool } = require('./config/database');

async function checkCreateBudgetFunctions() {
    try {
        const result = await pool.query(`
            SELECT proname, pg_get_function_arguments(oid) as args 
            FROM pg_proc 
            WHERE proname LIKE '%create_budget%'
        `);
        
        console.log('create_budget functions:');
        result.rows.forEach(row => {
            console.log(`${row.proname}(${row.args})`);
        });
        
    } catch (error) {
        console.log('Error:', error.message);
    }
}

checkCreateBudgetFunctions().then(() => process.exit(0));