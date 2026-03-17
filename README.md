# H-1B Visa Sponsorship Intelligence Platform

> **A data-driven guide for international students** — identifying the best employers, industries, states, and roles for H-1B sponsorship using 558,618 real U.S. Department of Labor records from Fiscal Year 2024.

---

## Project Overview

This end-to-end data analytics project processes and analyzes the full **DOL OFLC Labor Condition Application (LCA) dataset for FY2024**, covering all H-1B visa applications filed across the United States. The goal is to answer 15 specific analytical questions that help international students make data-driven decisions about where to apply, which industry to target, which role to pursue, and which employers offer the most reliable sponsorship.

The project spans the complete data analytics pipeline — from raw CSV ingestion and Python-based cleaning, through MySQL query development, to a 5-page interactive Power BI dashboard and a 25-page business report with 7 embedded visualizations.

---

## Key Findings at a Glance

| Metric | Finding |
|---|---|
| Total Applications Analyzed | 558,618 (FY2024 DOL OFLC LCA dataset) |
| H-1B Classified Applications | 545,128 |
| Overall H-1B Approval Rate | 92.0% |
| Average H-1B Salary | $124,730 |
| Best Industry (Approval + Salary) | Information Technology — 94.7% approval, $159,252 avg salary |
| Best State (Opportunity Index) | Washington (WA) — 95.4% approval, $151,796 avg salary |
| Top Employer by Volume | Amazon.com Services LLC — 12,182 applications, 100% approval |
| Highest Paying Role (Tech) | Computer & Information Systems Managers — $193,981, 93.6% approval |
| Biggest Denial Risk Factor | Salary below $60,000 — only 83.4% approval rate |
| Best Filing Quarter | Q3 (July–September) — 94.1% approval, 38.9% of annual volume |

---

## Tech Stack

| Layer | Tool | Purpose |
|---|---|---|
| Data Cleaning | Python 3 (pandas, numpy) — Google Colab | Raw CSV ingestion, null handling, salary normalization, column standardization |
| Database | MySQL 8 (MySQL Workbench) | Structured storage of 558,618 records; all analytical queries |
| Analysis | SQL (15 queries) | Aggregations, window functions, subqueries, composite scoring |
| Visualization | Power BI Desktop | 5-page interactive dashboard |
| Reporting | MS Word (docx) | 25-page business report with 7 embedded charts |

---

## Repository Structure

```
h1b-visa-analysis/
│
├── data/
│   └── h1b_pipe.csv                  # Cleaned dataset (pipe-delimited, 558,618 rows)
│
├── notebooks/
│   └── H1B_2024_Clean.ipynb          # Python cleaning pipeline (Google Colab)
│
├── sql/
│   ├── Q1_top_employers.sql
│   ├── Q2_industry_demand.sql
│   ├── Q3_salary_by_role.sql
│   ├── Q4_geographic_analysis.sql
│   ├── Q5_job_role_distribution.sql
│   ├── Q6_approval_factors.sql
│   ├── Q7_student_strategy.sql
│   ├── Q8_employer_approval_rates.sql
│   ├── Q9_salary_anomalies.sql
│   ├── Q10_industry_market_share.sql
│   ├── Q11_state_competition_index.sql
│   ├── Q12_opportunity_score.sql
│   ├── Q13_quarterly_volume.sql
│   ├── Q14_quarterly_approval_by_industry.sql
│   └── Q15_quarterly_salary_distribution.sql
│
├── dashboard/
│   └── H1B_Analysis_FY2024.pbix      # Power BI dashboard (5 pages)
│
├── report/
│   └── H1B_Analysis_Report_2024.docx # 25-page business report
│
└── README.md
```

---

## Data Source

**U.S. Department of Labor — Office of Foreign Labor Certification (OFLC)**
Labor Condition Application (LCA) Program — Fiscal Year 2024

