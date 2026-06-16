--Mini Project Data Analysis with SQL

-- Menambahkan primary key dan foreign key dengan metode ALTER TABLE

alter table products add constraint pk_products primary key (product_id);
alter table orders add constraint pk_orders primary key (order_id);
alter table order_reviews add constraint pk_reviews primary key (review_id);
alter table order_items add constraint pk_order_items primary key (order_id, order_item_id);

-- cek jumlah baris setiap tabel
select count(*)
from products;

select count(*)
from order_items;

select count(*)
from order_reviews;

select count(*)
from orders;

-- Memeriksa tipe data semua tabel
select 
    table_name, 
    column_name, 
    data_type,
    character_maximum_length as max_length
from information_schema.columns
where table_schema = 'public'
  and table_name in ('products', 'orders', 'order_items', 'order_reviews')
order by table_name, ordinal_position;

-- ============================================
-- step 1: cek duplikat semua tabel
-- ============================================

-- ────────────────────────────────────────────
-- 1. products
-- ────────────────────────────────────────────

-- cek dup id
select product_id, count(*) as dup
from products
group by product_id
having count(*) > 1;

-- cek dup detail (lihat baris yang duplikat)
select *
from products
where product_id in (
    select product_id
    from products
    group by product_id
    having count(*) > 1
)
order by product_id;

-- cek dup 1 row (benar-benar identik semua kolom)
select product_id, product_category_name, product_name_lenght,
       product_description_lenght, product_photos_qty, product_weight_g,
       product_length_cm, product_height_cm, product_width_cm,
       count(*) as dup
from products
group by product_id, product_category_name, product_name_lenght,
         product_description_lenght, product_photos_qty, product_weight_g,
         product_length_cm, product_height_cm, product_width_cm
having count(*) > 1;

-- ────────────────────────────────────────────
-- 2. orders
-- ────────────────────────────────────────────

-- cek dup id
select order_id, count(*) as dup
from orders
group by order_id
having count(*) > 1;

-- cek dup detail (lihat baris yang duplikat)
select *
from orders
where order_id in (
    select order_id
    from orders
    group by order_id
    having count(*) > 1
)
order by order_id;

-- cek dup 1 row (benar-benar identik semua kolom)
select order_id, customer_id, order_status, order_purchase_timestamp,
       order_approved_at, order_delivered_carrier_date,
       order_delivered_customer_date, order_estimated_delivery_date,
       count(*) as dup
from orders
group by order_id, customer_id, order_status, order_purchase_timestamp,
         order_approved_at, order_delivered_carrier_date,
         order_delivered_customer_date, order_estimated_delivery_date
having count(*) > 1;

-- ────────────────────────────────────────────
-- 3. order_reviews
-- ────────────────────────────────────────────

-- cek dup id
select review_id, count(*) as dup
from order_reviews
group by review_id
having count(*) > 1;

select count(*)
from(
	select review_id
	from order_reviews
	group by review_id
	having count(*) > 1
);

-- cek dup detail (lihat baris yang duplikat)
select *
from order_reviews
where review_id in (
    select review_id
    from order_reviews
    group by review_id
    having count(*) > 1
)
order by review_id;

-- cek dup 1 row (benar-benar identik semua kolom)
select review_id, order_id, review_score, review_comment_title,
       review_comment_message, review_creation_date,
       review_answer_timestamp,
       count(*) as dup
from order_reviews
group by review_id, order_id, review_score, review_comment_title,
         review_comment_message, review_creation_date,
         review_answer_timestamp
having count(*) > 1;

-- ────────────────────────────────────────────
-- 4. order_items
-- ────────────────────────────────────────────

-- cek dup id
select order_id ,count(*) as dup
from order_items
group by order_id
having count(*) > 1;

select count(*)
from(
	select order_id
	from order_items
	group by order_id
	having count(*) > 1
);

-- cek dup detail (lihat baris yang duplikat)
select *
from order_items
where (order_id) in (
    select order_id
    from order_items
    group by order_id
    having count(*) > 1
)
order by order_id;

-- cek dup 1 row (benar-benar identik semua kolom)
select order_id, order_item_id, product_id, seller_id,
       shipping_limit_date, price, freight_value,
       count(*) as dup
from order_items
group by order_id, order_item_id, product_id, seller_id,
         shipping_limit_date, price, freight_value
