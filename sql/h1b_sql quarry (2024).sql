-- Create a new database for your project
CREATE DATABASE h1b_analysis;

-- Select it to use
USE h1b_analysis;


-- Step 3: Create Table (column order matches CSV exactly)
CREATE TABLE h1b_data (
    CASE_NUMBER             VARCHAR(30),
    CASE_STATUS             VARCHAR(30),
    RECEIVED_DATE           DATE,
    DECISION_DATE           DATE,
    VISA_CLASS              VARCHAR(20),
    JOB_TITLE               VARCHAR(255),
    SOC_CODE                VARCHAR(15),
    SOC_TITLE               VARCHAR(255),
    FULL_TIME_POSITION      VARCHAR(5),
    EMPLOYER_NAME           VARCHAR(255),
    EMPLOYER_STATE          VARCHAR(50),
    EMPLOYER_CITY           VARCHAR(100),
    NAICS_CODE              VARCHAR(10),
    WORKSITE_CITY           VARCHAR(100),
    WORKSITE_STATE          VARCHAR(50),
    WAGE_RATE_OF_PAY_FROM   DECIMAL(15,2),
    WAGE_RATE_OF_PAY_TO     DECIMAL(15,2),
    WAGE_UNIT_OF_PAY        VARCHAR(20),
    PW_WAGE_LEVEL           VARCHAR(20),
    BEGIN_DATE              DATE,
    QUARTER                 VARCHAR(5),
    ANNUAL_SALARY           DECIMAL(15,2)
);

-- Step 4: Load Data
LOAD DATA INFILE 'C:/mysqldata/h1b_pipe.csv'
INTO TABLE h1b_data
FIELDS TERMINATED BY '|'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

-- Step 5: Verify row count (Expected: 558,618)
SELECT COUNT(*) AS total_rows FROM h1b_data;

-- Step 6: Verify data loaded correctly
SELECT * FROM h1b_data LIMIT 5;

-- Step 7: Quick sanity checks
SELECT CASE_STATUS, COUNT(*) AS count
FROM h1b_data
GROUP BY CASE_STATUS;

SELECT VISA_CLASS, COUNT(*) AS count
FROM h1b_data
GROUP BY VISA_CLASS;

SELECT 
    MIN(ANNUAL_SALARY) AS min_salary,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    MAX(ANNUAL_SALARY) AS max_salary
FROM h1b_data;


-- QUERY 1: Top Sponsoring Employers
-- Shows: Top 20 companies that file the most H-1B applications
-- Dashboard: Page 2 (Employer Analysis) — Top 20 employers bar chart

SELECT 
    EMPLOYER_NAME,
    EMPLOYER_STATE,
    COUNT(*) AS total_applications,
    SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) AS certified,
    SUM(CASE WHEN CASE_STATUS = 'Denied' THEN 1 ELSE 0 END) AS denied,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY EMPLOYER_NAME, EMPLOYER_STATE
ORDER BY total_applications DESC
LIMIT 20;


-- QUERY 2: Industry Demand
-- Shows: Which industries (by NAICS code) hire the most H-1B workers
-- Dashboard: Page 2 (Employer Analysis) — Sponsorship by industry chart
-- Note: NAICS first 2 digits = industry sector

SELECT 
    NAICS_CODE,
    CASE 
        WHEN LEFT(NAICS_CODE, 2) = '54' THEN 'Professional & Technical Services'
        WHEN LEFT(NAICS_CODE, 2) = '51' THEN 'Information Technology'
        WHEN LEFT(NAICS_CODE, 2) = '52' THEN 'Finance & Insurance'
        WHEN LEFT(NAICS_CODE, 2) = '61' THEN 'Education'
        WHEN LEFT(NAICS_CODE, 2) = '62' THEN 'Healthcare'
        WHEN LEFT(NAICS_CODE, 2) = '33' THEN 'Manufacturing'
        WHEN LEFT(NAICS_CODE, 2) = '72' THEN 'Hospitality'
        WHEN LEFT(NAICS_CODE, 2) = '44' THEN 'Retail Trade'
        WHEN LEFT(NAICS_CODE, 2) = '48' THEN 'Transportation'
        WHEN LEFT(NAICS_CODE, 2) = '23' THEN 'Construction'
        ELSE 'Other'
    END AS industry_name,
    COUNT(*) AS total_applications,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS market_share_pct,
    SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) AS certified,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY industry_name, NAICS_CODE
