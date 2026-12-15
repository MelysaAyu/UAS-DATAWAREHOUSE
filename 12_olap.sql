-- 09_olap.sql | Tahap 5: OLAP

-- 5.1 ROLLUP omzet (NULL = subtotal/grand total)
SELECT
  customer_state,
  EXTRACT(YEAR FROM o.order_purchase_timestamp)  AS tahun,
  EXTRACT(MONTH FROM o.order_purchase_timestamp) AS bulan,
  ROUND(SUM(i.price), 2)     AS omzet,
  COUNT(DISTINCT o.order_id) AS n_order
FROM `uas-dwh-olist-516715.silver.orders` o
JOIN `uas-dwh-olist-516715.silver.order_items` i
  ON o.order_id = i.order_id
WHERE o.order_status = 'delivered'
GROUP BY ROLLUP(customer_state, tahun, bulan)
ORDER BY customer_state NULLS LAST, tahun NULLS LAST, bulan NULLS LAST;

-- 5.2 Top 3 seller per negara bagian (DENSE_RANK)
SELECT *
FROM (
  SELECT
    seller_state,
    seller_id,
    omzet,
    DENSE_RANK() OVER (PARTITION BY seller_state ORDER BY omzet DESC) AS peringkat
  FROM (
    SELECT
      s.state AS seller_state,
      i.seller_id,
      ROUND(SUM(i.price), 2) AS omzet
    FROM `uas-dwh-olist-516715.silver.order_items` i
    JOIN `uas-dwh-olist-516715.silver.orders` o ON i.order_id = o.order_id
    JOIN `uas-dwh-olist-516715.silver.sellers` s ON i.seller_id = s.seller_id
    WHERE o.order_status = 'delivered'
    GROUP BY seller_state, i.seller_id
  )
)
WHERE peringkat <= 3
ORDER BY seller_state, peringkat;

-- 5.3 Moving average 5 order terakhir (ma_5), seller dengan order terbanyak
WITH order_seller AS (
  SELECT
    i.seller_id,
    o.order_id,
    DATE(o.order_purchase_timestamp) AS tanggal,
    SUM(i.price) AS nilai_order
  FROM `uas-dwh-olist-516715.silver.order_items` i
  JOIN `uas-dwh-olist-516715.silver.orders` o ON i.order_id = o.order_id
  WHERE o.order_status = 'delivered'
  GROUP BY i.seller_id, o.order_id, tanggal
)
SELECT
  seller_id,
  order_id,
  tanggal,
  ROUND(nilai_order, 2) AS nilai_order,
  ROUND(AVG(nilai_order) OVER (
    PARTITION BY seller_id
    ORDER BY tanggal, order_id
    ROWS BETWEEN 4 PRECEDING AND CURRENT ROW
  ), 2) AS ma_5
FROM order_seller
WHERE seller_id = (
  SELECT seller_id FROM order_seller
  GROUP BY seller_id
  ORDER BY COUNT(*) DESC
  LIMIT 1
)
ORDER BY tanggal, order_id
LIMIT 50;
