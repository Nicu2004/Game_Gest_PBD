const http = require('http');
const fs = require('node:fs');
const path = require('node:path');
const mysql = require('mysql2/promise');

const envPath = path.join(__dirname, '.env');
if (fs.existsSync(envPath)) {
  process.loadEnvFile(envPath);
}

const PORT = Number(process.env.PORT || 3000);
const DB_HOST = process.env.DB_HOST || 'localhost';
const DB_LOCAL = ['localhost', '127.0.0.1', '::1'].includes(DB_HOST);

const pool = mysql.createPool({
  host: DB_HOST,
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'jocuri_db',
  dateStrings: true,     
  decimalNumbers: true,  
  connectionLimit: 5,

  allowPublicKeyRetrieval: DB_LOCAL,
  ssl: process.env.DB_SSL ? {} : undefined,
});