ORDER BY total_applications DESC
LIMIT 15;


-- QUERY 3: Salary Insights — Top paying job roles
-- Shows: Highest paying job roles with application count and approval rate
-- Dashboard: Page 3 (Salary Analysis) — Salary by job role chart

SELECT 
    SOC_TITLE AS job_role,
    COUNT(*) AS total_applications,
    ROUND(MIN(ANNUAL_SALARY), 0) AS min_salary,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(MAX(ANNUAL_SALARY), 0) AS max_salary,
    ROUND(STDDEV(ANNUAL_SALARY), 0) AS salary_std_dev,
    ROUND(AVG(ANNUAL_SALARY), 0) - ROUND(MIN(ANNUAL_SALARY), 0) AS salary_spread,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
    AND ANNUAL_SALARY BETWEEN 30000 AND 500000
GROUP BY SOC_TITLE
HAVING total_applications >= 100
ORDER BY avg_salary DESC
LIMIT 20;


-- QUERY 4: Geographic Concentration
-- Shows: Top states and cities for H-1B jobs
-- Dashboard: Page 4 (Geographic Insights) — Map + bar charts

-- Part A: By State
SELECT 
    WORKSITE_STATE,
    COUNT(*) AS total_applications,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_total,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    COUNT(DISTINCT EMPLOYER_NAME) AS unique_employers
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY WORKSITE_STATE
ORDER BY total_applications DESC
LIMIT 15;

-- Part B: Top Cities
SELECT 
    WORKSITE_CITY,
    WORKSITE_STATE,
    COUNT(*) AS total_applications,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    COUNT(DISTINCT EMPLOYER_NAME) AS unique_employers
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY WORKSITE_CITY, WORKSITE_STATE
ORDER BY total_applications DESC
LIMIT 15;



-- QUERY 5: Job Role Distribution
-- Shows: Most frequently applied job roles and their salary + approval stats
-- Dashboard: Page 2 (Employer Analysis) + Page 5 (Strategy for Students)

SELECT 
    SOC_TITLE AS job_role,
    COUNT(*) AS total_applications,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_total,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    ROUND(AVG(CASE WHEN FULL_TIME_POSITION = 'Y' THEN 1 ELSE 0 END) * 100, 1) AS full_time_pct
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY SOC_TITLE
ORDER BY total_applications DESC
LIMIT 20;


-- QUERY 6: Approval vs Denial Patterns
-- Shows: How salary level, wage level, full time status affect approval
-- Dashboard: Page 1 (Overview) — Approval rate KPI cards

-- Part A: Approval rate by Wage Level (Entry/Qualified/Experienced/Senior)
SELECT 
    PW_WAGE_LEVEL,
    COUNT(*) AS total_applications,
    SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) AS certified,
    SUM(CASE WHEN CASE_STATUS = 'Denied' THEN 1 ELSE 0 END) AS denied,
    SUM(CASE WHEN CASE_STATUS = 'Withdrawn' THEN 1 ELSE 0 END) AS withdrawn,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY PW_WAGE_LEVEL
ORDER BY approval_rate_pct DESC;

