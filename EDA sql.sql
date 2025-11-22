create database eda_questions ;
use eda_questions;
-- Q1- 
-- What is the average number of orders per customer? 
-- Are there high-value repeat customers?

with cte as (
select distinct(customerid) , count(OrderID) as order_count
from orders
group by CustomerID )
select avg(order_count) as avg_per
from cte ; 

select customerid , count(*) as order_count ,
 sum(unitprice * quantity)
as revenue
from orders o 
join order_details od 
on o.OrderID = od.OrderID
group by CustomerID 
order by order_count desc , revenue desc ;


-- Q2 
-- How do customer order patterns vary by city or country?						

WITH cte AS (
    SELECT 
        shipcountry,
        shipcity,
        COUNT(orderID) AS total_orders,
        RANK() OVER(
            PARTITION BY shipcountry 
            ORDER BY COUNT(orderID) DESC
        ) AS country_rank
    FROM orders
    GROUP BY shipcountry, shipcity
)
SELECT shipcountry , shipcity ,  total_orders
FROM cte
WHERE country_rank = 1;


-- Q3 
-- Can we cluster customers based on total spend, order count, and preferred categories?

WITH customer_sales AS (
    SELECT 
        o.CustomerID,
        SUM(od.Quantity * od.UnitPrice) AS total_spend,
        COUNT(DISTINCT o.OrderID) AS order_count
    FROM Orders o
    JOIN Order_Details od ON o.OrderID = od.OrderID
    GROUP BY o.CustomerID
),
customer_category AS (
    SELECT 
        o.CustomerID,
        c.CategoryName,
        COUNT(*) AS category_count,
        ROW_NUMBER() OVER (
            PARTITION BY o.CustomerID 
            ORDER BY COUNT(*) DESC
        ) AS rn
    FROM Orders o
    JOIN Order_Details od ON o.OrderID = od.OrderID
    JOIN Products p ON od.ProductID = p.ProductID
    JOIN Categories c ON p.CategoryID = c.CategoryID
    GROUP BY o.CustomerID, c.CategoryName
)
SELECT 
    cs.CustomerID,
    cs.total_spend,
    cs.order_count,
    cc.CategoryName AS preferred_category
FROM customer_sales cs
JOIN customer_category cc
    ON cs.CustomerID = cc.CustomerID
WHERE cc.rn = 1
ORDER BY cs.total_spend DESC;


-- Q4
-- Which product categories or products contribute most to order revenue?
-- Are there any correlations between orders and customer location or product category? 


WITH CTE AS (
    SELECT 
        o.CustomerID,
        o.OrderID,
        (od.UnitPrice * od.Quantity * (1 - od.Discount)) AS total_amount,
        c.CategoryName
    FROM orders o 
    JOIN order_details od ON o.OrderID = od.OrderID
    JOIN products p ON od.ProductID = p.ProductID
    JOIN categories c ON p.CategoryID = c.CategoryID
)
SELECT 
    CategoryName, 
    ROUND(SUM(total_amount), 2) AS revenue
FROM CTE
GROUP BY CategoryName
ORDER BY revenue DESC
LIMIT 3;

select ShipCountry , ShipCity , 
sum(Quantity) as total_quantity
from 
orders o 
join order_details od 
on o.OrderID = od.OrderID
group by ShipCountry , ShipCity ;

-- Q5 
-- How frequently do different customer segments place orders?

WITH cte AS (
    SELECT 
        CustomerID,
        OrderDate,
        LEAD(OrderDate) OVER (
            PARTITION BY CustomerID
            ORDER BY OrderDate
        ) AS next_order_date
    FROM Orders
),
diffs AS (
    SELECT 
        CustomerID,
        DATEDIFF(next_order_date, OrderDate) AS days_between_orders
    FROM cte
    WHERE next_order_date IS NOT NULL
),
avg_freq AS (
    SELECT 
        CustomerID,
        AVG(days_between_orders) AS avg_order_gap
    FROM diffs
    GROUP BY CustomerID
)
SELECT
    CustomerID,
    avg_order_gap,
    CASE
        WHEN avg_order_gap < 15 THEN 'Frequent Buyers'
        WHEN avg_order_gap BETWEEN 15 AND 30 THEN 'Moderate Buyers'
        ELSE 'Rare Buyers'
    END AS customer_segment
FROM avg_freq
ORDER BY avg_order_gap;


-- Q6
-- What is the geographic and title-wise distribution of employees?


SELECT Country,Title, COUNT(*) AS title_count
FROM employess
GROUP BY Country, Title;