- **Source URL:** [https://www.dol.gov/agencies/eta/foreign-labor/performance](https://www.dol.gov/agencies/eta/foreign-labor/performance)
- **Raw Records:** 558,618 rows × 22 columns (after cleaning)
- **Visa Classes Covered:** H-1B, H-1B1, E-3 (analysis filters to H-1B = 545,128 records)
- **Time Period:** Q1 2024 through Q4 2024 (full fiscal year)
- **Key Columns Used:** `CASE_STATUS`, `EMPLOYER_NAME`, `EMPLOYER_STATE`, `WORKSITE_STATE`, `WORKSITE_CITY`, `SOC_TITLE`, `NAICS_CODE`, `ANNUAL_SALARY`, `PW_WAGE_LEVEL`, `FULL_TIME_POSITION`, `QUARTER`, `VISA_CLASS`

---

## Phase 1 — Data Cleaning (Python / Google Colab)

**Notebook:** `H1B_2024_Clean.ipynb`

The raw DOL dataset required significant cleaning before MySQL import:

- **Null handling:** Removed rows with missing `EMPLOYER_NAME`, `SOC_TITLE`, `ANNUAL_SALARY`, or `WORKSITE_STATE`
- **Salary normalization:** Converted hourly/weekly/monthly pay periods to annual salary using standard multipliers (hourly × 2080, weekly × 52, monthly × 12, bi-weekly × 26)
- **Salary outlier removal:** Filtered salaries below $15,000 (data entry errors) and above $1,000,000 (executive outliers that skew averages)
- **String standardization:** Stripped whitespace, standardized case on `EMPLOYER_NAME` and `SOC_TITLE`, replaced special characters that break MySQL import
- **Column reduction:** Retained 22 most analytically relevant columns from the original 98-column raw file
- **Export:** Saved as pipe-delimited CSV (`h1b_pipe.csv`) to avoid comma conflicts in employer names
- **Final row count:** 558,618 rows loaded successfully into MySQL

---

## Phase 2 — MySQL Database Setup

**Database:** `h1b_analysis` | **Table:** `h1b_data`

```sql
-- Import command used (MySQL Workbench)
LOAD DATA INFILE 'C:/mysqldata/h1b_pipe.csv'
INTO TABLE h1b_data
FIELDS TERMINATED BY '|'
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;
```

**Record count verification:**
```sql
SELECT COUNT(*) FROM h1b_data;
-- Result: 558,618
```

**Key indexes added for query performance:**
```sql
CREATE INDEX idx_visa_class  ON h1b_data (VISA_CLASS);
CREATE INDEX idx_employer    ON h1b_data (EMPLOYER_NAME);
CREATE INDEX idx_state       ON h1b_data (WORKSITE_STATE);
CREATE INDEX idx_naics       ON h1b_data (NAICS_CODE);
CREATE INDEX idx_quarter     ON h1b_data (QUARTER);
```

---

## Phase 3 — SQL Analysis (15 Queries)

All 15 queries filter `WHERE VISA_CLASS = 'H-1B'` giving a working dataset of **545,128 applications**.

### Section A — Core Analysis (Q1–Q7)

| Query | Question | SQL Techniques Used |
|---|---|---|
| Q1 | Top H-1B Sponsoring Employers | GROUP BY, HAVING, ORDER BY, conditional aggregation |
| Q2 | Industry Demand by NAICS Code | CASE WHEN on NAICS prefix, multi-metric aggregation |
| Q3 | Salary Insights by Job Role (SOC Title) | GROUP BY SOC_TITLE, filtered aggregation |
| Q4 | Geographic Concentration (State + City) | Multi-level geographic grouping, COUNT DISTINCT |
| Q5 | Job Role Distribution | Percentage calculation using window SUM OVER() |
| Q6 | Approval vs. Denial Drivers | Three-part: wage level, salary band, employment type |
| Q7 | Student Strategic Roadmap | Composite strategy score, three-part analysis |

### Section B — Advanced Analysis (Q8–Q12)

| Query | Question | SQL Techniques Used |
|---|---|---|
| Q8 | Employer Approval Rates (Best + Worst) | HAVING with approval rate filter, denial rate calculation |
| Q9 | Salary Anomaly Detection | STDDEV(), coefficient of variation, JOIN-based subquery |
| Q10 | Industry Market Share | Window function: SUM() OVER() for cumulative % |
| Q11 | State Competition Index | Multi-metric index: apps/employer ratio + opportunity score |
| Q12 | H-1B Opportunity Score | Custom composite score (salary 40% + approval 40% + volume 20%) |

### Section C — Quarterly Time Analysis (Q13–Q15)

| Query | Question | SQL Techniques Used |
|---|---|---|
| Q13 | Quarterly Application Volume Trend | GROUP BY QUARTER, multi-status breakdown |
| Q14 | Quarterly Approval Rate by Industry | Cross-tabulation: QUARTER × industry, seasonal swing analysis |
| Q15 | Quarterly Salary Distribution | Percentile banding, CASE WHEN salary thresholds |

### Selected Query Results (verified from SQL output)

**Q6 — Salary Band vs. Approval Rate:**
```
Below $60,000     →  83.4% approval  (highest denial risk)
$60,000–$80,000   →  89.0% approval
$80,000–$100,000  →  91.6% approval  (+8.2 pt jump crossing $80K)
$100,000–$120,000 →  93.0% approval
$120,000–$150,000 →  93.3% approval
$150,000–$200,000 →  93.8% approval  (best band)
Above $200,000    →  93.2% approval
```

**Q12 — H-1B Opportunity Score (Top 5):**
```
1. Google LLC              — Score: 94.8  |  $179,769  |  97.2% approval
2. Microsoft Corporation   — Score: 93.0  |  $164,810  |  100.0% approval
3. Amazon.com Services LLC — Score: 90.2  |  $151,033  |  100.0% approval
4. Meta Platforms, Inc.    — Score: 89.7  |  $200,978  |  93.7% approval
5. Ernst & Young U.S. LLP  — Score: 88.5  |  $146,720  |  97.8% approval
```

**Q13 — Quarterly Trend:**
```
Q1 (Jan–Mar):  95,949 apps  |  87.9% approval  |  $123,572 avg salary
Q2 (Apr–Jun): 119,946 apps  |  92.4% approval  |  $129,878 avg salary
Q3 (Jul–Sep): 212,221 apps  |  94.1% approval  |  $115,070 avg salary  ← Peak quarter
Q4 (Oct–Dec): 117,012 apps  |  91.2% approval  |  $130,399 avg salary
```

---

## Phase 4 — Power BI Dashboard (5 Pages)

**File:** `H1B_Analysis_FY2024.pbix`

All tables imported directly from MySQL using MySQL Connector/NET → Power BI Get Data → MySQL database (server: localhost, database: h1b_analysis). Query results were imported as named tables — not the raw 558,618-row dataset.

| Page | Title | Visuals | Queries Used |
|---|---|---|---|
| 1 | H-1B Overview | 3 KPI cards, quarterly certified line chart, quarterly salary trend | Q13, Q15 |
| 2 | Employer Analysis | Top employers bar, Opportunity Score bar, denial rate bar, 100% approval table | Q1, Q8, Q12 |
| 3 | Salary & Industry | Industry demand bar, salary by role bar, avg salary by industry, market share donut | Q2, Q3, Q9, Q10 |
| 4 | Geographic Distribution | Top states bar, top cities bar, state competition table, avg salary by state bar | Q4, Q11 |
| 5 | Student Strategy | Top job roles bar, best industries score bar, wage level bar, quarterly trend by industry | Q5, Q6, Q7, Q14 |

**Dashboard design:** Dark navy theme (#1F3864 background), teal (#1ABC9C) and gold accent colors, consistent card layout across all 5 pages.

---

## Phase 5 — Business Report

**File:** `H1B_Analysis_Report_2024.docx`

- 25 pages covering all 15 analytical questions
- 7 embedded charts generated from verified SQL data
- Each section includes: data table → key takeaway box → recommendation box
- Color-coded insight boxes: teal (recommendation), amber (warning), blue (key finding)
- Cover page with 4 KPI cards and full project metadata

---

## Key Analytical Findings

### 1. Salary is the #1 approval risk factor — not the employer

Applications below $60,000 approve at 83.4% vs 93.8% for the $150,000–$200,000 band — a 10.4 percentage point gap. Among large employers (200+ applications), even the employer with the highest relative denial rate (People Tech Group at 2.16%) still achieves 97.84% approval. The data is unambiguous: **salary level matters far more than employer brand**.

### 2. Information Technology dominates on every quality metric

IT ranks only 3rd in application volume (48,009 applications) but leads every quality metric: highest approval rate (94.7%), highest average salary ($159,252), and most committed sponsors (13 applications per employer vs Healthcare's 4). IT also shows the most consistent salary distribution — only 29.4% coefficient of variation vs Healthcare's 70.9%.

### 3. Q3 is the best filing quarter — but not for salary quality

Q3 (July–September) accounts for 38.9% of annual H-1B volume and achieves 94.1% approval — the best of any quarter. However, Q3 also has the lowest average salary ($115,070) because mass volume includes proportionally more mid-level positions. Q4 has the highest salary quality with 29.6% of applications above $150,000 — proportionally 57% better odds than Q3's 18.8%.

### 4. 15 employers achieved 100% approval across 200+ applications

Amazon alone has three entities on this list with a combined 5,817 applications and zero denials (Amazon.com Services, Amazon Web Services, Amazon Development Center). Block Inc. leads in salary among perfect-record employers at $196,860 average. Ford Motor Company and General Motors demonstrate that manufacturing is a reliable H-1B pathway beyond the tech sector.

### 5. Washington state offers the best overall opportunity index

Despite only 3,240 unique employers (vs California's 14,856), Washington state achieves the highest approval rate (95.4%), second highest average salary ($151,796), and the best composite opportunity index (85.6). The concentration of Amazon and Microsoft creates a high-competition but high-quality market.

---

## Limitations

1. **"Unknown" wage level category:** Approximately 42,000 applications in the dataset have `PW_WAGE_LEVEL` recorded as null or unclassified. These are excluded from wage level analysis but remain in all other aggregations. This may slightly affect Level I–IV approval rate comparisons.

2. **Employer name deduplication:** The DOL dataset records employer names as free-text strings. Amazon alone appears under multiple entity names (Amazon.com Services LLC, Amazon Web Services Inc., Amazon Development Center U.S., Amazon Data Services Inc.). No deduplication was applied — each legal entity is treated as a separate employer. Amazon's true combined volume across all entities exceeds 20,000 applications (Amazon.com Services LLC 12,182 + Amazon Web Services Inc. 3,256 + Amazon.com Services VA 2,078 + Amazon Development Center U.S. 1,787 + Amazon Data Services Inc. 774 = 20,077 combined).

3. **Salary normalization assumptions:** Non-annual pay rates were converted using standard multipliers (hourly × 2080 for full-time). Actual contract hours may vary. Part-time hourly roles may be overstated as a result.

4. **NAICS code grouping:** Industry classification uses the first 2 digits of the NAICS code. Some borderline companies (e.g., large IT consulting firms) may be classified under Professional & Technical Services (NAICS 54) rather than Information Technology (NAICS 51), which pulls down the IT sector's volume figure.

5. **Geographic analysis scope:** City-level analysis uses `WORKSITE_CITY` which is the work location, not the employer headquarters. Remote or hybrid roles may be assigned to incorrect cities.

6. **No year-over-year comparison:** This analysis covers FY2024 only. Trends, approval rate shifts, and salary changes relative to prior years are not assessed.

---

## How to Reproduce

### Step 1 — Run the Python Notebook
Open `H1B_2024_Clean.ipynb` in Google Colab. The notebook downloads the raw DOL OFLC LCA FY2024 file, performs all cleaning steps, and exports `h1b_pipe.csv`.

### Step 2 — Set Up MySQL
```sql
CREATE DATABASE h1b_analysis;
USE h1b_analysis;
-- Run the CREATE TABLE statement from the notebook output
-- Then run the LOAD DATA INFILE command with your local path to h1b_pipe.csv
```

### Step 3 — Run SQL Queries
Execute all 15 `.sql` files from the `sql/` folder in MySQL Workbench. Each file is self-contained and includes comments explaining the business question, techniques used, and which Power BI page it feeds.

### Step 4 — Open Power BI Dashboard
Open `H1B_Analysis_FY2024.pbix` in Power BI Desktop. Update the MySQL connection string to point to your local MySQL instance (server: `localhost`, database: `h1b_analysis`). Refresh all tables.

---

## Tools & Environment

| Tool | Version | Purpose |
|---|---|---|
| Python | 3.10+ | Data cleaning and EDA |
| pandas | 1.5+ | DataFrame operations |
| Google Colab | — | Cloud notebook environment |
| MySQL | 8.0 | Database and SQL analysis |
| MySQL Workbench | 8.0 | Query development and execution |
| MySQL Connector/NET | 8.0 | Power BI to MySQL connection |
| Power BI Desktop | Latest | Interactive dashboard |
| Microsoft Word | — | Business report |

---

## Author

**Aditya**
Data Analyst | Python · SQL · Power BI

*This project was built as a portfolio piece to demonstrate end-to-end data analytics capability — from raw government data to executive-ready insights — using a real-world dataset of 558,618 records.*

---

## Data Citation

U.S. Department of Labor, Employment and Training Administration, Office of Foreign Labor Certification.
*Labor Condition Application (LCA) Disclosure Data — FY2024.*
Retrieved from: https://www.dol.gov/agencies/eta/foreign-labor/performance