-- Part B: Approval rate by salary band
SELECT 
    CASE 
        WHEN ANNUAL_SALARY < 60000  THEN '1. Below $60K'
        WHEN ANNUAL_SALARY < 80000  THEN '2. $60K - $80K'
        WHEN ANNUAL_SALARY < 100000 THEN '3. $80K - $100K'
        WHEN ANNUAL_SALARY < 120000 THEN '4. $100K - $120K'
        WHEN ANNUAL_SALARY < 150000 THEN '5. $120K - $150K'
        WHEN ANNUAL_SALARY < 200000 THEN '6. $150K - $200K'
        ELSE                             '7. Above $200K'
    END AS salary_band,
    COUNT(*) AS total_applications,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY salary_band
ORDER BY salary_band;

-- Part C: Full time vs Part time approval difference
SELECT 
    FULL_TIME_POSITION,
    COUNT(*) AS total_applications,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY FULL_TIME_POSITION;


-- QUERY 7: Strategic Insights for Students
-- Shows: Best combination of employer + state + role for H-1B success
-- Dashboard: Page 5 (Strategy for Students) ⭐ — most important page

-- Part A: Best industries by approval rate AND salary combined
SELECT
    CASE
        WHEN LEFT(NAICS_CODE, 2) = '54' THEN 'Professional & Technical Services'
        WHEN LEFT(NAICS_CODE, 2) = '51' THEN 'Information Technology'
        WHEN LEFT(NAICS_CODE, 2) = '52' THEN 'Finance & Insurance'
        WHEN LEFT(NAICS_CODE, 2) = '61' THEN 'Education'
        WHEN LEFT(NAICS_CODE, 2) = '62' THEN 'Healthcare'
        WHEN LEFT(NAICS_CODE, 2) = '33' THEN 'Manufacturing'
        ELSE 'Other'
    END AS industry_name,
    COUNT(*) AS total_applications,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    -- Strategy Score = approval rate weight 60% + salary weight 40% (normalized to 100)
    ROUND(
        (SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*)) * 0.6
        + (AVG(ANNUAL_SALARY) / 2000)* 0.4
    , 1) AS strategy_score
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY industry_name
HAVING total_applications > 1000
ORDER BY strategy_score DESC;


-- Part B: Best states for students — volume + salary + approval combined
SELECT
    WORKSITE_STATE,
    COUNT(*) AS total_applications,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    COUNT(DISTINCT EMPLOYER_NAME) AS unique_employers
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY WORKSITE_STATE
HAVING total_applications > 5000
ORDER BY approval_rate_pct DESC, avg_salary DESC
LIMIT 10;


-- Part C: Sweet spot roles — high volume + high salary + high approval rate
SELECT
    SOC_TITLE AS job_role,
    COUNT(*) AS total_applications,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    -- Opportunity Score = volume score + salary score + approval score
    ROUND(
        (COUNT(*) / 1000) * 0.3
        + (AVG(ANNUAL_SALARY) / 1000) * 0.4
        + (SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*)) * 0.3
    , 1) AS opportunity_score
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY SOC_TITLE
HAVING total_applications >= 1000
ORDER BY opportunity_score DESC
LIMIT 15;


-- QUERY 8: Employer Visa Approval Rate
-- Shows: Employers with best approval rate (minimum 50 applications for reliability)
-- Dashboard: Page 2 (Employer Analysis) — Quality employers table
-- This is the ADVANCED query that separates your project from others

-- Part A: Highest approval rate employers (min 200 applications)
SELECT
    EMPLOYER_NAME,
    EMPLOYER_STATE,
    COUNT(*) AS total_applications,
    SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) AS certified,
    SUM(CASE WHEN CASE_STATUS = 'Denied' THEN 1 ELSE 0 END) AS denied,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS approval_rate_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY EMPLOYER_NAME, EMPLOYER_STATE
HAVING total_applications >= 200
ORDER BY approval_rate_pct DESC, total_applications DESC
LIMIT 20;


-- Part B: Employers with most DENIALS (warning list for students)
SELECT
    EMPLOYER_NAME,
    EMPLOYER_STATE,
    COUNT(*) AS total_applications,
    SUM(CASE WHEN CASE_STATUS = 'Denied' THEN 1 ELSE 0 END) AS denied,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Denied' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS denial_rate_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY EMPLOYER_NAME, EMPLOYER_STATE
