# Employee Attrition & Workforce Analytics — Project Roadmap

**Business question:** Which employees are likely to leave, and why?
**Tools:** Excel → SQL → Power BI → Python → Machine Learning
**Final submission:** Excel workbook, SQL script, Power BI dashboard, Python notebook, trained model, written report, viva slide deck.

---

## Phase 0 — Data setup (Day 1)

Before anything, lock the dataset schema. Expected columns:

| Column | Type | Notes |
|---|---|---|
| EmployeeID | ID | unique key |
| Age | numeric | |
| Gender | category | |
| Department | category | Sales / R&D / HR etc. |
| JobRole | category | |
| MonthlyIncome / Salary | numeric | key driver |
| TotalExperience | numeric | years |
| YearsAtCompany | numeric | |
| YearsSinceLastPromotion | numeric | key driver |
| JobSatisfaction | 1–4 scale | key driver |
| WorkLifeBalance | 1–4 scale | |
| OverTime | Yes/No | key driver |
| PerformanceRating | 1–4 | |
| DistanceFromHome | numeric | |
| **Attrition** | Yes/No | **target variable** |

**Checklist:** row count, duplicate EmployeeIDs, missing values per column, class balance of Attrition (typically ~16% Yes — this imbalance matters later).

---

## Phase 1 — Excel (HR summary layer)

Goal: prove you can profile the workforce without code.

1. **Clean:** remove duplicates, trim text, fix inconsistent category spellings, handle blanks, convert types.
2. **Derived columns:** Age Band (<25, 25–34, 35–44, 45+), Salary Band, Tenure Band, Promotion Gap flag (>3 yrs), Attrition Flag (1/0).
3. **KPI block:** Total Employees · Attrition Count · **Attrition Rate %** · Avg Salary · Avg Tenure · Avg Job Satisfaction · % Overtime.
4. **Pivot tables (build all six):**
   - Attrition rate by Department
   - Attrition rate by Salary Band
   - Attrition rate by Job Satisfaction score
   - Attrition rate by Overtime (Yes vs No)
   - Attrition rate by Years Since Last Promotion
   - Attrition rate by Age Band
5. **Charts:** clustered bar for department comparison, line for tenure vs attrition, 100% stacked for overtime split.
6. Conditional formatting to highlight the high-risk segments.

**Deliverable:** `HR_Analysis.xlsx` — tabs: Raw Data · Cleaned Data · KPI Dashboard · Pivots · Charts.

---

## Phase 2 — SQL (query layer)

Load the cleaned data into a table `employees`. Write and document these queries:

1. **Overall attrition rate** — `COUNT` + `CASE WHEN` percentage.
2. **Department-wise attrition** — `GROUP BY Department`, `HAVING` attrition rate above company average.
3. **Salary vs attrition** — average salary of leavers vs stayers per department.
4. **Experience analysis** — attrition by tenure bucket using `CASE WHEN` bands.
5. **Promotion analysis** — attrition rate where `YearsSinceLastPromotion > 3`.
6. **Window functions** — `RANK()` departments by attrition rate; `AVG() OVER (PARTITION BY Department)` to compare each employee's salary against their department mean.
7. **High-risk cohort** — employees with overtime = Yes AND satisfaction ≤ 2 AND no promotion in 3+ years.

**Deliverable:** `attrition_queries.sql` with each query commented + result screenshot.

---

## Phase 3 — Power BI (HR dashboard)

*Note: I can prepare the cleaned data model, the full DAX measure list, and a page-by-page build guide. The `.pbix` itself you assemble in Power BI Desktop — takes about an hour with the guide.*

**Measures (DAX):** Total Employees, Attrition Count, Attrition Rate %, Avg Salary, Avg Tenure, Overtime %, Attrition Rate by selected slicer.

**Page 1 — Executive HR Overview:** KPI cards row · attrition by department (bar) · attrition trend by tenure (line) · gender & age donut · slicers (Department, Job Role, Gender).

