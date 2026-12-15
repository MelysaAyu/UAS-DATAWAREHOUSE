-- 11_bqml.sql | Tahap 6.3-6.5

-- 6.3 Latih model (data sebelum 2018-05-01)
CREATE OR REPLACE MODEL `uas-dwh-olist-516715.gold.model_puas`
OPTIONS (model_type = 'LOGISTIC_REG', input_label_cols = ['label_puas']) AS
SELECT
  customer_state, n_items, total_price, total_freight,
  payment_total, max_installments, delivery_days, is_late, label_puas
FROM `uas-dwh-olist-516715.gold.fitur_review`
WHERE tgl_beli < '2018-05-01';

-- 6.4 Evaluasi (data sesudah batas)
SELECT *
FROM ML.EVALUATE(
  MODEL `uas-dwh-olist-516715.gold.model_puas`,
  (SELECT
     customer_state, n_items, total_price, total_freight,
     payment_total, max_installments, delivery_days, is_late, label_puas
   FROM `uas-dwh-olist-516715.gold.fitur_review`
   WHERE tgl_beli >= '2018-05-01')
);

-- 6.5 Prediksi -> gold.hasil_prediksi (prob_puas = probabilitas label 1)
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.gold.hasil_prediksi` AS
SELECT
  order_id,
  customer_state,
  is_late,
  label_puas,
  predicted_label_puas,
  (SELECT p.prob FROM UNNEST(predicted_label_puas_probs) p WHERE p.label = 1) AS prob_puas
FROM ML.PREDICT(
  MODEL `uas-dwh-olist-516715.gold.model_puas`,
  (SELECT *
   FROM `uas-dwh-olist-516715.gold.fitur_review`
   WHERE tgl_beli >= '2018-05-01')
);

-- 6.5 Cek isi hasil_prediksi
SELECT COUNT(*) AS n, COUNT(DISTINCT order_id) AS order_unik,
       ROUND(MIN(prob_puas), 3) AS min_prob, ROUND(MAX(prob_puas), 3) AS max_prob
FROM `uas-dwh-olist-516715.gold.hasil_prediksi`;

-- 6.5 Contoh order berisiko (prob_puas terendah)
SELECT * FROM `uas-dwh-olist-516715.gold.hasil_prediksi`
ORDER BY prob_puas LIMIT 20;

-- Cek tambahan: rasio puas di data uji (untuk pembahasan hasil 6.4)
SELECT ROUND(AVG(label_puas), 3) AS rasio_puas_uji, COUNT(*) AS n_uji
FROM `uas-dwh-olist-516715.gold.fitur_review`
WHERE tgl_beli >= '2018-05-01';