-- Q7
-- What trends can we observe in hire dates across employee titles?

select year(HireDate) as hired_year , title, count(title)
 from employess
 group by hired_year , Title ;
 
 -- Q8 
-- What patterns exist in employee title and courtesy title distributions?
SELECT 
    Title,
    TitleOfCourtesy,
    COUNT(*) AS employee_count
FROM employess
GROUP BY 
    Title,
    TitleOfCourtesy
ORDER BY 
    Title,
    TitleOfCourtesy;


-- Q9 Are there correlations between product pricing, stock levels, and sales performance?
SELECT
    p.ProductID,
    c.CategoryName ,
    p.UnitPrice,
    p.UnitsInStock,
    SUM(od.Quantity) AS total_units_sold,
    round(SUM(od.Quantity * p.UnitPrice), 2)AS total_revenue
FROM products p
JOIN order_details od 
    ON p.ProductID = od.ProductID
Join categories c
 on c.CategoryID = p.CategoryID
GROUP BY 
    p.ProductID,
    p.UnitPrice,
    p.UnitsInStock,
    c.CategoryName
Order BY total_units_sold desc , total_revenue desc ;


-- Q10
-- How does product demand change over months or seasons?

SELECT
    DATE_FORMAT(o.OrderDate, '%Y-%m') AS YearMonth,
    MONTH(o.OrderDate) AS MonthNumber,
    MONTHNAME(o.OrderDate) AS MonthName, 
    c.CategoryName ,
    SUM(od.Quantity) AS TotalUnitsSold
FROM orders o
JOIN order_details od
    ON o.OrderID = od.OrderID
    join products p 
on od.ProductID = p.ProductID
JOIN categories c 
ON p.CategoryID = c.CategoryID
GROUP BY 
    DATE_FORMAT(o.OrderDate, '%Y-%m'),
    MONTH(o.OrderDate),
    MONTHNAME(o.OrderDate) , 
    c.CategoryName
ORDER BY YearMonth;


-- Q11 
-- Can we identify anomalies in product sales or revenue performance?
WITH cte AS (
    SELECT 
        DATE_FORMAT(o.OrderDate, '%Y-%m') AS month_o,
        SUM(od.Quantity * p.UnitPrice) AS revenue
    FROM orders o
    JOIN order_details od ON o.OrderID = od.OrderID
    JOIN products p ON od.ProductID = p.ProductID
    GROUP BY month_o
)
SELECT 
    month_o,
    revenue,
    LAG(revenue) OVER (ORDER BY month_o) AS prev_month_revenue,
    ROUND(
        ((revenue - LAG(revenue) OVER (ORDER BY month_o)) 
         / LAG(revenue) OVER (ORDER BY month_o)) * 100,
        2
    ) AS growth_rate
FROM cte
ORDER BY month_o;

-- Q12
-- Are there any regional trends in supplier distribution and pricing?

SELECT 
    s.Region,
    COUNT(DISTINCT s.SupplierID) AS total_suppliers,
    ROUND(AVG(p.UnitPrice), 2) AS avg_product_price,
    ROUND(MIN(p.UnitPrice), 2) AS min_price,
    ROUND(MAX(p.UnitPrice), 2) AS max_price
FROM Suppliers s
JOIN Products p 
    ON s.SupplierID = p.SupplierID
GROUP BY s.Region 
ORDER BY total_suppliers DESC;


-- Q13
-- How are suppliers distributed across different product categories?
SELECT 
    c.CategoryName,
    COUNT(DISTINCT s.SupplierID) AS total_suppliers
FROM Categories c
JOIN Products p 
    ON c.CategoryID = p.CategoryID
JOIN Suppliers s 
    ON p.SupplierID = s.SupplierID
GROUP BY c.CategoryName
ORDER BY total_suppliers DESC;

-- Q14
-- How do supplier pricing and categories relate across different regions?
SELECT 
    s.Region,
    c.CategoryName,
    COUNT(DISTINCT s.SupplierID) AS total_suppliers,
    ROUND(AVG(p.UnitPrice), 2) AS avg_price,
    ROUND(MIN(p.UnitPrice), 2) AS min_price,
    ROUND(MAX(p.UnitPrice), 2) AS max_price
FROM Suppliers s
JOIN Products p 
    ON s.SupplierID = p.SupplierID
JOIN Categories c
    ON p.CategoryID = c.CategoryID
GROUP BY 
    s.Region,
    c.CategoryName
ORDER BY 
    s.Region,
    avg_price DESC;








