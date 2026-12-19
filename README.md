# Customer Retention & Loyalty Analysis

Analysis of 3,900 customer transactions for a US-based D2C fashion brand selling clothing, accessories, footwear, and outerwear online.

## Business Problem

The brand has grown steadily but lacked a structured way to evaluate customer quality beyond top-line sales. The core question is whether repeat purchases are driven by genuine brand loyalty or by continuous promotional discounting.

## Dataset

- **Source:** IIT Guwahati Consulting & Analytics Club
- **Size:** 3,900 customers, 18 original columns (`data/raw_dataset.csv`)
- **Constraints:** No native loyalty score, churn label, or timestamps; behavioral metrics were constructed from purchase frequency, historical purchase counts, spend, discount usage, and review ratings.

## Methodology

1. **Data Preparation & Feature Engineering (`scripts/phase1_data_prep_and_features.ipynb`)**
   - Imputed 37 missing `Review Rating` values using the median (`3.8`).
   - Dropped `Promo Code Used` after confirming it was 100% redundant with `Discount Applied`.
   - Engineered 7 features: `frequency_score`, `promo_dependency_score`, `value_score`, `loyalty_score` (commitment-based) vs. `loyalty_score_2` (organic loyalty, primary metric), `satisfaction_flag`, `value_tier`, and `loyalty_tier`.
2. **SQL Segmentation & Margin Analysis (`sql/phase2_retention_analysis.sql`)**
   - Segmented customers by loyalty tier, gender, category, season, state, age group, payment method, and satisfaction.
   - Isolated organic-demand markets and quantified recoverable margin from reducing unnecessary discounts.
3. **Dashboard & Reporting (`docs/`)**
   - Power BI dashboard (`Retention_Dashboard.pbix`), Phase 4 report, and executive summary.

## Customer Segmentation & Key Findings

| Segment | Profile | Why It Matters | Recommended Response |
| :--- | :--- | :--- | :--- |
| **Organic Female Buyers** | `0.00` promo dependency ($75,191 revenue) | Every female customer buys without discounts; discounting here is pure margin loss. | Keep excluded from blanket promo campaigns. |
| **High-Loyalty Males** | `0.76+` loyalty, `0.28` promo dependency (~$25,140 revenue) | Buy organically 72% of the time; discounts are habit-forming rather than necessary. | Gradually sunset promo codes to protect margin. |
| **Low-Loyalty Males** | `0.86–0.91` promo dependency | Heavily reliant on discounts; abrupt removal risks immediate churn. | Retain targeted incentives while testing value-add offers. |
| **Dissatisfied Buyers** | 58% of base (2,266 customers, rating `< 4.0`) | Discounts may be masking product/experience dissatisfaction rather than building loyalty. | Address root causes of low ratings instead of relying on promos. |
| **Organic Growth States** | Alaska ($67.60 avg spend, `0.40` promo), Arizona ($66.55 avg spend, `0.34` promo) | Above-average spend with below-average promo dependency (national avg: `0.43`). | Prioritize acquisition spend in Clothing and Accessories. |

- **Subscription vs. Value:** Subscription rate is ~27% across all value tiers, confirming that subscription status does not predict customer value.

## Business Recommendations & Financial Impact

1. **Protect Female Margin**
   - *Target:* All female customers ($75,191 revenue base).
   - *Why:* 0% promo dependency means discounts do not drive incremental volume here.
   - *Objective:* Prevent unnecessary margin erosion going forward.
2. **Gradual Promo Sunset for High-Loyalty Males**
   - *Target:* High-loyalty male segment (~$25,140 revenue, 28% promo dependency).
   - *Why:* They already purchase organically 72% of the time.
   - *Financial Impact:* Recoverable margin is estimated at **~$1,056 per transaction cycle** (`$25,140 × 28% × 15%`), or **~$13,728 annualized** for fortnightly buyers, without risking core retention.
3. **Focus Expansion on Organic-Demand States**
   - *Target:* Alaska, Arizona, and Montana (96 customers, `0.38` promo dependency).
   - *Why:* These markets demonstrate genuine brand pull rather than discount-driven volume.
   - *Objective:* Improve customer acquisition efficiency.

## Repository Structure

```text
Customer_Retention_Project_GitHub_Final/
├── data/
│   ├── raw_dataset.csv
│   └── cleaned_dataset.csv
├── docs/
│   ├── Executive_Summary.pdf
│   ├── Phase_4_Report.pdf
│   └── Retention_Dashboard.pbix
├── scripts/
│   └── phase1_data_prep_and_features.ipynb
├── sql/
│   └── phase2_retention_analysis.sql
├── .gitignore
├── LICENSE
├── README.md
└── requirements.txt
```

## Setup

1. Install Python dependencies:
   ```bash
   pip install -r requirements.txt
   ```
2. Run `scripts/phase1_data_prep_and_features.ipynb` in Jupyter to reproduce data cleaning and feature engineering.
3. Load `data/cleaned_dataset.csv` into your SQL environment and execute `sql/phase2_retention_analysis.sql`.
