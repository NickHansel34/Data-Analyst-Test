create database mandiri;
use mandiri;


CREATE TABLE transactions (
    id BIGINT PRIMARY KEY,
    date DATETIME,
    client_id INT,
    card_id INT,
    amount DECIMAL(10,2),
    use_chip VARCHAR(50),
    merchant_id INT,
    merchant_city VARCHAR(100),
    merchant_state VARCHAR(50),
    zip VARCHAR(10),
    mcc INT
);

LOAD DATA LOCAL INFILE 'C:\\Surat Lamar\\Mandiri\\transactions_data.csv'
INTO TABLE transactions
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(id, `date`, client_id, card_id, @amount, use_chip, merchant_id, merchant_city, merchant_state, zip, mcc, @dummy);


TRUNCATE TABLE transactions;

CREATE TABLE transactions_limited AS
SELECT *
FROM transactions
ORDER BY id ASC
LIMIT 1048576;

-- Menghitung transaksi per hari
-- d       : tanggal transaksi
-- txn     : jumlah transaksi yang terjadi pada hari itu
-- total_amount : total nominal (jumlah uang) semua transaksi pada hari itu
SELECT DATE(date) AS d, COUNT(*) AS txn, SUM(amount) AS total_amount
FROM transactions
GROUP BY d
ORDER BY d;

-- Menghitung transaksi per bulan
-- ym      : tahun dan bulan transaksi dalam format YYYY-MM
-- txn     : jumlah transaksi yang terjadi pada bulan itu
-- total_amount : total nominal (jumlah uang) semua transaksi pada bulan itu
SELECT DATE_FORMAT(date,'%Y-%m') AS ym, COUNT(*) AS txn, SUM(amount) AS total_amount
FROM transactions
GROUP BY ym
ORDER BY ym;

-- Menghitung rata-rata nominal transaksi tiap user
-- client_id : ID unik masing-masing user
-- avg_amount: rata-rata nominal transaksi yang dilakukan user
-- txn       : jumlah transaksi yang dilakukan user
SELECT client_id, AVG(amount) AS avg_amount, COUNT(*) AS txn
FROM transactions
GROUP BY client_id
ORDER BY txn DESC;

-- Menghitung transaksi user baru vs user lama per bulan (MySQL 8)
-- new_users_txn     : jumlah transaksi yang dilakukan oleh user yang baru pertama kali transaksi
-- returning_txn     : jumlah transaksi yang dilakukan oleh user yang sebelumnya sudah pernah transaksi
WITH first_tx AS (
  -- Menentukan tanggal transaksi pertama tiap user
  SELECT client_id, MIN(date) AS first_date
  FROM transactions
  GROUP BY client_id
)
SELECT DATE_FORMAT(t.date,'%Y-%m') AS ym,
       SUM(t.date = f.first_date) AS new_users_txn,
       SUM(t.date >  f.first_date) AS returning_txn
FROM transactions t
JOIN first_tx f USING (client_id)
GROUP BY ym
ORDER BY ym;

-- Segmentasi transaksi berdasarkan gender user per hari
-- d           : tanggal transaksi
-- gender      : jenis kelamin user (L/P atau Male/Female)
-- txn         : jumlah transaksi yang dilakukan oleh user dengan gender tersebut pada hari itu
-- total_amount: total nominal transaksi oleh user dengan gender tersebut pada hari itu
SELECT DATE(t.date) AS d, u.gender, COUNT(*) AS txn, SUM(t.amount) AS total_amount
FROM transactions t
JOIN users_data u ON u.id = t.client_id
GROUP BY d, u.gender
ORDER BY d, u.gender;

-- Hitung berapa banyak user laki-laki dan perempuan
SELECT 
    gender,
    COUNT(*) AS total_users
FROM users_data
GROUP BY gender
ORDER BY total_users DESC;

-- Rata-rata per_capita_income dan yearly_income per gender
SELECT 
    gender,
    AVG(CAST(REPLACE(REPLACE(per_capita_income, '$',''), ',', '') AS DECIMAL(15,2))) AS avg_per_capita_income,
    AVG(CAST(REPLACE(REPLACE(yearly_income, '$',''), ',', '') AS DECIMAL(15,2))) AS avg_yearly_income
FROM users_data
GROUP BY gender
ORDER BY avg_yearly_income DESC;

-- Total dan rata-rata total_debt per gender
SELECT 
    gender,
    COUNT(*) AS total_users,
    SUM(CAST(REPLACE(REPLACE(total_debt, '$',''), ',', '') AS DECIMAL(15,2))) AS total_debt_sum,
    AVG(CAST(REPLACE(REPLACE(total_debt, '$',''), ',', '') AS DECIMAL(15,2))) AS avg_debt
FROM users_data
GROUP BY gender
ORDER BY total_debt_sum DESC;

-- Hitung rata-rata credit_limit tiap user
SELECT 
    client_id,
    SUM(CAST(REPLACE(REPLACE(credit_limit, '$',''), ',', '') AS DECIMAL(15,2))) AS total_credit_limit,
    COUNT(*) AS num_cards,
    AVG(CAST(REPLACE(REPLACE(credit_limit, '$',''), ',', '') AS DECIMAL(15,2))) AS avg_credit_limit
FROM cards_data
GROUP BY client_id
ORDER BY total_credit_limit DESC;

-- Berapa banyak kartu per brand dan type
SELECT 
    card_brand,
    card_type,
    COUNT(*) AS num_cards
FROM cards_data
GROUP BY card_brand, card_type
ORDER BY num_cards DESC;

WITH first_tx AS (
  SELECT client_id, MIN(date) AS first_date
  FROM transactions
  GROUP BY client_id
),
ret AS (
  SELECT t.client_id,
         CASE
           WHEN DATEDIFF(t.date, f.first_date) BETWEEN 1 AND 7  THEN 'D+7'
           WHEN DATEDIFF(t.date, f.first_date) BETWEEN 8 AND 30 THEN 'D+30'
         END AS bucket
  FROM transactions t
  JOIN first_tx f USING (client_id)
  WHERE t.date > f.first_date
)
SELECT bucket,
       COUNT(DISTINCT client_id) AS users_retained,
       ROUND(COUNT(DISTINCT client_id) * 100.0 /
             (SELECT COUNT(*) FROM first_tx), 2) AS pct_users
FROM ret
WHERE bucket IS NOT NULL
GROUP BY bucket;

SELECT use_chip, COUNT(*) txn, ROUND(100*COUNT(*)/SUM(COUNT(*)) OVER (),2) AS pct
FROM transactions
GROUP BY use_chip
ORDER BY txn DESC;

CREATE OR REPLACE VIEW v_transactions_enriched AS
SELECT
  t.id, t.date, DATE(t.date) AS d, DATE_FORMAT(t.date,'%Y-%m') AS ym,
  t.client_id, t.card_id, t.amount, t.use_chip,
  t.merchant_id, t.merchant_city, t.merchant_state, t.zip, t.mcc,
  u.gender, u.current_age, u.yearly_income, u.credit_score,
  c.card_brand, c.card_type, c.has_chip
FROM transactions t
LEFT JOIN users_data u ON u.id = t.client_id
LEFT JOIN cards_data c ON c.id = t.card_id;

SELECT * 
FROM v_transactions_enriched
LIMIT 10;

SELECT *
FROM v_transactions_enriched
WHERE client_id = 825
LIMIT 5;

DESCRIBE v_transactions_enriched;