# Perancangan Data Warehouse E-Commerce Olist dengan Arsitektur Medallion dan BigQuery ML

Repositori ini berisi skrip SQL dari tahap Bronze sampai BigQuery ML (BQML) yang dijalankan di Google BigQuery Sandbox untuk tugas terstruktur mata kuliah Data Warehouse.

- **Dashboard Looker Studio:** [Buka Dashboard](https://datastudio.google.com/reporting/f876dc3a-202e-4a09-96fb-32cc18306e64)
- **Video Presentasi & Demo:** [Tonton Video](https://drive.google.com/file/d/1KUlP6wz5oGWrl76WvngDJmatkHcvg87p/view?usp=sharing)
- **Mata Kuliah:** Data Warehouse
- **Dosen Pengampu:** Mochammad Agri Triansyah, S.Kom., M.Kom.

### Anggota Kelompok

| No | Nama | NIM |
| :-: | :--- | :--- |
| 1 | Melysa Ayu Wulan Sari | H1D024013 |
| 2 | Nindya Alif Romland | H1D024031 |
| 3 | Cut Alzeena Rency Fadania | H1D024037 |
| 4 | Edgina Syafa Ayu Wicaksono | H1D024046 |

---

## Daftar Skrip SQL

| No | File | Layer / Tahap | Keterangan |
| :-: | :--- | :--- | :--- |
| 01 | `01_bronze_checks.sql` | Bronze | Bandingkan `orders_staging` dengan `orders` (10.861 baris, 25 berubah). |
| 02 | `02_bronze_staging.sql` | Bronze | Buat `bronze.orders_staging` untuk simulasi order baru dan update. |
| 03 | `03_cek_jumlah_baris.sql` | Bronze | Cek jumlah baris seluruh tabel mentah. |
| 04 | `04_cek_komposisi_staging.sql` | Bronze | Cek komposisi baris baru vs baris update di staging. |
| 05 | `05_silver_dim.sql` | Silver | Buat tabel dimensi `customers`, `sellers`, dan `products` (dengan translasi kategori). |
| 06 | `06_silver_orders.sql` | Silver | Buat `silver.orders` awal (88.605 baris), partisi `purchase_yyyymm`, cluster `customer_state, order_status`. |
| 07 | `07_silver_support.sql` | Silver | Buat `order_items`, `order_payments` (agregasi per order), dan `order_reviews` (deduplikasi). |
| 08 | `08_quality_checks.sql` | Silver | Cek kualitas `silver.orders` sebelum incremental load (0 duplikat). |
| 09 | `09_benchmark.sql` | Silver | Bandingkan bytes processed antara tabel berpartisi/cluster dan tanpa optimasi. |
| 10 | `10_merge.sql` | Silver (CDC) | Incremental load ke `silver.orders` (Opsi A `MERGE` untuk produksi, Opsi B DDL upsert untuk Sandbox). |
| 11 | `11_masking_view.sql` | Gold (Security) | Buat view `gold.v_analyst_users_masked` untuk menyamarkan `email` dan `no_hp`. |
| 12 | `12_olap.sql` | Silver (OLAP) | Query `ROLLUP` omzet, `DENSE_RANK` Top 3 seller per state, dan moving average 5 order (`ma_5`). |
| 13 | `13_gold_tables.sql` | Gold | Buat `sales_by_state_month`, `seller_performance`, dan tabel fitur `fitur_review`. |
| 14 | `14_bqml.sql` | Gold (BQML) | Latih model `gold.model_puas` (`LOGISTIC_REG`), evaluasi, dan simpan prediksi ke `gold.hasil_prediksi`. |

---

## Hasil Utama

- **Incremental Load (`10_merge.sql`):** Jumlah baris naik dari `88.605` menjadi `99.441` (`10.836` order baru masuk, `25` order diperbarui), `0` duplikat, dan idempoten saat dijalankan ulang (`10.861/10.861` sinkron).
- **Benchmark Optimasi (`09_benchmark.sql`):** Query filter bulan `201711` turun dari `1,94 MB` menjadi `151,59 KB` (hemat scan sekitar 92%).
- **Evaluasi BQML (`gold.model_puas`, `LOGISTIC_REG`, data uji >= `2018-05-01`):**

| Precision | Recall | Accuracy | F1-Score | Log Loss | ROC AUC |
| :---: | :---: | :---: | :---: | :---: | :---: |
| `0.8479` | `0.9702` | `0.8312` | `0.9049` | `0.4330` | `0.6544` |
