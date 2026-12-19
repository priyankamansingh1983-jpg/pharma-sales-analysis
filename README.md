# Pharma Sales Analysis: Multi-Territory Dashboard (PostgreSQL + Power BI)

An end-to-end sales analytics project. A raw pharmacy sales dataset from Kaggle is cleaned and modelled in **PostgreSQL**, then turned into a **multi-territory performance dashboard in Power BI** covering revenue, units, territory and sales-rep performance, and target attainment.

> **Disclaimer:** This is a portfolio project built on a public Kaggle dataset. It is **not** real Novartis data and is not affiliated with Novartis. The raw data contains only daily unit sales per drug class (ATC codes). **Territories, sales reps, unit price and targets are simulated** to practise building a sales-force style dashboard (see [Assumptions](#assumptions-and-simulated-fields)).

---

## Dashboard

![Dashboard](docs/screenshots/dashboard.png)

**KPIs on the dashboard**
- Total revenue: **6.38M** | Total units (prescriptions): **127.6K**
- Revenue by territory: North - Delhi NCR (1.90M), South - Hyderabad & Bengaluru (1.82M), West - Mumbai & Pune (1.75M), East - Kolkata (0.92M)
- Revenue by weekday, monthly trend (2014 to 2019), target vs actual by territory, and a sales-rep table, with slicers for territory and year

---

## Business questions answered

1. How much revenue and volume did we generate, and how has it trended year over year and month over month?
2. Which territory and which sales rep perform best?
3. Are territories meeting their targets?
4. Which drug classes and therapeutic areas drive revenue in each territory?
5. Are there seasonal or weekday patterns?

---

## Tech stack

| Layer | Tool |
|---|---|
| Database / transformation | PostgreSQL (CTEs, window functions, `LATERAL` unpivot) |
| Visualisation | Power BI Desktop |
| Version control | Git / GitHub |

---

## Data

- **Source:** Kaggle, *Pharma Sales Data* (daily, weekly, monthly and hourly CSVs, 2014 to 2019)
- **Drug classes (ATC codes):** M01AB, M01AE, N02BA, N02BE, N05B, N05C, R03, R06
- **Grain:** one row per day, with units sold for each of the 8 drug classes

| ATC code | Drug class | Therapeutic area |
|---|---|---|
| M01AB | Anti-inflammatory, acetic acid derivatives | Musculoskeletal |
| M01AE | Anti-inflammatory, propionic acid derivatives | Musculoskeletal |
| N02BA | Analgesics, salicylic acid derivatives | Pain / Nervous system |
| N02BE | Analgesics, anilides (paracetamol) | Pain / Nervous system |
| N05B | Psycholeptics, anxiolytics | Nervous system |
| N05C | Psycholeptics, hypnotics & sedatives | Nervous system |
| R03 | Drugs for obstructive airway diseases | Respiratory |
| R06 | Antihistamines for systemic use | Respiratory / Allergy |

The dashboard is built on the **daily** file. The weekly, monthly and hourly files are included for reference and can be used to cross-check aggregates.

---

## Pipeline

```
salesdaily.csv ──► stg_sales_daily ──► pharma_sales_clean ──► Power BI dashboard
   (raw, TEXT)      (01_create_staging)   (02_clean_transform)
                                        └─► pharma_sales_long + dim_drug ──► product analysis
                                             (03_sales_long)
                                        └─► 04_analysis_queries (insights)
```

### Key SQL techniques
- Staging-table pattern with all-TEXT columns, then typed and cleaned downstream
- Safe casting with `NULLIF` / `COALESCE` to handle blank cells
- `CASE` logic to derive territory and sales rep
- `CROSS JOIN LATERAL (VALUES ...)` to unpivot 8 drug columns into a long table
- Window functions: `LAG` (MoM and YoY growth), `RANK() OVER (PARTITION BY ...)` (top drugs per territory), moving averages, share of total
- Built-in data-quality checks (row counts, NULL and duplicate dates, long vs clean reconciliation)

---

## Repository structure

```
pharma-sales-analysis/
├── README.md
├── .gitignore
├── data/
│   └── raw/                      # salesdaily / weekly / monthly / hourly CSVs
├── sql/
│   ├── 01_create_staging.sql     # staging table + CSV import
│   ├── 02_clean_transform.sql    # pharma_sales_clean (feeds Power BI) + QA checks
│   ├── 03_sales_long.sql         # dim_drug + pharma_sales_long (drug level)
│   └── 04_analysis_queries.sql   # 14 business queries
├── powerbi/
│   └── Novartis_PowerBI_project.pbix
└── docs/
    └── screenshots/
        └── dashboard.png
```

---

## How to reproduce

1. Create a PostgreSQL database, e.g. `pharma_sales`.
2. Run `sql/01_create_staging.sql`, then load the CSV from the repo root:
   ```sql
   \copy stg_sales_daily FROM 'data/raw/salesdaily.csv' CSV HEADER
   ```
3. Run `sql/02_clean_transform.sql`, then `sql/03_sales_long.sql`.
4. Run any query from `sql/04_analysis_queries.sql`.
5. Open `powerbi/Novartis_PowerBI_project.pbix` in Power BI Desktop. If prompted, point the PostgreSQL connection (`public.pharma_sales_clean`) to your server and refresh.

---

## Assumptions and simulated fields

| Field | How it is created |
|---|---|
| `territory` | Simulated from weekday: Mon/Tue = South, Wed/Thu = West, Fri/Sat = North, Sun = East |
| `sales_rep` | One fictional rep per territory |
| `revenue` | Units sold x flat assumed price of 50 per unit |
| `daily_target` | Flat 2,500 per day |
| Realistic target | Target used on the dashboard's "target vs revenue" chart |

---

## Limitations and notes

- Because territory is derived from the weekday, **East (Sunday only) covers one weekday while the other territories cover two**, so its total is roughly half. Compare territories on revenue per selling day (query Q6) for a like-for-like view.
- The flat target of 2,500 is below average daily revenue, so most days exceed it (query Q8). That is why a separate, more realistic target is used for attainment.
- Revenue is units x a flat price, so revenue trends mirror unit trends. A per-drug price table would add real product-mix insight.
- The data ends partway through 2019, so the final period on the trend line is incomplete and shows a drop.

---

## Possible next steps
- Add a price-per-drug lookup for true product-mix revenue
- Use the weekly and monthly files to validate aggregates
- Add a forecasting page (e.g. ARIMA or Prophet) and drill-through by drug class

---

## Author
**Your Name** | [LinkedIn](https://www.linkedin.com/) | [GitHub](https://github.com/)
