CREATE DATABASE customer_analysis;

USE customer_analysis;

CREATE TABLE customer_info (
    Id_client INT PRIMARY KEY,
    Total_amount DECIMAL(10,2),
    Gender VARCHAR(1),
    Age INT,
    Count_city INT,
    Response_communcation INT,
    Communication_3month INT,
    Tenure INT
);

CREATE TABLE transactions_info (
    date_new VARCHAR(10),
    Id_check INT,
    ID_client INT,
    Count_products DECIMAL(10,3),
    Sum_payment DECIMAL(10,2),
    FOREIGN KEY (ID_client) REFERENCES customer_info(Id_client)
);

############################################################################################################################################################################################

LOAD DATA LOCAL INFILE 'C:/Users/ASUS/Downloads/customer_info.csv'
INTO TABLE customer_info
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'C:/Users/ASUS/Downloads/transactions_info.csv'
INTO TABLE transactions_info
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

############################################################################################################################################################################################

USE customer_analysis;

###########################################  1 проверка данных! ##################################################################################
SELECT 
    MIN(STR_TO_DATE(date_new, '%d/%m/%Y')) as min_date,
    MAX(STR_TO_DATE(date_new, '%d/%m/%Y')) as max_date,
    COUNT(*) as total_transactions
FROM transactions_info;

########################################### 2 инфо в разрезе месяцев ##################################################################################
SELECT 
    DATE_FORMAT(STR_TO_DATE(date_new, '%d/%m/%Y'), '%Y-%m') AS month_year,
    ROUND(AVG(Sum_payment), 2) AS avg_check_per_month,
    COUNT(Id_check) AS total_operations_per_month,
    COUNT(DISTINCT ID_client) AS unique_clients_per_month,
    ROUND(SUM(Sum_payment), 2) AS total_spent_per_month
