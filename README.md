<h1 align="center">Employee Attrition & Workforce Analytics</h1>

<p align="center">
  <em>An end-to-end data analytics project answering one question:<br>
  <strong>which employees are likely to leave, and why?</strong></em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Python-3.10+-3776AB?style=flat-square&logo=python&logoColor=white" alt="Python">
  <img src="https://img.shields.io/badge/MySQL-8.0-4479A1?style=flat-square&logo=mysql&logoColor=white" alt="MySQL">
  <img src="https://img.shields.io/badge/Power_BI-F2C811?style=flat-square&logo=powerbi&logoColor=black" alt="Power BI">
  <img src="https://img.shields.io/badge/Excel-217346?style=flat-square&logo=microsoftexcel&logoColor=white" alt="Excel">
  <img src="https://img.shields.io/badge/scikit--learn-F7931E?style=flat-square&logo=scikitlearn&logoColor=white" alt="scikit-learn">
</p>

---

## Table of Contents

- [Overview](#overview)
- [The Dataset](#the-dataset)
- [Tech Stack](#tech-stack)
- [Repository Structure](#repository-structure)
- [Key Findings](#key-findings)
- [What Did *Not* Hold Up](#what-did-not-hold-up)
- [The SQL Layer](#the-sql-layer)
- [Exploratory Analysis](#exploratory-analysis)
- [Model Building](#model-building)
- [Risk Scoring](#risk-scoring)
- [Recommendations](#recommendations)
- [Limitations](#limitations)
- [Reproducing This Analysis](#reproducing-this-analysis)

---

## Overview

Replacing an employee typically costs between half and twice their annual salary once
recruitment, onboarding and lost productivity are counted. Most organisations only
learn why someone left during the exit interview — by which point the decision is made.

This project reverses that. It analyses **350 employee records with 37 recorded
departures** to identify the measurable conditions associated with leaving, then builds
a model that flags at-risk employees while there is still time to act.

The project deliberately holds itself to one rule: **no difference is reported as a
finding unless it survives statistical significance testing.** That rule turned out to
matter — three widely assumed drivers of attrition did not survive it.

**Overall attrition rate: 10.57%** (37 of 350)

---

## The Dataset

| Attribute | Type | Range / Values |
|---|---|---|
| Employee ID | Identifier | EMP001–EMP350 |
| Age | Numeric | 21–54 (mean 32.2) |
| Gender | Categorical | Male 197, Female 153 |
| Department | Categorical | 6 departments |
| Job Role | Categorical | 18 roles |
| Salary | Numeric | 20,000–105,600 (mean 49,560) |
| Experience | Numeric | 0–17 years |
| Years at Company | Numeric | 0–11 years |
| Job Satisfaction | Ordinal | 1 (low) – 5 (high) |
| Work-Life Balance | Ordinal | 1–5 |
| Overtime | Binary | Yes 115, No 235 |
| Promotion History | Binary | Yes 97, No 253 |
| Performance Rating | Ordinal | 1–5 |
| **Attrition** | **Binary (target)** | **Yes 37, No 313** |

Data profiling confirmed **zero missing values, zero duplicate IDs and zero duplicate
rows** — no imputation was required.

<p align="center">
  <img src="04_Python/figures/01_target_balance.png" width="700" alt="Target balance">
</p>

> **The single most important number in this project is 10.57%.**
> Because the classes are so imbalanced, a model that predicts *"nobody leaves"* scores
> **89.43% accuracy** while identifying zero at-risk employees. This governs the entire
> evaluation strategy — accuracy is rejected as a metric throughout.

---

## Tech Stack

| Stage | Tool | What it does here |
|---|---|---|
| Profiling & KPIs | **Excel** | Cleaning, derived bands, KPI dashboard, 10 pivot tables, 9 charts |
| Relational analysis | **MySQL 8.0** | Normalised 3-table schema, joins, `HAVING`, window functions |
| Dashboarding | **Power BI** | Executive HR dashboard, drill-down, risk watchlist |
| Statistical analysis | **Python** — pandas, SciPy | EDA, chi-square & t-tests, feature engineering |
| Prediction | **scikit-learn** | Logistic regression, tree models, cross-validation, risk scoring |

---

## Repository Structure

```
Employee_Attrition_Project/
│
├── 01_Excel/
│   └── HR_Attrition_Analysis.xlsx      5 sheets · 3,411 formulas · 0 errors
│
├── 02_SQL/
│   ├── hr_attrition_mysql.sql          Schema + 17 analytical queries
│   ├── SQL_Expected_Results.txt        Verified output of every query
│   ├── employees.csv                   Normalised fact table
│   ├── job_roles.csv                   Dimension
│   └── departments.csv                 Dimension
│
├── 04_Python/
│   ├── 01_EDA.ipynb                    Profiling, EDA, significance testing
│   ├── 02_Model.ipynb                  Modelling, evaluation, risk scoring
│   ├── employee_risk_scores.csv        Per-employee probability + risk band
│   ├── hr_clean.csv                    Analysis-ready data
│   ├── hr_features.csv                 With 6 engineered features
│   └── figures/                        12 publication-resolution figures
│
├── 05_Report/
│   └── Employee_Attrition_Report.docx  Full written report
│
├── Attrition_Project_Roadmap.md
└── README.md
```

Every notebook is committed **with its outputs saved**, so all charts and results render
directly on GitHub without running anything.

---

## Key Findings

### 1. Relative pay beats absolute pay

The strongest result in the project. Comparing each employee against **their own
department's average** — not the company average — separates attrition more sharply
than raw salary bands do.

| Pay position | Headcount | Left | Attrition rate |
|---|---|---|---|
| Below department average | 169 | 28 | **16.57%** |
| At or above department average | 181 | 9 | **4.97%** |

A **3.3× difference**. This matters practically: an organisation can audit pay against
department medians far more easily than it can raise every salary.

### 2. Risk is concentrated in early career and the first year

<p align="center">
  <img src="04_Python/figures/06_banded_attrition.png" width="850" alt="Banded attrition">
</p>

| Segment | Attrition rate |
|---|---|
| Salary below 30K | **19.70%** |
| Salary 70K+ | 3.77% |
| Junior (0–2 yrs experience) | **20.48%** |
| Senior (6+ yrs experience) | 5.41% |
| Tenure under 1 year | **16.67%** |
| Tenure 7+ years | **0.00%** (0 of 31) |

Not one of the 31 employees with seven or more years at the company left.

### 3. Job satisfaction shows a clean gradient

<p align="center">
  <img src="04_Python/figures/04_ordinal_attrition.png" width="850" alt="Ordinal attrition">
</p>

Attrition falls steadily from **29.4% at satisfaction score 1** to **5.6% at score 5**.
It is the only categorical variable that survived chi-square testing (p = 0.0038).

Work-life balance and performance rating, by contrast, show no monotonic trend — a good
example of why plotting alone is not evidence.

### 4. Leavers earn substantially less

| | Average salary | Average experience | Average tenure | Average satisfaction |
|---|---|---|---|---|
| **Stayers** | 50,782 | 6.1 yrs | 3.0 yrs | 3.32 |
| **Leavers** | 39,227 | 3.6 yrs | 1.9 yrs | 2.68 |
| **Gap** | **11,555** | 2.5 yrs | 1.1 yrs | 0.64 |

---

## What Did *Not* Hold Up

This section exists because **null results are findings too** — and acting on a
difference that is really sampling noise wastes real budget.

| Variable | Raw appearance | p-value | Verdict |
|---|---|---|---|
| **Department** | IT 15.0% vs Operations 3.3% | 0.399 | ❌ Not significant |
| **Overtime** | 12.2% vs 9.8% | 0.619 | ❌ Not significant |
| **Gender** | 11.1% vs 10.2% | 0.909 | ❌ Not significant |
| **Work-Life Balance** | no clear trend | 0.310 | ❌ Not significant |
| **Performance Rating** | no clear trend | 0.284 | ❌ Not significant |

The department result is the instructive one. A 15.0% vs 3.3% gap looks dramatic on a
bar chart — but with 37 leavers spread across six departments, the cell counts are small
enough that the difference sits within sampling variation. **A department-targeted
retention programme cannot be justified on this evidence.**

The overtime result is worth flagging too: overtime is the headline driver in most
published HR attrition studies. In this dataset, it isn't one.

> These are better read as *"this dataset cannot detect an effect"* than
> *"there is no effect."* With 37 positive cases, statistical power is limited.

### One unresolved finding

Promoted employees left **more** often (14.43%) than never-promoted employees (9.09%) —
the opposite of the expected direction. The obvious explanation is a confound, so it was
tested:

- Promoted staff are *less* experienced (5.4 vs 6.0 yrs) — rules out seniority
- Promoted staff are *less* well paid (47,980 vs 50,166) — rules out pay level
- Holding experience constant, the pattern **persists** (Junior: 28.57% vs 16.36%)

The pattern appears real within this dataset. A plausible reading is that promotion
raises both expectations and external market visibility, and where pay does not follow,
the employee leaves. **This dataset cannot confirm that mechanism**, and the finding is
reported as an open question rather than a conclusion. (It was not significant under
chi-square testing, p = 0.207.)

---

## The SQL Layer

The flat spreadsheet is normalised into three related tables so the analysis requires
genuine joins. This was verified valid — **no job role appears under two departments**,
so the role-to-department mapping is cleanly one-to-many.

```
departments ──< job_roles ──< employees
```

**17 queries** demonstrating `JOIN`, `GROUP BY`, `HAVING`, CTEs, and the window
functions `RANK()`, `ROW_NUMBER()` and `AVG() OVER (PARTITION BY ...)`.

The most important one compares each employee to their own department mean:

```sql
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
         ELSE 'At or above dept average' END           AS pay_position,
    COUNT(*)                                           AS headcount,
    SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END) AS employees_left,
    ROUND(100.0 * SUM(CASE WHEN attrition = 'Yes' THEN 1 ELSE 0 END)
                / COUNT(*), 2)                         AS attrition_rate_pct
FROM pay_position
GROUP BY pay_position;
```

Every query was executed against the real data before publication, and its verified
output is recorded in [`SQL_Expected_Results.txt`](02_SQL/SQL_Expected_Results.txt).

---

## Exploratory Analysis

<p align="center">
  <img src="04_Python/figures/07_correlation.png" width="620" alt="Correlation matrix">
</p>

**A multicollinearity warning that shapes the interpretation:** age, salary, experience
and years at company are all strongly inter-correlated — older employees have more
experience, earn more, and have longer tenure. This inflates the standard errors on
logistic regression coefficients and means the *relative ranking* of these variables in
the model is not stable. The cluster should be read as a whole, not variable by variable.

### Engineered features

| Feature | Definition | Attrition split |
|---|---|---|
| `BelowDeptAvg` | Salary below own department mean | **16.57% vs 4.97%** |
| `LowSatisfaction` | Job satisfaction of 1 or 2 | **19.51% vs 7.84%** |
| `IsNewJoiner` | Under one year at company | **16.67% vs 8.46%** |
| `SalaryVsDeptAvg` | Salary minus department mean | continuous |
| `SalaryPerYearExp` | Salary ÷ years of experience | continuous |
| `TenureRatio` | Years at company ÷ total experience | continuous |

---

## Model Building

### Evaluation strategy

With only 37 positive cases, a single 80/20 split leaves roughly **7 leavers in the test
set** — any metric computed that way swings wildly with the random seed. This project
uses **stratified 5-fold cross-validation** and reports the fold-to-fold standard
deviation alongside every mean. The spread is part of the result.

**Class imbalance** is handled with `class_weight='balanced'` rather than SMOTE. With 37
real leavers, synthetic minority points would mostly interpolate between a handful of
neighbours — adding apparent volume without adding information, and inflating CV scores
if applied before splitting. Class weighting alters no data and cannot leak.

### Results

| Model | ROC-AUC | Recall (leavers) | Precision | F1 | Accuracy |
|---|---|---|---|---|---|
| **Logistic Regression** | 0.675 ± 0.045 | **0.589** ± 0.137 | 0.190 | 0.285 | 0.677 |
| Decision Tree | 0.666 ± 0.121 | 0.596 ± 0.225 | 0.166 | 0.259 | 0.651 |
| Random Forest | **0.690** ± 0.058 | 0.193 ± 0.142 | 0.253 | 0.195 | **0.840** |
| *Baseline — predict "stays"* | *0.500* | *0.000* | *0.000* | *0.000* | *0.894* |

<p align="center">
  <img src="04_Python/figures/09_roc_curves.png" width="560" alt="ROC curves">
</p>

### An honest assessment

**This is a modest model, and the write-up says so.** ROC-AUC ≈ 0.68 means it ranks a
random leaver above a random stayer about 68% of the time — better than a coin flip,
well short of a reliable predictor. At the default threshold it catches **22 of 37
leavers** while raising **98 false alarms**, giving precision of 0.18.

Two rows in that table deserve attention:

- **The baseline scores the highest accuracy of anything here (0.894)** while finding
  nobody. This is why accuracy is rejected as the headline metric.
- **Random Forest illustrates the same trap from the other direction** — best accuracy
  (0.840), worst recall (0.193). It scores well by mostly predicting "stays."

The defensible claim is **prioritisation, not prediction**: the model separates
higher-risk from lower-risk employees well enough to direct limited HR attention.

<p align="center">
  <img src="04_Python/figures/08_confusion_matrices.png" width="850" alt="Confusion matrices">
</p>

### Threshold selection

The default 0.50 cut-off reflects no business judgement. Because a missed leaver costs
more than an unnecessary retention conversation, a lower threshold is defensible:

| Threshold | Leavers caught | Recall | Precision | False alarms |
|---|---|---|---|---|
| 0.30 | 26 / 37 | 0.703 | 0.149 | 149 |
| **0.40** | **26 / 37** | **0.703** | **0.177** | **121** |
| 0.50 *(default)* | 22 / 37 | 0.595 | 0.183 | 98 |
| 0.60 | 15 / 37 | 0.405 | 0.205 | 58 |
| 0.70 | 12 / 37 | 0.324 | 0.245 | 37 |

**0.40 is recommended** — it catches four more leavers than the default for 23 extra
false alarms, a favourable trade given the asymmetric costs.

---

## Risk Scoring

Each employee receives a predicted probability and a risk band, exported to
[`employee_risk_scores.csv`](04_Python/employee_risk_scores.csv) for the Power BI
watchlist page. The bands were then validated against what actually happened:

| Risk band | Employees | Actually left | Actual attrition rate |
|---|---|---|---|
| Low (p < 0.30) | 175 | 11 | 6.29% |
| Medium (0.30–0.60) | 102 | 11 | 10.78% |
| High (p > 0.60) | 73 | 15 | **20.55%** |

<p align="center">
  <img src="04_Python/figures/12_risk_distribution.png" width="700" alt="Risk distribution">
</p>

Actual attrition rises monotonically across the bands — a **3.3× separation**. This is
the model's real contribution: it does not say who *will* leave, but it says where to
look first.

---

## Recommendations

### Act on these

1. **Audit pay against department medians.** The strongest driver in the data and the
   most readily corrected. 169 employees currently sit below their department mean.
2. **Restructure first-year onboarding.** All tenure risk sits in year one. Introduce
   structured 30/60/90-day check-ins.
3. **Build a response protocol for satisfaction scores of 1–2.** 82 employees are in
   this group, leaving at 19.51% against 7.84% for everyone else.

### Do *not* act on these

4. **No department-specific intervention.** The IT-vs-Operations gap is not significant
   (p = 0.399); acting on it would allocate budget against noise.
5. **No overtime-reduction programme on retention grounds.** No significant association
   (p = 0.619). There may be other good reasons to manage overtime — retention is not
   one evidenced here.

### Investigate further

6. **The promotion finding.** Check whether promotions are accompanied by commensurate
   pay adjustments.
7. **Collect exit-interview and manager-quality data.** The largest gap in this analysis.

---

## Limitations

- **37 positive cases.** Every metric carries wide fold-to-fold variance. Null results
  above indicate limited statistical power, not proven absence of effect.
- **Cross-sectional data.** No dates — this identifies association, not causation, and
  cannot indicate *when* someone will leave.
- **Multicollinearity** among age, salary, experience and tenure destabilises individual
  coefficient estimates.
- **Modest performance.** ROC-AUC 0.675 supports prioritisation, not individual
  decisions. This model should not be used to make decisions about a specific employee.
- **Missing dimensions.** No exit interviews, manager ratings, commute data, or external
  salary benchmarks — often where the real explanation sits.
- **Single organisation.** Findings may not generalise; the absent overtime effect in
  particular runs contrary to the wider literature.

---

## Reproducing This Analysis

```bash
git clone https://github.com/se1vapriya/DATA-ANALYTICS-TEAM-4.git
cd DATA-ANALYTICS-TEAM-4

pip install pandas numpy matplotlib seaborn scipy scikit-learn jupyter

cd 04_Python
jupyter notebook 01_EDA.ipynb     # run first — writes hr_features.csv
jupyter notebook 02_Model.ipynb
```

**SQL layer** — run [`02_SQL/hr_attrition_mysql.sql`](02_SQL/hr_attrition_mysql.sql) in
MySQL 8.0 (window functions require 8.0+), adjusting the `LOAD DATA` paths to your CSV
location. If `secure_file_priv` blocks the load, start the client with
`mysql --local-infile=1` or use Workbench's Table Data Import Wizard.

**Excel workbook** — open
[`01_Excel/HR_Attrition_Analysis.xlsx`](01_Excel/HR_Attrition_Analysis.xlsx). All values
are live formulas driven from the Cleaned Data sheet; edit the data and every KPI,
pivot and chart recalculates.

---

<p align="center">
  <sub>Final Project — Data Analytics · Department of Electronics and Communication Engineering</sub>
</p>