having count(*) > 1;


-- ────────────────────────────────
-- order_items: tambah surrogate key
-- ────────────────────────────────

-- step 1: tambah kolom serial sebagai pk
alter table order_items
add column item_pk serial;

-- step 2: jadikan pk
alter table order_items
add constraint pk_order_items primary key (item_pk);

-- step 3: verifikasi
select item_pk, order_id, order_item_id, product_id
from order_items
order by item_pk
limit 10;

-- ────────────────────────────────
-- order_reviews: tambah surrogate key
-- ────────────────────────────────

-- step 1: tambah kolom serial sebagai pk
alter table order_reviews
add column review_pk serial;

-- step 2: jadikan pk
alter table order_reviews
add constraint pk_reviews primary key (review_pk);

-- step 3: verifikasi
select review_pk, review_id, order_id
from order_reviews
order by review_pk
limit 10;


-- cek orders → order_items (berapa order_id di order_items yang tidak ada di orders?)
select count(*)
from order_items
where order_id not in (select order_id from orders);

-- cek orders → order_reviews
select count(*)
from order_reviews
where order_id not in (select order_id from orders);

-- cek order_items → products
select count(*)
from order_items
where product_id not in (select product_id from products);


-- ==========================
-- ddl: not null constraints
-- ==========================

-- products
alter table products
alter column product_id set not null,
alter column product_category_name set not null;

-- orders
alter table orders
alter column order_id set not null,
alter column customer_id set not null,
alter column order_status set not null,
alter column order_purchase_timestamp set not null;

-- order_items
alter table order_items
alter column order_id set not null,
alter column product_id set not null,
alter column price set not null,
alter column freight_value set not null;

-- order_reviews
alter table order_reviews
alter column review_id set not null,
alter column order_id set not null,
alter column review_score set not null;

-- CEK MISSING VALUES
-- ORDERS
select 
'order_id' as column_name, 
count(*) filter 
	(where order_id is null 
	or trim(order_id) = '') as missing_count from orders
union all
select 
'customer_id', 
count(*) filter 
	(where customer_id is null 
	or trim(customer_id) = '') from orders
union all
select 
'order_status', 
count(*) filter 
	(where order_status is null 
	or trim(order_status) = '') from orders
union all
select 
'order_purchase_timestamp', 
count(*) filter 
	(where order_purchase_timestamp is null 
	or trim(order_purchase_timestamp) = '') from orders
union all
select 
'order_approved_at', 
count(*) filter 
	(where order_approved_at is null 
	or trim(order_approved_at) = '') from orders
union all
select 
'order_delivered_carrier_date', 
count(*) filter 
	(where order_delivered_carrier_date is null 
	or trim(order_delivered_carrier_date) = '') from orders
union all
select 
'order_delivered_customer_date', 
count(*) filter 
	(where order_delivered_customer_date is null
	or trim(order_delivered_customer_date) = '') from orders
union all
select 
'order_estimated_delivery_date', 
count(*) filter 
	(where order_estimated_delivery_date is null
	or trim(order_estimated_delivery_date) = '') from orders;

-- ORDER ITEMS
select 
'order_id' as column_name, 
count(*) filter 
	(where order_id is null 
	or trim(order_id) = '') as missing_count from order_items
union all
select 
'product_id', 
count(*) filter 
	(where product_id is null 
	or trim(product_id) = '') from order_items
union all
select 'seller_id', count(*) filter (where seller_id is null or trim(seller_id) = '') from order_items
union all
select 'shipping_limit_date', count(*) filter (where shipping_limit_date is null or trim(shipping_limit_date) = '') from order_items
union all
select 'price', count(*) filter (where price is null) from order_items -- numerik tidak bisa di-trim
union all
select 'freight_value', count(*) filter (where freight_value is null) from order_items; -- numerik tidak bisa di-trim

--PRODUCTS
select 
'product_id' as column_name, 
count(*) filter 
	(where product_id is null 
	or trim(product_id) = '') as missing_count from products
union all
select 
'product_category_name', 
count(*) filter 
	(where product_category_name is null 
	or trim(product_category_name) = '') from products
