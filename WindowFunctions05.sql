-- ============================================================
--   ASSIGNMENT 05 — INDEXES, VIEWS & WINDOW FUNCTIONS
--   Database  : BikeStores
-- ============================================================

-- ============================================================
--  SECTION A — INDEXES
-- ============================================================

-- Q1. Brand ID par Non-Clustered Index
CREATE NONCLUSTERED INDEX ix_products_brand_id 
ON production.products (brand_id);

SELECT product_id, product_name, list_price
FROM production.products
WHERE brand_id = 3;


-- Q2. Order Date par Range Index
CREATE NONCLUSTERED INDEX ix_orders_order_date 
ON sales.orders (order_date);


-- ============================================================
--  SECTION B — VIEWS
-- ============================================================

-- Q3. Customer Support View (Pending & Processing Orders)
GO
CREATE VIEW v_pending_processing_orders AS
SELECT 
    o.order_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_full_name,
    c.phone,
    c.email,
    o.order_date,
    CASE o.order_status
        WHEN 1 THEN 'Pending'
        WHEN 2 THEN 'Processing'
        ELSE 'Other'
    END AS order_status_label
FROM sales.orders o
JOIN sales.customers c ON o.customer_id = c.customer_id
WHERE o.order_status IN (1, 2);
GO

SELECT * FROM v_pending_processing_orders;


-- Q4. Inventory Manager View (Stock Monitor)
GO
CREATE VIEW v_store_inventory AS
SELECT 
    s.store_name,
    p.product_name,
    b.brand_name,
    c.category_name,
    st.quantity
FROM sales.stocks st
JOIN sales.stores s ON st.store_id = s.store_id
JOIN production.products p ON st.product_id = p.product_id
JOIN production.brands b ON p.brand_id = b.brand_id
JOIN production.categories c ON p.category_id = c.category_id;
GO

SELECT * 
FROM v_store_inventory
WHERE quantity < 3;


-- ============================================================
--  SECTION C — ROW_NUMBER, RANK & DENSE_RANK
-- ============================================================

-- Q5. Top 2 Best-Selling Products Per Store
WITH RankedProducts AS (
    SELECT 
        o.store_id,
        oi.product_id,
        SUM(oi.quantity) AS total_quantity,
        DENSE_RANK() OVER (PARTITION BY o.store_id ORDER BY SUM(oi.quantity) DESC) AS sales_rank
    FROM sales.order_items oi
    JOIN sales.orders o ON oi.order_id = o.order_id
    GROUP BY o.store_id, oi.product_id
)
SELECT store_id, product_id, total_quantity, sales_rank
FROM RankedProducts
WHERE sales_rank <= 2;


-- Q6. 2nd Most Expensive Product Per Category
WITH PricedProducts AS (
    SELECT 
        category_id,
        product_name,
        list_price,
        DENSE_RANK() OVER (PARTITION BY category_id ORDER BY list_price DESC) AS price_rank
    FROM production.products
)
SELECT category_id, product_name, list_price, price_rank
FROM PricedProducts
WHERE price_rank = 2;


-- Q7. Identify Duplicate Records
-- (Yahan test_customers ka setup run karne ke baad yeh chalayein)
WITH DuplicateCheck AS (
    SELECT 
        customer_id,
        first_name,
        last_name,
        phone,
        city,
        ROW_NUMBER() OVER (
            PARTITION BY first_name, last_name, phone 
            ORDER BY customer_id
        ) AS row_num
    FROM test_customers
)
SELECT customer_id, first_name, last_name, phone, city
FROM DuplicateCheck
WHERE row_num > 1;


-- ============================================================
--  SECTION D — LAG, LEAD & COALESCE
-- ============================================================

-- Q8. Month-by-Month Revenue Report (2017)
WITH MonthlySales AS (
    SELECT 
        MONTH(o.order_date) AS order_month,
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS net_sales
    FROM sales.orders o
    JOIN sales.order_items oi ON o.order_id = oi.order_id
    WHERE YEAR(o.order_date) = 2017
    GROUP BY MONTH(o.order_date)
)
SELECT 
    order_month AS [Month],
    net_sales,
    LAG(net_sales, 1, 0) OVER (ORDER BY order_month) AS previous_month_sales,
    (net_sales - LAG(net_sales, 1, 0) OVER (ORDER BY order_month)) AS difference
FROM MonthlySales;


-- Q9. Product Price vs Next Cheaper Product
SELECT 
    category_id,
    product_name,
    list_price,
    LEAD(list_price, 1) OVER (PARTITION BY category_id ORDER BY list_price DESC) AS next_lower_price
FROM production.products
ORDER BY category_id, list_price DESC;


-- Q10. CRM Contact Info Cleanup (COALESCE)
SELECT 
    CONCAT(first_name, ' ', last_name) AS customer_full_name,
    COALESCE(phone, email, 'No Contact Info') AS contact_info,
    email
FROM sales.customers
ORDER BY last_name, first_name;