FROM transactions_info
WHERE STR_TO_DATE(date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY DATE_FORMAT(STR_TO_DATE(date_new, '%d/%m/%Y'), '%Y-%m')
ORDER BY month_year;

########################################### 3 версия с долями ##################################################################################
SELECT 
    monthly.month_year,
    monthly.avg_check_per_month,
    monthly.total_operations_per_month,
    monthly.unique_clients_per_month,
    monthly.total_spent_per_month,
    ROUND((monthly.total_operations_per_month * 100.0 / yearly.total_operations), 2) AS operations_share_percent,
    ROUND((monthly.total_spent_per_month * 100.0 / yearly.total_spent), 2) AS spent_share_percent
FROM (
    SELECT 
        DATE_FORMAT(STR_TO_DATE(date_new, '%d/%m/%Y'), '%Y-%m') AS month_year,
        ROUND(AVG(Sum_payment), 2) AS avg_check_per_month,
        COUNT(Id_check) AS total_operations_per_month,
        COUNT(DISTINCT ID_client) AS unique_clients_per_month,
        SUM(Sum_payment) AS total_spent_per_month
    FROM transactions_info
    WHERE STR_TO_DATE(date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY DATE_FORMAT(STR_TO_DATE(date_new, '%d/%m/%Y'), '%Y-%m')
) AS monthly
CROSS JOIN (
    SELECT 
        SUM(Sum_payment) as total_spent,
        COUNT(Id_check) as total_operations
    FROM transactions_info
    WHERE STR_TO_DATE(date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01'
) AS yearly
ORDER BY monthly.month_year;

########################################### 4 % соотношение M/F/NA по month ##################################################################################
SELECT 
    gender_stats.month_year,
    gender_stats.gender,
    gender_stats.operations_count,
    ROUND(gender_stats.total_spent, 2) AS total_spent,
    ROUND((gender_stats.operations_count * 100.0 / month_totals.total_operations), 2) AS operations_share_percent,
    ROUND((gender_stats.total_spent * 100.0 / month_totals.total_spent), 2) AS spent_share_percent
FROM (
    SELECT 
        DATE_FORMAT(STR_TO_DATE(t.date_new, '%d/%m/%Y'), '%Y-%m') AS month_year,
        COALESCE(c.Gender, 'NA') AS gender,
        COUNT(t.Id_check) AS operations_count,
        SUM(t.Sum_payment) AS total_spent
    FROM transactions_info t
    LEFT JOIN customer_info c ON t.ID_client = c.Id_client
    WHERE STR_TO_DATE(t.date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY DATE_FORMAT(STR_TO_DATE(t.date_new, '%d/%m/%Y'), '%Y-%m'), COALESCE(c.Gender, 'NA')
) AS gender_stats
JOIN (
    SELECT 
        DATE_FORMAT(STR_TO_DATE(date_new, '%d/%m/%Y'), '%Y-%m') AS month_year,
        COUNT(Id_check) AS total_operations,
        SUM(Sum_payment) AS total_spent
    FROM transactions_info
    WHERE STR_TO_DATE(date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY DATE_FORMAT(STR_TO_DATE(date_new, '%d/%m/%Y'), '%Y-%m')
) AS month_totals ON gender_stats.month_year = month_totals.month_year
ORDER BY gender_stats.month_year, gender_stats.gender;

########################################### 5 возрастные группы клиентов ##################################################################################
SELECT 
    ag.age_group,
    COUNT(DISTINCT t.ID_client) AS unique_clients,
    ROUND(AVG(t.Sum_payment), 2) AS avg_transaction_value,
    COUNT(t.Id_check) AS total_operations,
    ROUND(SUM(t.Sum_payment), 2) AS total_spent,
    ROUND((COUNT(t.Id_check) * 100.0 / (SELECT COUNT(*) FROM transactions_info WHERE STR_TO_DATE(date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01')), 2) AS operations_share_percent,
    ROUND((SUM(t.Sum_payment) * 100.0 / (SELECT SUM(Sum_payment) FROM transactions_info WHERE STR_TO_DATE(date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01')), 2) AS spent_share_percent
FROM transactions_info t
JOIN (
    SELECT 
        Id_client,
        CASE 
            WHEN Age IS NULL THEN 'Unknown'
            WHEN Age < 20 THEN '0-19'
            WHEN Age < 30 THEN '20-29'
            WHEN Age < 40 THEN '30-39'
            WHEN Age < 50 THEN '40-49'
            WHEN Age < 60 THEN '50-59'
            WHEN Age < 70 THEN '60-69'
            ELSE '70+'
        END AS age_group
    FROM customer_info
) AS ag ON t.ID_client = ag.Id_client
WHERE STR_TO_DATE(t.date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY ag.age_group
ORDER BY ag.age_group;

######################################### 6 клиенты с непрерывной историей ##################################################################################
SELECT 
    c.Id_client,
    c.Gender,
    c.Age,
    COUNT(DISTINCT DATE_FORMAT(STR_TO_DATE(t.date_new, '%d/%m/%Y'), '%Y-%m-01')) AS distinct_months,
    ROUND(AVG(t.Sum_payment), 2) AS avg_check,
    ROUND(SUM(t.Sum_payment), 2) AS total_spent,
    COUNT(t.Id_check) AS total_operations
FROM customer_info c
JOIN transactions_info t ON c.Id_client = t.ID_client
WHERE STR_TO_DATE(t.date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY c.Id_client, c.Gender, c.Age
HAVING COUNT(DISTINCT DATE_FORMAT(STR_TO_DATE(t.date_new, '%d/%m/%Y'), '%Y-%m-01')) = 12
ORDER BY total_spent DESC;

####################################### 7 поквартальная статистика по возрастным группам #################################################################################
SELECT 
    ag.age_group,
    CONCAT(YEAR(STR_TO_DATE(t.date_new, '%d/%m/%Y')), '-Q', QUARTER(STR_TO_DATE(t.date_new, '%d/%m/%Y'))) AS quarter,
    COUNT(DISTINCT t.ID_client) AS unique_clients,
    ROUND(AVG(t.Sum_payment), 2) AS avg_transaction_value,
    COUNT(t.Id_check) AS total_operations,
    ROUND(SUM(t.Sum_payment), 2) AS total_spent
FROM transactions_info t
JOIN (
    SELECT 
        Id_client,
        CASE 
            WHEN Age IS NULL THEN 'Unknown'
            WHEN Age < 20 THEN '0-19'
            WHEN Age < 30 THEN '20-29'
            WHEN Age < 40 THEN '30-39'
            WHEN Age < 50 THEN '40-49'
            WHEN Age < 60 THEN '50-59'
            WHEN Age < 70 THEN '60-69'
            ELSE '70+'
        END AS age_group
    FROM customer_info
) AS ag ON t.ID_client = ag.Id_client
WHERE STR_TO_DATE(t.date_new, '%d/%m/%Y') BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY ag.age_group, CONCAT(YEAR(STR_TO_DATE(t.date_new, '%d/%m/%Y')), '-Q', QUARTER(STR_TO_DATE(t.date_new, '%d/%m/%Y')))
ORDER BY ag.age_group, quarter;