HAVING total_applications >= 200
ORDER BY denial_rate_pct DESC
LIMIT 15;


-- QUERY 9: Salary Anomaly Detection
-- Shows: Industries and roles where salaries are suspiciously low or high
-- Dashboard: Page 3 (Salary Analysis) — Outlier callout cards
-- This shows statistical thinking — impressive for a data analyst portfolio

-- Part A: Salary outliers by industry using standard deviation
SELECT
    CASE
        WHEN LEFT(NAICS_CODE, 2) = '54' THEN 'Professional & Technical Services'
        WHEN LEFT(NAICS_CODE, 2) = '51' THEN 'Information Technology'
        WHEN LEFT(NAICS_CODE, 2) = '52' THEN 'Finance & Insurance'
        WHEN LEFT(NAICS_CODE, 2) = '61' THEN 'Education'
        WHEN LEFT(NAICS_CODE, 2) = '62' THEN 'Healthcare'
        WHEN LEFT(NAICS_CODE, 2) = '33' THEN 'Manufacturing'
        ELSE 'Other'
    END AS industry_name,
    COUNT(*) AS total_applications,
    ROUND(MIN(ANNUAL_SALARY), 0) AS min_salary,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(MAX(ANNUAL_SALARY), 0) AS max_salary,
    ROUND(STDDEV(ANNUAL_SALARY), 0) AS std_deviation,
    -- Coefficient of variation = how spread out salaries are (higher = more inconsistent)
    ROUND(STDDEV(ANNUAL_SALARY) / AVG(ANNUAL_SALARY) * 100, 1) AS variation_pct,
    -- Upper outlier threshold = avg + 2 standard deviations
    ROUND(AVG(ANNUAL_SALARY) + 2 * STDDEV(ANNUAL_SALARY), 0) AS outlier_threshold
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY industry_name
ORDER BY variation_pct DESC;

-- Part B: Employers paying suspiciously below market rate
-- These are potential wage violation red flags
'''
SELECT
    EMPLOYER_NAME,
    EMPLOYER_STATE,
    SOC_TITLE AS job_role,
    COUNT(*) AS applications,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(MIN(ANNUAL_SALARY), 0) AS min_salary,
    -- Compare to overall avg for that role
    ROUND(AVG(ANNUAL_SALARY) - 
        (SELECT AVG(ANNUAL_SALARY) 
         FROM h1b_data h2 
         WHERE h2.SOC_TITLE = h1b_data.SOC_TITLE 
         AND h2.VISA_CLASS = 'H-1B'), 0) AS diff_from_role_avg
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY EMPLOYER_NAME, EMPLOYER_STATE, SOC_TITLE
HAVING applications >= 50
    AND avg_salary < 75000
ORDER BY avg_salary ASC
LIMIT 15;
'''
-- Run this first to prevent timeout
SET SESSION wait_timeout = 300;
SET SESSION interactive_timeout = 300;
SET SESSION net_read_timeout = 300;

-- QUERY 9 Part B (FIXED) — Employers paying below market rate
-- Using JOIN instead of correlated subquery — much faster