union all
select 'product_name_lenght', count(*) filter (where product_name_lenght is null) from products -- numerik tidak bisa di-trim
union all
select 'product_description_lenght', count(*) filter (where product_description_lenght is null) from products
union all
select 'product_photos_qty', count(*) filter (where product_photos_qty is null) from products
union all
select 'product_weight_g', count(*) filter (where product_weight_g is null) from products
union all
select 'product_length_cm', count(*) filter (where product_length_cm is null) from products
union all
select 'product_height_cm', count(*) filter (where product_height_cm is null) from products
union all
select 'product_width_cm', count(*) filter (where product_width_cm is null) from products;

-- ORDER REVIEWS
select 
'review_id' as column_name, 
count(*) filter 
	(where review_id is null 
	or trim(review_id) = '') as missing_count from order_reviews
union all
select 
'order_id', 
count(*) filter 
	(where order_id is null 
	or trim(order_id) = '') from order_reviews
union all
select 'review_score', count(*) filter (where review_score is null) from order_reviews -- numerik tidak bisa di-trim
union all
select 'review_comment_title', count(*) filter (where review_comment_title is null or trim(review_comment_title) = '') from order_reviews
union all
select 'review_comment_message', count(*) filter (where review_comment_message is null or trim(review_comment_message) = '') from order_reviews
union all
select 'review_creation_date', count(*) filter (where review_creation_date is null or trim(review_creation_date) = '') from order_reviews
union all
select 'review_answer_timestamp', count(*) filter (where review_answer_timestamp is null or trim(review_answer_timestamp) = '') from order_reviews;

-- cek unique values di product_category_name
select distinct product_category_name 
from products 
order by product_category_name;

select count(distinct product_category_name)
from products;

-- cek unique values di order_status
select distinct order_status
from orders
order by order_status;

select count(distinct order_status)
from orders;

-- HANDLING MISSING VALUES

--Membersihkan tabel order_reviews

select review_comment_title
from order_reviews
where review_comment_title is null or trim(review_comment_title) = '';

update order_reviews
set review_comment_title = case
		when review_comment_title is null or trim(review_comment_title) = '' then 'no title'
		else review_comment_title
	end,
review_comment_message = case 
        when review_comment_message is null or trim(review_comment_message) = '' then 'no comment' 
        else review_comment_message 
    end;

-- Membersihkan Tabel products
-- untuk handling missing values 1 baris tidak memakai avg, oleh karena itu dilakukan penghapusan 1 baris yang data nya null
select *
from products
where product_weight_g is null
   and product_length_cm is null
   and product_height_cm is null
   and product_width_cm is null;

delete from products 
where product_weight_g is null;

-- cek lagi missing values
-- PRODUCTS
select 'product_id' as column_name, count(*) filter (where product_id is null or trim(product_id) = '') as missing_count from products
union all
select 'product_category_name', count(*) filter (where product_category_name is null or trim(product_category_name) = '') from products
union all
select 'product_name_lenght', count(*) filter (where product_name_lenght is null) from products -- numerik tidak bisa di-trim
union all
select 'product_description_lenght', count(*) filter (where product_description_lenght is null) from products
union all
select 'product_photos_qty', count(*) filter (where product_photos_qty is null) from products
union all
select 'product_weight_g', count(*) filter (where product_weight_g is null) from products
union all
select 'product_length_cm', count(*) filter (where product_length_cm is null) from products
union all
select 'product_height_cm', count(*) filter (where product_height_cm is null) from products
union all
select 'product_width_cm', count(*) filter (where product_width_cm is null) from products;

select * 
from products 
where product_category_name is null or trim(product_category_name) = '';

-- mengelompokkan category name yang missing dengan unknown. serta memberikan 0 pada jumlah foto dan teks
update products
set product_category_name = case 
        when product_category_name is null or trim(product_category_name) = '' then 'unknown'
        else product_category_name 
    end,
    product_name_lenght = coalesce(product_name_lenght, 0),
    product_description_lenght = coalesce(product_description_lenght, 0),
    product_photos_qty = coalesce(product_photos_qty, 0)
where product_category_name is null or trim(product_category_name) = '';

