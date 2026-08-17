/* ============================================================================
   EMPLOYEE ATTRITION & WORKFORCE ANALYTICS  —  SQL LAYER
   Engine  : MySQL 8.0
   Dataset : 350 employees, 37 leavers (10.57% attrition)

   Business question: which employees are likely to leave, and why?

   Required analyses (project brief):
       A. Department-wise attrition
       B. Salary vs attrition
       C. Experience analysis
       D. Promotion analysis
   Techniques demonstrated: JOIN, GROUP BY, HAVING, window functions,
   CTEs, CASE bucketing, subqueries.
   ========================================================================= */


/* ============================================================================
   SECTION 1 — SCHEMA
   The flat spreadsheet is normalised into three tables so the analysis
   requires real joins. Job Role -> Department is a clean 1:many mapping in
   the source data (verified: no role appears under two departments).
   ========================================================================= */

DROP DATABASE IF EXISTS hr_analytics;
CREATE DATABASE hr_analytics;
USE hr_analytics;

CREATE TABLE departments (
    dept_id   INT PRIMARY KEY,
    dept_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE job_roles (
    role_id    INT PRIMARY KEY,
    role_title VARCHAR(80) NOT NULL,
    dept_id    INT NOT NULL,
    CONSTRAINT fk_role_dept FOREIGN KEY (dept_id) REFERENCES departments(dept_id)
);

CREATE TABLE employees (
    emp_id             VARCHAR(10) PRIMARY KEY,
    age                INT           NOT NULL,
    gender             VARCHAR(10)   NOT NULL,
    role_id            INT           NOT NULL,
    salary             INT           NOT NULL,
    experience_yrs     INT           NOT NULL,
    years_at_company   INT           NOT NULL,
    job_satisfaction   TINYINT       NOT NULL,   -- 1 (low) to 5 (high)
    work_life_balance  TINYINT       NOT NULL,   -- 1 (poor) to 5 (excellent)
    overtime           ENUM('Yes','No') NOT NULL,
    promoted           ENUM('Yes','No') NOT NULL,-- has ever been promoted
    performance_rating TINYINT       NOT NULL,   -- 1 to 5
    attrition          ENUM('Yes','No') NOT NULL,-- Yes = employee left
    CONSTRAINT fk_emp_role FOREIGN KEY (role_id) REFERENCES job_roles(role_id)
);

CREATE INDEX idx_emp_attrition ON employees(attrition);
CREATE INDEX idx_emp_role      ON employees(role_id);


/* ============================================================================
   SECTION 2 — LOAD
   Adjust the paths to wherever you saved the three CSV files.
   If secure_file_priv blocks LOAD DATA INFILE, either
     (a) run the client with:  mysql --local-infile=1 -u root -p
         and use LOAD DATA LOCAL INFILE, or
     (b) use MySQL Workbench: right-click the table -> Table Data Import Wizard.
   Load order matters: parents before children (FK constraints).
   ========================================================================= */

LOAD DATA LOCAL INFILE 'departments.csv'
INTO TABLE departments
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'job_roles.csv'
INTO TABLE job_roles
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE 'employees.csv'
INTO TABLE employees
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 ROWS;


/* ============================================================================
   SECTION 3 — DATA VALIDATION
   Always run these first. Expected: 6 / 18 / 350, and no orphan rows.
   ========================================================================= */

-- Q0.1  Row counts
-- Expected: departments 6, job_roles 18, employees 350
SELECT 'departments' AS table_name, COUNT(*) AS row_count FROM departments
UNION ALL
SELECT 'job_roles',   COUNT(*) FROM job_roles
UNION ALL
SELECT 'employees',   COUNT(*) FROM employees;

-- Q0.2  Referential integrity check — expected: 0 rows returned
SELECT e.emp_id, e.role_id
FROM employees e
LEFT JOIN job_roles r ON e.role_id = r.role_id
WHERE r.role_id IS NULL;

-- Q0.3  Overall attrition rate
-- Expected: 350 employees, 37 leavers, 10.57%
SELECT
    COUNT(*)                                                    AS total_employees,
    SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)          AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                                  AS attrition_rate_pct
FROM employees;


/* ============================================================================
   SECTION 4 — ANALYSIS A: DEPARTMENT-WISE ATTRITION
   ========================================================================= */