SELECT
    h.EMPLOYER_NAME,
    h.EMPLOYER_STATE,
    h.SOC_TITLE AS job_role,
    COUNT(*) AS applications,
    ROUND(AVG(h.ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(MIN(h.ANNUAL_SALARY), 0) AS min_salary,
    ROUND(AVG(h.ANNUAL_SALARY) - role_avg.role_average, 0) AS diff_from_role_avg
FROM h1b_data h
JOIN (
    -- Calculate average salary per role once — not 558,618 times
    SELECT 
        SOC_TITLE,
        ROUND(AVG(ANNUAL_SALARY), 0) AS role_average
    FROM h1b_data
    WHERE VISA_CLASS = 'H-1B'
    GROUP BY SOC_TITLE
) AS role_avg ON h.SOC_TITLE = role_avg.SOC_TITLE
WHERE h.VISA_CLASS = 'H-1B'
GROUP BY h.EMPLOYER_NAME, h.EMPLOYER_STATE, h.SOC_TITLE, role_avg.role_average
HAVING applications >= 50
    AND avg_salary < 75000
ORDER BY avg_salary ASC
LIMIT 15;



-- QUERY 10: Industry Hiring Dominance
-- Shows: Complete market share picture of H-1B by industry
-- Dashboard: Page 2 (Employer Analysis) — Pie/donut chart
-- Uses window functions — shows SQL skill to recruiters

SELECT
    CASE
        WHEN LEFT(NAICS_CODE, 2) = '54' THEN 'Professional & Technical Services'
        WHEN LEFT(NAICS_CODE, 2) = '51' THEN 'Information Technology'
        WHEN LEFT(NAICS_CODE, 2) = '52' THEN 'Finance & Insurance'
        WHEN LEFT(NAICS_CODE, 2) = '61' THEN 'Education'
        WHEN LEFT(NAICS_CODE, 2) = '62' THEN 'Healthcare'
        WHEN LEFT(NAICS_CODE, 2) = '33' THEN 'Manufacturing'
        WHEN LEFT(NAICS_CODE, 2) = '44' THEN 'Retail Trade'
        WHEN LEFT(NAICS_CODE, 2) = '52' THEN 'Finance & Insurance'
        WHEN LEFT(NAICS_CODE, 2) = '72' THEN 'Hospitality'
        WHEN LEFT(NAICS_CODE, 2) = '23' THEN 'Construction'
        ELSE 'Other'
    END AS industry_name,
    COUNT(*) AS total_applications,
    -- Market share of total
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS market_share_pct,
    -- Cumulative market share using window function
    ROUND(SUM(COUNT(*)) OVER(ORDER BY COUNT(*) DESC) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS cumulative_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    COUNT(DISTINCT EMPLOYER_NAME) AS unique_employers,
    -- Average applications per employer in this industry
    ROUND(COUNT(*) / COUNT(DISTINCT EMPLOYER_NAME), 0) AS avg_apps_per_employer
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY industry_name
ORDER BY total_applications DESC;



-- QUERY 11: State Competition Index
-- Shows: Which states are hardest to get H-1B jobs in (most competitive)
-- Dashboard: Page 4 (Geographic Insights) — Competition heatmap
-- Competition = high applications vs fewer unique employers = harder to get in

SELECT
    WORKSITE_STATE,
    COUNT(*) AS total_applications,
    COUNT(DISTINCT EMPLOYER_NAME) AS unique_employers,
    COUNT(DISTINCT SOC_TITLE) AS unique_roles,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    -- Competition index = applications per employer (higher = more competitive)
    ROUND(COUNT(*) / COUNT(DISTINCT EMPLOYER_NAME), 1) AS applications_per_employer,
    -- Salary premium vs national average ($123,655)
    ROUND(AVG(ANNUAL_SALARY) - 123655, 0) AS salary_vs_national_avg,
    -- Opportunity index = approval rate + salary premium normalized
    ROUND(
        (SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*)) * 0.5
        + (AVG(ANNUAL_SALARY) / 2000) * 0.5
    , 1) AS opportunity_index
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY WORKSITE_STATE
HAVING total_applications >= 1000
ORDER BY total_applications DESC
LIMIT 20;



-- QUERY 12: H-1B Opportunity Score (Final Advanced Query)
-- Shows: Employers ranked by combined score of salary + approval + volume
-- Dashboard: Page 5 (Strategy for Students) — Top opportunity employers
-- This is the most impressive query — combines everything into one business metric

SELECT
    EMPLOYER_NAME,
    EMPLOYER_STATE,
    COUNT(*) AS total_applications,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    COUNT(DISTINCT SOC_TITLE) AS roles_offered,
    COUNT(DISTINCT WORKSITE_STATE) AS states_hiring,
    -- H1B Opportunity Score formula:
    -- 40% weight = salary (normalized against $200K ceiling)
    -- 40% weight = approval rate
    -- 20% weight = volume (normalized against 5000 applications ceiling)
    ROUND(
        (AVG(ANNUAL_SALARY) / 200000 * 100) * 0.40
        + (SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*)) * 0.40
        + (LEAST(COUNT(*), 5000) / 5000 * 100) * 0.20
    , 1) AS h1b_opportunity_score
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY EMPLOYER_NAME, EMPLOYER_STATE
HAVING total_applications >= 200
ORDER BY h1b_opportunity_score DESC
LIMIT 20;



-- QUERY 13: Did H-1B applications increase from Q1 to Q4?
-- Shows: Application volume trend across all 4 quarters
-- Dashboard: Page 1 (Overview) — Quarterly trend line chart

SELECT
    QUARTER,
    COUNT(*) AS total_applications,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 1) AS pct_of_annual_total,
    SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) AS certified,
    SUM(CASE WHEN CASE_STATUS = 'Denied' THEN 1 ELSE 0 END) AS denied,
    SUM(CASE WHEN CASE_STATUS = 'Withdrawn' THEN 1 ELSE 0 END) AS withdrawn,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    COUNT(DISTINCT EMPLOYER_NAME) AS unique_employers
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY QUARTER
ORDER BY QUARTER;