-- cek lagi missing values
--PRODUCTS
select 'product_id' as column_name, count(*) filter (where product_id is null or trim(product_id) = '') as missing_count from products
union all
select 'product_category_name', count(*) filter (where product_category_name is null or trim(product_category_name) = '') from products
union all
select 'product_name_lenght', count(*) filter (where product_name_lenght is null) from products -- numerik tidak bisa di-trim
union all
select 'product_description_lenght', count(*) filter (where product_description_lenght is null) from products
union all
select 'product_photos_qty', count(*) filter (where product_photos_qty is null) from products
union all
select 'product_weight_g', count(*) filter (where product_weight_g is null) from products
union all
select 'product_length_cm', count(*) filter (where product_length_cm is null) from products
union all
select 'product_height_cm', count(*) filter (where product_height_cm is null) from products
union all
select 'product_width_cm', count(*) filter (where product_width_cm is null) from products;


-- tabel orders
--bersihkan string kosong atau spasi pada kolom tanggal di tabel orders menjadi NULL murni

update orders
set order_approved_at = case when trim(order_approved_at) = '' then null else order_approved_at end,
    order_delivered_carrier_date = case when trim(order_delivered_carrier_date) = '' then null else order_delivered_carrier_date end,
    order_delivered_customer_date = case when trim(order_delivered_customer_date) = '' then null else order_delivered_customer_date end;

-- cek missing table orders
-- ORDERS
select 'order_id' as column_name, count(*) filter (where order_id is null or trim(order_id) = '') as missing_count from orders
union all
select 'customer_id', count(*) filter (where customer_id is null or trim(customer_id) = '') from orders
union all
select 'order_status', count(*) filter (where order_status is null or trim(order_status) = '') from orders
union all
select 'order_purchase_timestamp', count(*) filter (where order_purchase_timestamp is null or trim(order_purchase_timestamp) = '') from orders
union all
select 'order_approved_at', count(*) filter (where order_approved_at is null or trim(order_approved_at) = '') from orders
union all
select 'order_delivered_carrier_date', count(*) filter (where order_delivered_carrier_date is null or trim(order_delivered_carrier_date) = '') from orders
union all
select 'order_delivered_customer_date', count(*) filter (where order_delivered_customer_date is null or trim(order_delivered_customer_date) = '') from orders
union all
select 'order_estimated_delivery_date', count(*) filter (where order_estimated_delivery_date is null or trim(order_estimated_delivery_date) = '') from orders;

-- =============================
-- OUTLIER
-- =============================
select * from order_reviews where review_score not between 1 and 5;

select * from order_items where price <= 0;
select * from order_items where freight_value < 0;

-- Deteksi outlier pada kolom price
-- Menghitung jumlah outlier harga
with stats as (
  select
    percentile_cont(0.25) within group (order by price) as q1,
    percentile_cont(0.75) within group (order by price) as q3
  from order_items
),
bounds as (
  select
    (q1 - 1.5 * (q3 - q1)) as lower_bound,
    (q3 + 1.5 * (q3 - q1)) as upper_bound
  from stats
)
select
  count(*) as total_outlier
from order_items d
cross join bounds
where d.price < lower_bound
   or d.price > upper_bound;

-- Menampilkan detail baris data outlier harga
with stats as (
  select
    percentile_cont(0.25) within group (order by price) as q1,
    percentile_cont(0.75) within group (order by price) as q3
  from order_items
),
bounds as (
  select
    (q1 - 1.5 * (q3 - q1)) as lower_bound,
    (q3 + 1.5 * (q3 - q1)) as upper_bound
  from stats
)
select * from bounds;


-- FREIGHT VALUE

-- Menghitung jumlah outlier freight value
with stats as (
  select
    percentile_cont(0.25) within group (order by freight_value) as q1,
    percentile_cont(0.75) within group (order by freight_value) as q3
  from order_items
),
bounds as (
  select
    (q1 - 1.5 * (q3 - q1)) as lower_bound,
    (q3 + 1.5 * (q3 - q1)) as upper_bound
  from stats
)
select
  count(*) as total_outlier
from order_items d
cross join bounds
where d.freight_value < lower_bound
   or d.freight_value > upper_bound;

with stats as (
  select
    percentile_cont(0.25) within group (order by freight_value) as q1,
    percentile_cont(0.75) within group (order by freight_value) as q3
  from order_items
),
bounds as (
  select
    (q1 - 1.5 * (q3 - q1)) as lower_bound,
    (q3 + 1.5 * (q3 - q1)) as upper_bound
  from stats
)
select * from bounds;



-- =============================
-- TYPE CONVERSION
-- =============================

-- cek tipe data semua kolom per tabel
select 
    table_name, 
    column_name, 
    data_type,
    character_maximum_length as max_length