-- Q1  Attrition rate by department          [JOIN + GROUP BY]
-- Expected: IT 15.00% (highest), Operations 3.33% (lowest)
SELECT
    d.dept_name,
    COUNT(*)                                              AS headcount,
    SUM(CASE WHEN e.attrition = 'Yes' THEN 1 ELSE 0 END)  AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN e.attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                            AS attrition_rate_pct,
    ROUND(AVG(e.salary), 0)                               AS avg_salary
FROM employees e
JOIN job_roles   r ON e.role_id = r.role_id
JOIN departments d ON r.dept_id = d.dept_id
GROUP BY d.dept_name
ORDER BY attrition_rate_pct DESC;

-- Q2  Departments performing WORSE than the company average   [HAVING]
-- The company baseline is 10.57%. HAVING filters on the aggregate,
-- which a WHERE clause cannot do.
-- Expected: IT, Marketing, Sales
SELECT
    d.dept_name,
    COUNT(*)                                              AS headcount,
    ROUND(100.0 * SUM(CASE WHEN e.attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                            AS attrition_rate_pct
FROM employees e
JOIN job_roles   r ON e.role_id = r.role_id
JOIN departments d ON r.dept_id = d.dept_id
GROUP BY d.dept_name
HAVING attrition_rate_pct > (
        SELECT 100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END) / COUNT(*)
        FROM employees)
ORDER BY attrition_rate_pct DESC;

-- Q3  Rank departments by attrition rate               [WINDOW FUNCTION]
-- RANK() over the aggregated result set. Also shows each department's
-- share of all company leavers, which is what HR actually budgets against.
-- Expected: IT ranked 1, and IT accounts for 32.43% of all leavers
WITH dept_stats AS (
    SELECT
        d.dept_name,
        COUNT(*)                                             AS headcount,
        SUM(CASE WHEN e.attrition = 'Yes' THEN 1 ELSE 0 END) AS employees_left
    FROM employees e
    JOIN job_roles   r ON e.role_id = r.role_id
    JOIN departments d ON r.dept_id = d.dept_id
    GROUP BY d.dept_name
)
SELECT
    dept_name,
    headcount,
    employees_left,
    ROUND(100.0 * employees_left / headcount, 2)                    AS attrition_rate_pct,
    RANK() OVER (ORDER BY 1.0 * employees_left / headcount DESC)    AS attrition_rank,
    ROUND(100.0 * employees_left / SUM(employees_left) OVER (), 2)  AS pct_of_all_leavers
FROM dept_stats
ORDER BY attrition_rank;

-- Q4  Worst job role inside each department            [WINDOW FUNCTION]
-- ROW_NUMBER() partitioned by department picks the single highest-attrition
-- role per department — the level at which HR can actually intervene.
-- Roles with fewer than 10 employees are excluded as too small to trust.
WITH role_stats AS (
    SELECT
        d.dept_name,
        r.role_title,
        COUNT(*)                                             AS headcount,
        SUM(CASE WHEN e.attrition = 'Yes' THEN 1 ELSE 0 END) AS employees_left
    FROM employees e
    JOIN job_roles   r ON e.role_id = r.role_id
    JOIN departments d ON r.dept_id = d.dept_id
    GROUP BY d.dept_name, r.role_title
    HAVING headcount >= 10
),
ranked AS (
    SELECT
        dept_name, role_title, headcount, employees_left,
        ROUND(100.0 * employees_left / headcount, 2) AS attrition_rate_pct,
        ROW_NUMBER() OVER (PARTITION BY dept_name
                           ORDER BY 1.0 * employees_left / headcount DESC,
                                    headcount DESC)  AS rn
    FROM role_stats
)
SELECT dept_name, role_title, headcount, employees_left, attrition_rate_pct
FROM ranked
WHERE rn = 1
ORDER BY attrition_rate_pct DESC;


/* ============================================================================
   SECTION 5 — ANALYSIS B: SALARY VS ATTRITION
   ========================================================================= */

-- Q5  Average salary of leavers vs stayers
-- Expected: stayers 50,782 vs leavers 39,227 — a gap of 11,555
SELECT
    attrition,
    COUNT(*)                AS employees,
    ROUND(AVG(salary), 0)   AS avg_salary,
    MIN(salary)             AS min_salary,
    MAX(salary)             AS max_salary
FROM employees
GROUP BY attrition;

-- Q6  Attrition rate by salary band                    [CASE + GROUP BY]
-- Expected: Below 30K 19.70%, 70K+ 3.77% — a 5x spread
SELECT
    CASE
        WHEN salary <  30000 THEN 'Below 30K'
        WHEN salary <  50000 THEN '30K-49K'
        WHEN salary <  70000 THEN '50K-69K'
        ELSE                      '70K+'
    END AS salary_band,
    COUNT(*)                                            AS headcount,
    SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)  AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                          AS attrition_rate_pct
