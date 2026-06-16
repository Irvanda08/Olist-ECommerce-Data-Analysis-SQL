# Olist E-Commerce: Data Analysis with SQL 🛒🗄️

![Project Status](https://img.shields.io/badge/Status-Completed-success)
![Tools](https://img.shields.io/badge/Tools-PostgreSQL%20%7C%20DBeaver-blue)
![Domain](https://img.shields.io/badge/Domain-E--Commerce%20%26%20Logistics-green)

---

## 📌 Business Overview & Problem Statement

The growth of the e-commerce industry demands continuous improvement in service quality and customer experience. According to reports by Statista and McKinsey, delivery performance and speed are the primary factors influencing customer loyalty on e-commerce platforms.

This project uses **SQL (PostgreSQL)** to analyze the Olist Brazil public e-commerce dataset — exploring sales patterns, delivery performance, and the relationship between delivery delays and customer review scores across 15,000 transaction records spanning 2016–2018.

> **"How do delivery speed and operational efficiency impact customer satisfaction on the Olist marketplace, and which product categories drive the most revenue?"**

---

## 🗂️ Repository Structure

```
olist-sql-data-analysis
│
├── README.md                                          # Main project documentation
├── sql/
│   └── Script-3.sql                                   # Full SQL script (cleaning, exploration, analysis, views)
├── output/
│   ├── viz_review_distribution.png                    # Review score distribution
│   ├── viz_review_vs_delivery_status.png              # Avg review by delivery status
│   ├── viz_revenue_by_category.png                    # Revenue ranking by category
│   ├── viz_order_status_distribution.png              # Order status breakdown
│   └── viz_payment_confirmation_delay.png             # Payment confirmation time anomalies
└── report/
    └── Mini_Project_SQL_Olist.pdf                     # Full presentation deck
```

---

## 🗃️ Dataset & Schema

This project uses **4 tables** from the Olist public dataset (each with 15,000 rows, sampled independently):

| Table | Description |
|-------|-------------|
| `orders` | Order lifecycle data — status, timestamps, delivery dates |
| `order_items` | Transaction details — product, seller, price, freight |
| `products` | Product catalog — category, weight, dimensions |
| `order_reviews` | Customer review scores and comments |

**Key challenge identified:** Since each table was sampled independently from the full 100K-row Olist dataset, foreign key references between tables were not fully consistent — resulting in only **155 fully connected rows** across all 4 tables via INNER JOIN. This was resolved by strategically joining `order_items` + `products` to maximize analytical coverage (6,755 matched rows).

---

## 💻 Tech Stack & SQL Pipeline

All analysis was performed using **PostgreSQL** with **DBeaver** as the database tool.

### 1. Data Preparation

**Schema Setup & Integrity Constraints:**
```sql
-- Primary key setup
ALTER TABLE products ADD CONSTRAINT pk_products PRIMARY KEY (product_id);
ALTER TABLE orders ADD CONSTRAINT pk_orders PRIMARY KEY (order_id);

-- Surrogate keys for tables with composite/duplicate PKs
ALTER TABLE order_items ADD COLUMN item_pk SERIAL;
ALTER TABLE order_items ADD CONSTRAINT pk_order_items PRIMARY KEY (item_pk);

ALTER TABLE order_reviews ADD COLUMN review_pk SERIAL;
ALTER TABLE order_reviews ADD CONSTRAINT pk_reviews PRIMARY KEY (review_pk);

-- NOT NULL constraints on critical columns
ALTER TABLE orders ALTER COLUMN order_id SET NOT NULL;
ALTER TABLE orders ALTER COLUMN order_status SET NOT NULL;
```

**Duplicate Detection:**
```sql
-- Detect duplicate review_ids used across multiple orders
SELECT review_id, COUNT(*) AS dup
FROM order_reviews
GROUP BY review_id
HAVING COUNT(*) > 1;
-- Result: 24 review_ids mapped to multiple order_ids (not true duplicates — validated as intentional)
```

**Missing Value Handling:**
```sql
-- Fill missing review text with placeholder values
UPDATE order_reviews
SET review_comment_title = CASE
    WHEN review_comment_title IS NULL OR TRIM(review_comment_title) = '' THEN 'no title'
    ELSE review_comment_title END,
review_comment_message = CASE
    WHEN review_comment_message IS NULL OR TRIM(review_comment_message) = '' THEN 'no comment'
    ELSE review_comment_message END;

-- Fill missing product category with 'unknown', fill numeric gaps with 0
UPDATE products
SET product_category_name = CASE
    WHEN product_category_name IS NULL OR TRIM(product_category_name) = '' THEN 'unknown'
    ELSE product_category_name END,
product_name_lenght = COALESCE(product_name_lenght, 0),
product_description_lenght = COALESCE(product_description_lenght, 0),
product_photos_qty = COALESCE(product_photos_qty, 0);
```

**Type Conversion:**
```sql
-- Convert shipping_limit_date from varchar to timestamp
ALTER TABLE order_items
ALTER COLUMN shipping_limit_date TYPE TIMESTAMP
USING shipping_limit_date::TIMESTAMP;

-- Convert review date columns
ALTER TABLE order_reviews
ALTER COLUMN review_creation_date TYPE DATE USING review_creation_date::DATE,
ALTER COLUMN review_answer_timestamp TYPE TIMESTAMP USING review_answer_timestamp::TIMESTAMP;
```

### 2. Data Exploration & Analysis Queries

**Revenue Ranking with Window Functions:**
```sql
-- RANK, DENSE_RANK, ROW_NUMBER comparison for category revenue
SELECT
    p.product_category_name,
    SUM(oi.price + oi.freight_value) AS total_revenue,
    RANK()       OVER(ORDER BY SUM(oi.price + oi.freight_value) DESC) AS rank,
    DENSE_RANK() OVER(ORDER BY SUM(oi.price + oi.freight_value) DESC) AS dense_rank,
    ROW_NUMBER() OVER(ORDER BY SUM(oi.price + oi.freight_value) DESC) AS row_num
FROM order_items oi
INNER JOIN products p ON p.product_id = oi.product_id
GROUP BY p.product_category_name
ORDER BY rank ASC;
```

**Delivery Delay vs Review Score (CTE Pipeline):**
```sql
WITH delivery_status AS (
    SELECT order_id,
           EXTRACT(DAY FROM (order_delivered_customer_date - order_estimated_delivery_date)) AS selisih_hari
    FROM orders
    WHERE order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
),
delivery_label AS (
    SELECT order_id, selisih_hari,
           CASE
               WHEN selisih_hari > 0 THEN 'terlambat'
               WHEN selisih_hari = 0 THEN 'tepat waktu'
               ELSE 'lebih cepat'
           END AS status_delivery
    FROM delivery_status
),
review_joined AS (
    SELECT dl.*, r.review_score
    FROM delivery_label dl
    INNER JOIN order_reviews r ON dl.order_id = r.order_id
)
SELECT status_delivery,
       COUNT(*) AS jumlah_order,
       AVG(review_score) AS avg_review_score
FROM review_joined
GROUP BY status_delivery
ORDER BY avg_review_score DESC;
```

**Monthly Revenue Trend with LAG:**
```sql
-- Month-over-month revenue change per category
SELECT
    DATE_TRUNC('month', oi.shipping_limit_date) AS bulan,
    p.product_category_name,
    ROUND(SUM(oi.price)::NUMERIC, 2) AS revenue_bulan_ini,
    ROUND(LAG(SUM(oi.price)) OVER(
        PARTITION BY p.product_category_name
        ORDER BY DATE_TRUNC('month', oi.shipping_limit_date)
    )::NUMERIC, 2) AS revenue_bulan_lalu,
    ROUND((SUM(oi.price) - LAG(SUM(oi.price)) OVER(
        PARTITION BY p.product_category_name
        ORDER BY DATE_TRUNC('month', oi.shipping_limit_date)
    ))::NUMERIC, 2) AS selisih_revenue
FROM order_items oi
INNER JOIN products p ON oi.product_id = p.product_id
GROUP BY DATE_TRUNC('month', oi.shipping_limit_date), p.product_category_name
ORDER BY p.product_category_name, bulan;
```

### 3. SQL Views (Reusable Dashboards)

Three SQL Views were created for reusable reporting:

```sql
-- View 1: Product Category Dashboard
CREATE OR REPLACE VIEW view_dashboard_kategori AS
SELECT p.product_category_name,
       COUNT(DISTINCT oi.order_id) AS total_order,
       ROUND(SUM(oi.price)::NUMERIC, 2) AS total_revenue,
       RANK() OVER(ORDER BY SUM(oi.price) DESC) AS revenue_rank
FROM order_items oi
INNER JOIN products p ON oi.product_id = p.product_id
GROUP BY p.product_category_name;

-- View 2: Customer Satisfaction Dashboard
CREATE OR REPLACE VIEW view_dashboard_kepuasan AS
SELECT o.order_status,
       ROUND(AVG(r.review_score)::NUMERIC, 2) AS avg_review_score,
       COUNT(CASE WHEN r.review_score >= 4 THEN 1 END) AS jumlah_review_baik,
       COUNT(CASE WHEN r.review_score <= 2 THEN 1 END) AS jumlah_review_buruk
FROM orders o
INNER JOIN order_reviews r ON o.order_id = r.order_id
GROUP BY o.order_status;

-- View 3: Monthly Order & Revenue Trend
CREATE OR REPLACE VIEW view_dashboard_tren AS
SELECT DATE_TRUNC('month', o.order_purchase_timestamp) AS bulan,
       COUNT(DISTINCT o.order_id) AS total_order,
       LAG(COUNT(DISTINCT o.order_id)) OVER(ORDER BY DATE_TRUNC('month', o.order_purchase_timestamp)) AS order_bulan_lalu
FROM orders o
INNER JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY DATE_TRUNC('month', o.order_purchase_timestamp);
```

---

## 🔍 Key Insights & Findings

### 1. ⭐ Customer Satisfaction is Delivery-Dependent

**76% of all reviews are positive (score 4–5)**, indicating generally strong customer satisfaction. However, delivery timeliness proves to be the single biggest driver of review scores:

| Delivery Status | Total Orders | Avg Review Score |
|----------------|-------------|-----------------|
| Delivered early | 1,944 | **4.29** |
| On time | 47 | 4.04 |
| Late | 157 | **2.54** |

Late deliveries receive a review score **40% lower** than early deliveries — a direct, measurable impact on customer experience.

### 2. 🚚 Operational Performance: Strong Overall, With Critical Exceptions

**97% of orders (14,552 out of 15,000) were successfully delivered**, reflecting solid operational health. However, two critical anomalies were uncovered:

- **Payment confirmation delay:** Several orders took **4–7 days** to receive payment confirmation — far below the industry standard of minutes-to-hours for digital payments (maximum 164 hours documented).
- **Extreme seller processing time:** The automotive category showed a case of **61 days** from order approval to carrier handoff, compared to a typical 1–3 day standard.

### 3. 💰 Revenue is Diversified Across Categories

Revenue is not concentrated in a single category — the top 5 contributors are spread across lifestyle and wellness:

| Rank | Category | Revenue |
|------|----------|---------|
| 1 | beleza_saude (Beauty & Health) | R$84,123 |
| 2 | cama_mesa_banho (Bed, Table & Bath) | R$74,360 |
| 3 | relogios_presentes (Watches & Gifts) | R$74,056 |
| 4 | esporte_lazer (Sports & Leisure) | R$66,878 |
| 5 | moveis_decoracao (Furniture & Decor) | R$58,060 |

This diversification reduces business risk from reliance on a single product segment.

### 4. 🖥️ PC/Electronics Commands the Highest Average Price

The `pcs` (computers) category has the **highest average item price at R$1,408** — making it a high-value but lower-volume category compared to lifestyle products.

---

## 💡 Strategic Recommendations

**1. Automate Payment Confirmation**
Payment approval delays of up to 164 hours are not acceptable. Target: **≤ 2 hours** for digital payments, **≤ 24 hours** for bank transfers. Automated payment gateway validation should be implemented immediately.

**2. Implement Late-Delivery Recovery Program**
For the 157 confirmed late deliveries, a proactive compensation system (discount voucher or free shipping on next order) should be triggered automatically. Converting a poor experience into a loyalty touchpoint can significantly improve long-term retention.

**3. Enforce Seller Processing SLA for Heavy Categories**
The automotive and sports categories showed extreme processing times. Implement a **maximum 3-day seller processing SLA** with escalation alerts at 24 hours and automatic order cancellation risk flags at 72 hours.

**4. Add Review Gate: Delivered-Only Reviews**
Reviews were found on orders with status `shipped`, `processing`, and `invoiced` — meaning customers can submit reviews **before receiving their order**. A system-level validation should be added to restrict review submission until `order_status = 'delivered'`.

**5. Expand Dataset to Full 100K Olist Records**
The 15,000-row independent sample per table caused significant FK mismatches (only 155 rows fully joined across all 4 tables). Rerunning this analysis on the full Olist dataset would yield statistically robust results across all categories.

---

## 📂 Dataset Information

| Attribute | Detail |
|-----------|--------|
| **Dataset** | Olist Brazilian E-Commerce Public Dataset |
| **Source** | [Kaggle — Olist Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) |
| **Year** | 2016 – 2018 |
| **Tables** | 4 (orders, order_items, products, order_reviews) |
| **Rows per table** | 15,000 |
| **Database** | PostgreSQL |
| **Tool** | DBeaver |

---

## 👤 Author

**Benedictus Irvanda Nugroho**
Data Analytics Portfolio Project · 2026

Focused on transforming raw business data into actionable insights through systematic data cleaning, rigorous exploratory analysis, and business intelligence reporting.

* **LinkedIn:** [irvandanugroho](https://linkedin.com/in/irvandanugroho/)
* **GitHub:** [Irvanda08](https://github.com/Irvanda08)
* **Email:** irvandanugroho08@gmail.com

---

*This project was completed as part of a professional Data Analytics portfolio (2026).*