from information_schema.columns
where table_schema = 'docs'
  and table_name in ('products', 'orders', 'order_items', 'order_reviews')
order by table_name, ordinal_position;


-- mengubah tipe data di tabel order_items
alter table order_items
alter column shipping_limit_date type timestamp
    using shipping_limit_date::timestamp;

-- mengubah tipe data di tabel order reviws
alter table order_reviews
alter column review_creation_date type date
    using review_creation_date::date,
alter column review_answer_timestamp type timestamp
    using review_answer_timestamp::timestamp;

-- mengubah tipe data di tabel orders (semua kolom tanggal)
alter table orders
alter column order_purchase_timestamp type timestamp
    using order_purchase_timestamp::timestamp,
alter column order_approved_at type timestamp
    using order_approved_at::timestamp,
alter column order_delivered_carrier_date type timestamp
    using order_delivered_carrier_date::timestamp,
alter column order_delivered_customer_date type timestamp
    using order_delivered_customer_date::timestamp,
alter column order_estimated_delivery_date type timestamp
    using order_estimated_delivery_date::timestamp;

-- mengubah tipe data di tabel products (real -> integer karena jumlah/panjang tidak mungkin desimal)
alter table products
alter column product_name_lenght type integer
    using product_name_lenght::integer,
alter column product_description_lenght type integer
    using product_description_lenght::integer,
alter column product_photos_qty type integer
    using product_photos_qty::integer;

-- cek tipe data kembali
select 
    table_name, 
    column_name, 
    data_type,
    character_maximum_length as max_length
from information_schema.columns
where table_schema = 'public'
  and table_name in ('products', 'orders', 'order_items', 'order_reviews')
order by table_name, ordinal_position;

-- ============================================
-- Data Quality Issue
-- ============================================
-- tampilkan ukuran dataset semua tabel
-- visualisasi ketidaksinkronan FK
select
    'order_items → orders'    as relasi,
    count(*)                  as tidak_match
from order_items
where order_id not in (select order_id from orders)
union all
select
    'order_reviews → orders',
    count(*)
from order_reviews
where order_id not in (select order_id from orders)
union all
select
    'order_items → products',
    count(*)
from order_items
where product_id not in (select product_id from products);

-- ============================================
-- create connected table (4 tabel terkoneksi)
-- hanya mengambil data yang benar-benar match
-- ============================================

create table olist_connected as
select
    o.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    oi.item_pk,
    oi.order_item_id,
    oi.seller_id,
    oi.price,
    oi.freight_value,
    oi.shipping_limit_date,
    p.product_id,
    p.product_category_name,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,
    r.review_pk,
    r.review_id,
    r.review_score,
    r.review_comment_title,
    r.review_comment_message,
    r.review_creation_date
from order_items oi
inner join orders o on oi.order_id = o.order_id
inner join products p on oi.product_id = p.product_id
inner join order_reviews r on oi.order_id = r.order_id;

-- cek hasilnya
select count(*) from olist_connected;
select * from olist_connected limit 10;
-- didapat bahwa setelah join 4 tabel terdapat 155 data saja yang connected antar 4 tabel tersebut

-- ============================================
-- joined table: order_items + products
-- (untuk memenuhi relasi fk yang valid)
-- karena data sebelumnya hanya ditemukan 155 yang connected
-- ============================================

create table joined_items_products as
select
    oi.item_pk,
    oi.order_id,
    oi.order_item_id,
    oi.seller_id,
    oi.price,
    oi.freight_value,
    oi.shipping_limit_date,
    p.product_id,
    p.product_category_name,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm
from order_items oi
inner join products p on oi.product_id = p.product_id;

-- cek jumlah baris
select count(*) from joined_items_products;

-- tambah pk di joined table
alter table joined_items_products
add constraint pk_joined_items_products primary key (item_pk);

-- tambah fk ke products
alter table joined_items_products
add constraint fk_joined_to_products
foreign key (product_id) references products(product_id);

-- tambah fk ke order_items
alter table joined_items_products
add constraint fk_joined_to_order_items
foreign key (item_pk) references order_items(item_pk);

-- hapus fk item_pk yang kurang bermakna
alter table joined_items_products
drop constraint fk_joined_to_order_items;

