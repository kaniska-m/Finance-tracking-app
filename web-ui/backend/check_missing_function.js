require('dotenv').config();
const { pool } = require('./config/database');

async function checkMissingFunction() {
    try {
        const result = await pool.query(`
            SELECT proname FROM pg_proc 
            WHERE proname = 'refresh_budget_category_spent_amount'
        `);
        
        console.log('Function exists:', result.rows.length > 0);
        
        if (result.rows.length === 0) {
            console.log('❌ Function refresh_budget_category_spent_amount NOT FOUND');
            console.log('\nThis function is needed by the trigger_update_budget_category_spent trigger');
            console.log('when inserting budget categories.');
        } else {
            console.log('✅ Function found');
        }
        
    } catch (error) {
        console.log('Error:', error.message);
    }
}

checkMissingFunction().then(() => process.exit(0));