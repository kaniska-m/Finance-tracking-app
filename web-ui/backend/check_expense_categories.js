require('dotenv').config();
const { pool } = require('./config/database');

(async () => {
  try {
    const client = await pool.connect();
    await client.query('SET search_path TO finance, public');
    
    console.log('🔍 Checking EXPENSE categories...');
    const result = await client.query(`
      SELECT category_id, category_name, category_type 
      FROM categories 
      WHERE category_type = 'EXPENSE' 
      ORDER BY category_id 
      LIMIT 8
    `);
    
    console.log('\n💰 EXPENSE categories:');
    result.rows.forEach(row => {
      console.log(`  ID: ${row.category_id} | Name: ${row.category_name}`);
    });
    
    client.release();
    console.log('\n✅ Categories check complete');
    process.exit(0);
  } catch (e) {
    console.log('❌ Error:', e.message);
    process.exit(1);
  }
})();