-- cek dulu apakah order_id bisa dibuat fk ke orders
select count(*)
from joined_items_products
where order_id not in (select order_id from orders);

-- ============================================
-- dml: insert, update, delete
-- (demonstrasi manipulasi data)
-- ============================================

-- insert: tambah produk dummy untuk demo
insert into products (
    product_id, product_category_name,
    product_name_lenght, product_description_lenght,
    product_photos_qty, product_weight_g,
    product_length_cm, product_height_cm, product_width_cm
)
values (
    'dummy_product_001', 'eletronicos',
    40, 500, 3, 300, 20, 10, 15
);

-- verifikasi insert
select * from products where product_id = 'dummy_product_001';

-- update: ubah kategori produk dummy
update products
set product_category_name = 'informatica_acessorios'
where product_id = 'dummy_product_001';

-- verifikasi update
select product_id, product_category_name
from products
where product_id = 'dummy_product_001';

-- delete: hapus produk dummy setelah demo
delete from products
where product_id = 'dummy_product_001';

-- verifikasi delete
select * from products where product_id = 'dummy_product_001';


-- ======================================
-- BASIC SQL
-- ======================================

-- Distribusi kategori produk
-- Berapa jumlah produk per kategori? Kategori terbanyak & tersedikit
select product_category_name, count(product_category_name) as jumlah
from products
group by product_category_name 
order by jumlah desc;

select product_category_name, count(product_category_name) as jumlah
from products
group by product_category_name 
order by jumlah asc;

-- Statistik harga & ongkir
select p.product_category_name, 
	sum(o.price) as total_price, 
	avg(o.price) as avg_price, 
	min(o.price) as min_price, 
	max(o.price) as max_price
from order_items o
inner join products p
on p.product_id = o.product_id
group by p.product_category_name
order by avg(price) desc;

-- Distribusi review score
-- berapa banyak review score 1-5?
select review_score, count(review_score) as jumlah, 
	round(count(*) * 100.0 / (select count(*) from order_reviews), 2) as persentase
from order_reviews
group by review_score
order by jumlah desc;

select review_score, count(review_score) as jumlah
from order_reviews
group by review_score
having review_score <= 2
order by jumlah desc;

-- Status order
-- berapa jumlah order per status?
select order_status, count(order_status) as jumlah,
	round(count(*) * 100.0/ (select count(*) from orders), 2) as persentase
from orders
group by order_status
order by jumlah desc;

-- ======================================
-- Intermediate SQL
-- ======================================

-- Revenue per kategori produk
-- Total revenue (price + freight) per kategori — JOIN order_items & products
select p.product_category_name, sum(oi.price + oi.freight_value) as revenue
from products p
inner join order_items oi 
on p.product_id = oi.product_id
group by p.product_category_name
order by revenue desc;

-- Rata-rata review per status order
-- Apakah order delivered punya review lebih baik dari cancelled?
select o.order_status, avg(r.review_score) as rata_rata
from orders o
inner join order_reviews r
on o.order_id = r.order_id 
group by o.order_status
order by rata_rata desc;

-- Segmentasi harga produk
-- kategorikan produk: murah/sedang/mahal berdasarkan price
select oi.order_id,
	p.product_category_name,
	oi.price,
	case
		when oi.price < 50 then 'murah'
		when oi.price < 200 then 'sedang'
		else 'mahal'
	end as segmen_harga
from order_items oi
inner join products p
on oi.product_id = p.product_id
order by oi.price desc;
	
-- agregasi per segmen (berapa produk di tiap segmen)
select
    case
        when oi.price < 50 then 'murah'
        when oi.price < 200 then 'sedang'
        else 'mahal'
    end as segmen_harga,
    count(*) as jumlah_item,
    round(avg(oi.price)::numeric, 2) as avg_price
from order_items oi
group by segmen_harga
order by avg_price;

-- Produk terlaris vs tidak pernah terjual
select p.product_category_name, 
	count(oi.product_id) as total_terjual
from products p
inner join order_items oi
on p.product_id = oi.product_id
group by p.product_category_name 
order by total_terjual desc;

-- produk yang tidak pernah terjual
select 
	p.product_category_name,
	count(p.product_id) as jumlah
from products p
left join order_items oi
on p.product_id = oi.product_id 
where oi.product_id is null
group by p.product_category_name  
order by jumlah desc;

