require('dotenv').config();
const { pool } = require('./config/database');

(async () => {
  try {
    const client = await pool.connect();
    await client.query('SET search_path TO finance, public');
    
    console.log('🔍 Checking available categories...');
    const result = await client.query('SELECT * FROM categories ORDER BY category_id LIMIT 10');
    
    console.log('\n📋 Available categories:');
    result.rows.forEach(row => {
      console.log(`  ID: ${row.category_id} | Name: ${row.category_name} | Type: ${row.transaction_type}`);
    });
    
    client.release();
    console.log('\n✅ Categories check complete');
    process.exit(0);
  } catch (e) {
    console.log('❌ Error:', e.message);
    process.exit(1);
  }
})();