FROM employees
GROUP BY salary_band
ORDER BY MIN(salary);

-- Q7  Underpaid relative to department peers           [WINDOW FUNCTION]
-- AVG() OVER (PARTITION BY department) compares each employee against their
-- own department mean rather than the company mean — the fair comparison,
-- since an IT salary and an HR salary are not interchangeable.
SELECT
    e.emp_id,
    d.dept_name,
    r.role_title,
    e.salary,
    ROUND(AVG(e.salary) OVER (PARTITION BY d.dept_name), 0)      AS dept_avg_salary,
    ROUND(e.salary - AVG(e.salary) OVER (PARTITION BY d.dept_name), 0) AS gap_to_dept_avg,
    e.attrition
FROM employees e
JOIN job_roles   r ON e.role_id = r.role_id
JOIN departments d ON r.dept_id = d.dept_id
ORDER BY gap_to_dept_avg ASC
LIMIT 20;

-- Q8  Does being paid below the department average raise attrition?
-- Wraps Q7 in a CTE and aggregates. This is the query that turns the
-- salary story into evidence — and it is the strongest single result in
-- the whole SQL layer.
-- Expected: below dept average 16.57% vs at/above 4.97% — a 3.3x gap
WITH pay_position AS (
    SELECT
        e.emp_id,
        e.attrition,
        e.salary,
        AVG(e.salary) OVER (PARTITION BY d.dept_name) AS dept_avg_salary
    FROM employees e
    JOIN job_roles   r ON e.role_id = r.role_id
    JOIN departments d ON r.dept_id = d.dept_id
)
SELECT
    CASE WHEN salary < dept_avg_salary THEN 'Below dept average'
         ELSE 'At or above dept average' END          AS pay_position,
    COUNT(*)                                          AS headcount,
    SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END) AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                        AS attrition_rate_pct
FROM pay_position
GROUP BY pay_position;


/* ============================================================================
   SECTION 6 — ANALYSIS C: EXPERIENCE ANALYSIS
   ========================================================================= */

-- Q9  Attrition by experience group
-- Expected: Junior 20.48%, Mid-Level 12.20%, Senior 5.41%
SELECT
    CASE
        WHEN experience_yrs <= 2 THEN 'Junior (0-2 yrs)'
        WHEN experience_yrs <= 5 THEN 'Mid-Level (3-5 yrs)'
        ELSE                          'Senior (6+ yrs)'
    END AS experience_group,
    COUNT(*)                                            AS headcount,
    SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)  AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                          AS attrition_rate_pct,
    ROUND(AVG(salary), 0)                               AS avg_salary
FROM employees
GROUP BY experience_group
ORDER BY MIN(experience_yrs);

-- Q10  Tenure at company vs attrition
-- Distinguishes total career experience from time at THIS company.
SELECT
    CASE
        WHEN years_at_company <  1 THEN 'Under 1 year'
        WHEN years_at_company <= 3 THEN '1-3 years'
        WHEN years_at_company <= 6 THEN '4-6 years'
        ELSE                            '7+ years'
    END AS tenure_band,
    COUNT(*)                                            AS headcount,
    SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)  AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                          AS attrition_rate_pct
FROM employees
GROUP BY tenure_band
ORDER BY MIN(years_at_company);

-- Q11  Experience profile of leavers vs stayers
-- Expected: leavers average 3.6 yrs experience, stayers 6.1 yrs
SELECT
    attrition,
    COUNT(*)                            AS employees,
    ROUND(AVG(experience_yrs), 1)       AS avg_experience_yrs,
    ROUND(AVG(years_at_company), 1)     AS avg_tenure_yrs,
    ROUND(AVG(age), 1)                  AS avg_age,
    ROUND(AVG(job_satisfaction), 2)     AS avg_job_satisfaction
FROM employees
GROUP BY attrition;


/* ============================================================================
   SECTION 7 — ANALYSIS D: PROMOTION ANALYSIS
   ========================================================================= */