-- Kategori dengan avg price di atas rata-rata semua kategori
select p.product_category_name,
	avg(oi.price) as avg_price
from order_items oi
inner join products p on oi.product_id = p.product_id
group by p.product_category_name
having avg(oi.price) > (
	select avg(price)
	from order_items
)
order by avg_price desc;


-- ======================================
-- Advanced SQL
-- ======================================

-- Ranking kategori by revenue
select 
	p.product_category_name,
	sum(oi.price + oi.freight_value) as revenue,
	rank() over(
		order by sum(oi.price + oi.freight_value) desc
	) as rank
from order_items oi
inner join products p
on p.product_id = oi.product_id
group by p.product_category_name
order by rank asc;

-- tampilkan rank, dense_rank, row_number sekaligus untuk perbandingan
select
    p.product_category_name,
    sum(oi.price + oi.freight_value)  as total_revenue,
    rank()       over(order by sum(oi.price + oi.freight_value) desc) as rank,
    dense_rank() over(order by sum(oi.price + oi.freight_value) desc) as dense_rank,
    row_number() over(order by sum(oi.price + oi.freight_value) desc) as row_num
from order_items oi
inner join products p on p.product_id = oi.product_id
group by p.product_category_name
order by rank asc;

-- Top 10 Category by revenue
select * from (
    select p.product_category_name,
           sum(oi.price + oi.freight_value) as revenue,
           rank() over(order by sum(oi.price + oi.freight_value) desc) as rank
    from order_items oi
    inner join products p on p.product_id = oi.product_id
    group by p.product_category_name
) ranked
where rank <= 10;

-- Analisis kecepatan konfirmasi pembayaran
select 
	o.order_purchase_timestamp,
	o.order_approved_at,
	p.product_category_name,
	(o.order_approved_at - o.order_purchase_timestamp) as kecepatan_konfirmasi,
	extract(epoch from (o.order_approved_at - o.order_purchase_timestamp))/3600 as kecepatan_jam
from orders o
inner join order_items oi
on o.order_id = oi.order_id 
inner join products p
on oi.product_id = p.product_id 
where o.order_purchase_timestamp is not null
	and o.order_approved_at is not null
order by kecepatan_konfirmasi desc;


-- Analisis waktu proses penjual
select 
	o.order_delivered_carrier_date, 
	o.order_approved_at,
	(o.order_delivered_carrier_date - o.order_approved_at) waktu_proses_penjual,
	p.product_category_name
from orders o
inner join order_items oi 
on o.order_id = oi.order_id 
inner join products p
on oi.product_id = p.product_id 
where o.order_delivered_carrier_date is not null
	and o.order_approved_at is not null
order by waktu_proses_penjual desc;

-- cari kategori produk yang prosesnya paling lambat
select
	p.product_category_name,
	-- Menghitung selisih detik (EPOCH), dibagi 86400 (detik/hari), lalu dibulatkan
	avg(extract(epoch from(o.order_delivered_carrier_date - o.order_approved_at))/86400)::numeric as avg_proses_hari,
	count(distinct o.order_id) as total_pesanan
from orders o
inner join order_items oi 
on o.order_id = oi.order_id 
inner join products p
on oi.product_id = p.product_id 
where o.order_delivered_carrier_date is not null
	and o.order_approved_at is not null
group by p.product_category_name
order by avg_proses_hari desc;

-- Total waktu tunggu pelanggan sejak pesan sampai barang diterima
select
    p.product_category_name,
    round(avg(p.product_weight_g/1000.0)::numeric, 2) as avg_weight_g,
    avg(extract(epoch from (
        o.order_delivered_customer_date - o.order_purchase_timestamp
    ))/86400) as total_tunggu_hari
from orders o
inner join order_items oi
on o.order_id = oi.order_id
inner join products p
on oi.product_id = p.product_id
where o.order_delivered_customer_date is not null
  and o.order_purchase_timestamp is not null
  and p.product_weight_g is not null
group by p.product_category_name
order by total_tunggu_hari desc;


