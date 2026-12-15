
-- 3.4a silver.order_items
-- Satu baris per item order (satu order bisa punya banyak item).
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.silver.order_items` AS
SELECT
  order_id,
  order_item_id,
  product_id,
  seller_id,
  CAST(price AS FLOAT64)         AS price,
  CAST(freight_value AS FLOAT64) AS freight_value
FROM `uas-dwh-olist-516715.bronze.order_items`
WHERE order_id IS NOT NULL;

-- 3.4b silver.order_payments
-- Digabung menjadi satu baris per order (satu order bisa punya beberapa pembayaran).
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.silver.order_payments` AS
SELECT
  order_id,
  COUNT(*)                  AS n_payments,
  SUM(payment_value)        AS payment_total,
  MAX(payment_installments) AS max_installments
FROM `uas-dwh-olist-516715.bronze.order_payments`
WHERE order_id IS NOT NULL
GROUP BY order_id;

-- 3.4c silver.order_reviews
-- Satu review terbaru per order (satu order bisa punya lebih dari satu review).
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.silver.order_reviews` AS
SELECT
  order_id,
  review_score,
  review_creation_date
FROM `uas-dwh-olist-516715.bronze.order_reviews`
WHERE order_id IS NOT NULL
  AND review_score BETWEEN 1 AND 5
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY order_id
  ORDER BY review_answer_timestamp DESC
) = 1;

-- ---------------------------------------------------------------------
-- Uji kualitas 3.4
-- ---------------------------------------------------------------------
SELECT 'order_items' AS tabel, COUNT(*) AS baris, COUNT(DISTINCT order_id) AS order_unik
FROM `uas-dwh-olist-516715.silver.order_items`
UNION ALL
SELECT 'order_payments', COUNT(*), COUNT(DISTINCT order_id)
FROM `uas-dwh-olist-516715.silver.order_payments`
UNION ALL
SELECT 'order_reviews', COUNT(*), COUNT(DISTINCT order_id)
FROM `uas-dwh-olist-516715.silver.order_reviews`;

-- Hasil:
--   order_items    : 112650 baris, 98666 order unik (1 order bisa banyak item)
--   order_payments : 99440 baris,  99440 order unik (1 baris per order)
--   order_reviews  : 98673 baris,  98673 order unik (1 review per order, sudah dedup)