**Page 2 — Attrition Drivers:** overtime vs attrition · satisfaction vs attrition · promotion gap vs attrition · salary distribution (histogram/box).

**Page 3 — Risk Watchlist:** table of predicted high-risk employees (from Phase 5) with risk score, conditional-formatted.

**Deliverable:** `HR_Attrition_Dashboard.pbix` + screenshots for the report.

---

## Phase 4 — Python EDA & feature engineering

Notebook structure:

1. Import, load, `.info()` / `.describe()`, missing-value map.
2. **Univariate:** distributions of salary, age, tenure, satisfaction.
3. **Bivariate vs Attrition:** countplots for every categorical, boxplots for every numeric. This is where the "why" comes from.
4. **Correlation heatmap** on numeric features.
5. **Statistical tests:** chi-square for categorical vs attrition, t-test for salary of leavers vs stayers — gives you defensible claims, not just visuals.
6. **Feature engineering:** SalaryPerYearExperience, PromotionGapFlag, TenureRatio (YearsAtCompany / TotalExperience), IncomeBand, satisfaction composite.
7. **Encoding & scaling:** one-hot for nominal, ordinal mapping for 1–4 scales, StandardScaler on numerics.

**Deliverable:** `01_EDA.ipynb` with 10–12 labelled plots and a written insight under each.

---

## Phase 5 — Machine learning (attrition prediction)

1. **Split:** train/test 80/20, **stratified** on Attrition.
2. **Handle imbalance:** `class_weight='balanced'` or SMOTE on training set only. Explain this choice in the report — examiners ask.
3. **Baseline model:** Logistic Regression (required by the brief).
4. **Comparison models:** Decision Tree, Random Forest — shows range and gives feature importance.
5. **Evaluation:** confusion matrix, **precision / recall / F1**, ROC-AUC curve. Emphasise **recall on the "Leave" class** — missing a leaver costs more than a false alarm. Do not report accuracy alone; with 16% churn a do-nothing model scores 84%.
6. **Interpretation:** logistic regression coefficients → odds ratios ("overtime employees are 2.4× more likely to leave"); Random Forest feature importance chart.
7. **Scoring:** attach predicted probability to every employee, bucket into High / Medium / Low risk, export CSV → feeds Power BI Page 3.

**Deliverable:** `02_Model.ipynb`, `attrition_model.pkl`, `employee_risk_scores.csv`.

---

## Phase 6 — Report & presentation

**Report (Word/PDF, ~15–20 pages):**
Title · Abstract · Introduction & problem statement · Literature/background · Dataset description · Methodology (per tool) · Excel analysis · SQL analysis · Power BI dashboard · Python EDA · Model building & evaluation · Results & business insights · Recommendations to HR · Limitations · Conclusion · References · Appendix (code).

**Slide deck (~12–15 slides):**
Problem → Data → Approach diagram → Excel KPIs → SQL findings → Dashboard screenshots → Top attrition drivers → Model results (confusion matrix + ROC) → Risk watchlist → HR recommendations → Conclusion.

**Recommendations section is what earns marks.** Tie each finding to an action, e.g. "Overtime employees churn at 3× the base rate → cap overtime in Sales and audit workload distribution."

---

## Suggested schedule

| Day | Work |
|---|---|
| 1 | Data validation + Excel cleaning |
| 2 | Excel pivots, KPIs, charts |
| 3 | SQL queries |
| 4–5 | Power BI dashboard |
| 6 | Python EDA |
| 7 | Feature engineering + models |
| 8 | Evaluation + risk scoring |
| 9 | Report writing |
| 10 | Slide deck + rehearsal |

---

## Viva questions to prepare

- Why logistic regression for this problem?
- Why is accuracy misleading here?
- How did you handle class imbalance?
- What does an odds ratio of 2.4 for overtime mean in plain HR terms?
- Which single intervention would you recommend first, and why?
- What are the limitations of your model?