-- Analisis keterlambatan delivery vs review score
with delivery_status as(
--cte 1: hitung selisih hari delivered vs estimated
	select 
		order_id,
		order_status,
		order_delivered_customer_date,
		order_estimated_delivery_date,
		extract(day from (
            order_delivered_customer_date - order_estimated_delivery_date
        )) as selisih_hari
	from orders
	where order_delivered_customer_date is not null
      and order_estimated_delivery_date is not null
),
delivery_label as(
--cte 2: beri label terlambat/tepat waktu/lebih cepat
	select
		order_id,
		selisih_hari,
		case
			when selisih_hari > 0 then 'terlambat'
			when selisih_hari = 0 then 'tepat waktu'
			else 'lebih cepat'
		end as status_delivery
	from delivery_status
),
review_joined as(
--	cte 3: join dengan review score
	select
		dl.order_id,
		dl.selisih_hari,
		dl.status_delivery,
		r.review_score
	from delivery_label dl
	inner join order_reviews r
	on dl.order_id = r.order_id
)
-- hasil akhir: rata-rata review per status delivery
select
	status_delivery,
	count(*) as jumlah_order,
	avg(review_score) as avg_review_score,
	avg(selisih_hari) as avg_selisih_hari
from review_joined
group by status_delivery
order by avg_review_score desc;


-- window function: lag
-- tren revenue bulanan per kategori
-- (selisih revenue vs bulan sebelumnya)

select
    date_trunc('month', oi.shipping_limit_date) as bulan,
    p.product_category_name,
    round(sum(oi.price)::numeric, 2) as revenue_bulan_ini,
    round(lag(sum(oi.price)) over(
        partition by p.product_category_name
        order by date_trunc('month', oi.shipping_limit_date)
    )::numeric, 2)as revenue_bulan_lalu,
    round((sum(oi.price) - lag(sum(oi.price)) over(
        partition by p.product_category_name
        order by date_trunc('month', oi.shipping_limit_date)
    ))::numeric, 2) as selisih_revenue
from order_items oi
inner join products p on oi.product_id = p.product_id
group by
    date_trunc('month', oi.shipping_limit_date),
    p.product_category_name
order by p.product_category_name, bulan;

-- ============================================
-- view 1: dashboard kategori produk
-- ============================================

create or replace view view_dashboard_kategori as
select
    p.product_category_name,
    count(distinct oi.order_id) as total_order,
    count(oi.item_pk) as total_item_terjual,
    round(sum(oi.price)::numeric, 2) as total_revenue,
    round(avg(oi.price)::numeric, 2) as avg_harga,
    round(avg(oi.freight_value)::numeric, 2) as avg_ongkir,
    rank() over(
        order by sum(oi.price) desc
    ) as revenue_rank
from order_items oi
inner join products p on oi.product_id = p.product_id
group by p.product_category_name
order by total_revenue desc;

-- cek view
select * from view_dashboard_kategori limit 10;

-- ============================================
-- view 2: dashboard kepuasan pelanggan
-- ============================================

create or replace view view_dashboard_kepuasan as
select
    o.order_status,
    count(r.review_pk) as jumlah_review,
    round(avg(r.review_score)::numeric, 2) as avg_review_score,
    count(case when r.review_score <= 2
               then 1 end) as jumlah_review_buruk,
    count(case when r.review_score >= 4
               then 1 end) as jumlah_review_baik,
    round(count(case when r.review_score <= 2
                     then 1 end) * 100.0
          / count(r.review_pk), 2) as pct_review_buruk
from orders o
inner join order_reviews r on o.order_id = r.order_id
group by o.order_status
order by avg_review_score desc;

-- cek view
select * from view_dashboard_kepuasan;

-- ============================================
-- view 3: dashboard tren & ranking bulanan
-- ============================================

create or replace view view_dashboard_tren as
select
    date_trunc('month', o.order_purchase_timestamp) as bulan,
    count(distinct o.order_id) as total_order,
    round(sum(oi.price + oi.freight_value)
          ::numeric, 2) as total_revenue,
    round(avg(r.review_score)::numeric, 2) as avg_review_score,
    lag(count(distinct o.order_id)) over(
        order by date_trunc('month', o.order_purchase_timestamp)
    ) as order_bulan_lalu,
    count(distinct o.order_id)
    - lag(count(distinct o.order_id)) over(
        order by date_trunc('month', o.order_purchase_timestamp)
    ) as pertumbuhan_order
from orders o
inner join order_items oi on o.order_id = oi.order_id
inner join order_reviews r on o.order_id = r.order_id
group by date_trunc('month', o.order_purchase_timestamp)
order by bulan;

-- cek view
select * from view_dashboard_tren;