-- Q12  Attrition by promotion history
-- NOTE FOR THE REPORT: this result is counter-intuitive. Promoted employees
-- show HIGHER attrition (14.43%) than never-promoted (9.09%).
-- The obvious defence is a confound — but Q13 rules out the easy ones:
-- promoted staff are slightly LESS experienced (5.4 vs 6.0 yrs) and paid
-- slightly LESS (47,980 vs 50,166), not more. Q14 then holds experience
-- constant and the pattern survives inside both the Junior and Mid-Level
-- groups. So this is a real pattern in the data, not an artefact.
-- Plausible reading: a promotion raises expectations and market visibility,
-- and if pay does not follow, the employee leaves. Present it as an open
-- question the data cannot settle, not as a proven mechanism.
SELECT
    promoted AS ever_promoted,
    COUNT(*)                                            AS headcount,
    SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)  AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                          AS attrition_rate_pct
FROM employees
GROUP BY promoted;

-- Q13  Who actually gets promoted? (tests the confound in Q12)
SELECT
    promoted AS ever_promoted,
    COUNT(*)                        AS headcount,
    ROUND(AVG(experience_yrs), 1)   AS avg_experience_yrs,
    ROUND(AVG(salary), 0)           AS avg_salary,
    ROUND(AVG(performance_rating), 2) AS avg_performance
FROM employees
GROUP BY promoted;

-- Q14  Promotion crossed with experience group
-- Holding experience roughly constant, does promotion still look bad?
-- Expected: yes for Junior (28.57% promoted vs 16.36% not) and Mid-Level
-- (16.67% vs 10.34%), but it reverses for Senior (4.44% vs 5.71%).
SELECT
    CASE
        WHEN experience_yrs <= 2 THEN 'Junior (0-2 yrs)'
        WHEN experience_yrs <= 5 THEN 'Mid-Level (3-5 yrs)'
        ELSE                          'Senior (6+ yrs)'
    END AS experience_group,
    promoted AS ever_promoted,
    COUNT(*)                                            AS headcount,
    SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)  AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                          AS attrition_rate_pct
FROM employees
GROUP BY experience_group, promoted
ORDER BY MIN(experience_yrs), ever_promoted;


/* ============================================================================
   SECTION 8 — HIGH-RISK COHORT (feeds the Power BI watchlist page)
   ========================================================================= */

-- Q15  Risk scoring: one point per risk factor        [CASE + JOIN]
-- Factors: low salary band, junior experience, low satisfaction,
--          overtime, poor work-life balance.
SELECT
    e.emp_id,
    d.dept_name,
    r.role_title,
    e.salary,
    e.experience_yrs,
    e.job_satisfaction,
    e.overtime,
    (CASE WHEN e.salary < 30000          THEN 1 ELSE 0 END)
  + (CASE WHEN e.experience_yrs <= 2     THEN 1 ELSE 0 END)
  + (CASE WHEN e.job_satisfaction <= 2   THEN 1 ELSE 0 END)
  + (CASE WHEN e.overtime = 'Yes'        THEN 1 ELSE 0 END)
  + (CASE WHEN e.work_life_balance <= 2  THEN 1 ELSE 0 END) AS risk_score,
    e.attrition
FROM employees e
JOIN job_roles   r ON e.role_id = r.role_id
JOIN departments d ON r.dept_id = d.dept_id
ORDER BY risk_score DESC, e.salary ASC
LIMIT 25;

-- Q16  Does the risk score actually work?
-- Validates Q15 against known outcomes. If attrition rate rises with
-- risk_score, the scoring rule has signal.
-- Expected: 2.06% at score 0, rising to 32.43% at score 3.
-- Score 4 dips to 20.00%, but that bucket holds only 10 employees, so the
-- dip is noise, not a real reversal. Say so if asked in the viva.
WITH scored AS (
    SELECT
        (CASE WHEN salary < 30000         THEN 1 ELSE 0 END)
      + (CASE WHEN experience_yrs <= 2    THEN 1 ELSE 0 END)
      + (CASE WHEN job_satisfaction <= 2  THEN 1 ELSE 0 END)
      + (CASE WHEN overtime = 'Yes'       THEN 1 ELSE 0 END)
      + (CASE WHEN work_life_balance <= 2 THEN 1 ELSE 0 END) AS risk_score,
        attrition
    FROM employees
)
SELECT
    risk_score,
    COUNT(*)                                            AS headcount,
    SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)  AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                          AS attrition_rate_pct
FROM scored
GROUP BY risk_score
ORDER BY risk_score;

/* ========================================================================= */
/* END OF SCRIPT                                                             */
/* ========================================================================= */