-- QUERY 14: Which quarter had highest approval rate by industry?
-- Shows: Quarterly approval patterns broken down by industry
-- Dashboard: Page 1 (Overview) — Quarterly approval trend

SELECT
    QUARTER,
    CASE
        WHEN LEFT(NAICS_CODE, 2) = '54' THEN 'Prof & Technical Services'
        WHEN LEFT(NAICS_CODE, 2) = '51' THEN 'Information Technology'
        WHEN LEFT(NAICS_CODE, 2) = '52' THEN 'Finance & Insurance'
        WHEN LEFT(NAICS_CODE, 2) = '61' THEN 'Education'
        WHEN LEFT(NAICS_CODE, 2) = '62' THEN 'Healthcare'
        WHEN LEFT(NAICS_CODE, 2) = '33' THEN 'Manufacturing'
        ELSE 'Other'
    END AS industry_name,
    COUNT(*) AS applications,
    ROUND(SUM(CASE WHEN CASE_STATUS = 'Certified' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS approval_rate_pct,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY QUARTER, industry_name
ORDER BY QUARTER, approval_rate_pct DESC;


-- QUERY 15: Did salaries change over the quarters?
-- Shows: Salary trend and distribution shift across Q1-Q4
-- Dashboard: Page 3 (Salary Analysis) — Quarterly salary trend line

SELECT
    QUARTER,
    COUNT(*) AS total_applications,
    ROUND(MIN(ANNUAL_SALARY), 0) AS min_salary,
    ROUND(AVG(ANNUAL_SALARY), 0) AS avg_salary,
    ROUND(MAX(ANNUAL_SALARY), 0) AS max_salary,
    ROUND(STDDEV(ANNUAL_SALARY), 0) AS std_deviation,
    -- Count of high paying jobs (above $150K) per quarter
    SUM(CASE WHEN ANNUAL_SALARY >= 150000 THEN 1 ELSE 0 END) AS jobs_above_150k,
    ROUND(SUM(CASE WHEN ANNUAL_SALARY >= 150000 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS pct_above_150k,
    -- Count of low paying jobs (below $70K) per quarter
    SUM(CASE WHEN ANNUAL_SALARY < 70000 THEN 1 ELSE 0 END) AS jobs_below_70k,
    ROUND(SUM(CASE WHEN ANNUAL_SALARY < 70000 THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 1) AS pct_below_70k
FROM h1b_data
WHERE VISA_CLASS = 'H-1B'
GROUP BY QUARTER
ORDER BY QUARTER;




