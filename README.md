# Retail Sales Analytics

An end-to-end data analytics portfolio project that uses **SQL Server, Python, and Power BI** to answer eight retail business questions. It covers **12,575 distinct transactions** from January 1, 2022 through January 18, 2025 and delivers a three-page interactive dashboard.

[SQL Server analysis](src/analysis/Retail_Sales_Analysis.sql) · [Management summary](reports/management_summary.md) · [Power BI project](powerbi/RetailSales.pbip) · [Portfolio walkthrough](reports/portfolio.md)

## Dashboard

![Power BI Sales Overview showing KPI cards, monthly revenue, and a category contribution waterfall](assets/dashboard_previews/sales-overview.png)

| Page | What you can explore |
| --- | --- |
| Sales Overview | Recorded revenue, distinct transactions, average order value (AOV), spend completeness, monthly trends, and category contributions. |
| [Categories and Items](assets/dashboard_previews/categories-and-items.png) | Drill through from a selected month, rank category changes, and compare item-level revenue and units. |
| [Sales Channels and Customers](assets/dashboard_previews/sales-channels-and-customers.png) | Switch the channel matrix between revenue, transactions, and AOV. Explore purchase frequency and AOV in the customer scatter plot and review the discount-status mix. |

## Business findings

- **More transactions with recorded spend explained most of December's growth.** Recorded revenue rose 4,390.50 (+9.96%) from November to December 2024. The count component accounted for 3,356.49 of the increase. Milk Products contributed the largest category gain (+2,792.00). [Monthly and category analysis](reports/management_summary.md)
- **The matched January window moved in the opposite direction.** Revenue fell 961.00 (−3.63%) for January 1–18, 2025 versus December 1–18, 2024. Spend-bearing transactions rose from 197 to 202, while AOV fell from 134.57 to 126.48. [Matched-period evidence](analysis/results/analytical/q1.json)
- **Transaction frequency contributed more than AOV for the top three spenders.** The leading customer, `CUST_24`, recorded 68,452.00 across 543 transactions, including 519 with recorded spend. The customer ranked first by recorded revenue and ninth by AOV. [Customer rankings and decomposition](analysis/results/analytical/q7.json)
- **Discount reporting has a data coverage gap.** Discount status was Unknown for 4,199 transactions (33.39%). Differences in units and AOV are descriptive comparisons by category and channel. Evaluating promotion effectiveness would require information on discount assignment and amounts. [Discount analysis and recommended actions](reports/insights.md)

Total recorded revenue was **1,552,071.00** in the source's unspecified units. AOV was **129.65**, based on the **11,971** transactions with recorded spend. A recorded zero counts toward AOV, while missing spend does not. January 2025 is a partial month. [KPI definitions](docs/kpis.md) · [Independent baseline checks](tests/analysis/verification.json)

## SQL Server analysis

The [portfolio SQL script](src/analysis/Retail_Sales_Analysis.sql) contains eight independently executable T-SQL blocks. Each begins with the original business question in English.

| Question | Analysis |
| --- | --- |
| Q1 | Largest monthly revenue movements and the contribution of transaction frequency and AOV |
| Q2 | Category contributions and movements against the overall trend |
| Q3 | Item and channel drivers within the leading category, including top-three concentration |
| Q4 | AOV changes attributable to units per transaction and weighted unit price, using complete cases |
| Q5 | Online versus in-store revenue, transaction counts, and AOV overall and by category |
| Q6 | Gaps between item rankings by units and revenue within each category |
| Q7 | Customer rankings and the contribution of purchase frequency versus spend per visit |
| Q8 | Quantity and AOV comparisons by recorded discount status within category and channel |

Each block was tested in a fresh SQL Server Express session. All **11,407** compared business values matched the original SQL implementation exactly, including ranks, `NULL`s, and decomposition results. The [analytical evidence index](analysis/results/analytical/evidence-crosswalk.md) describes the method and links to the saved results for all eight questions.

## Run locally

1. **Prepare the data.** With an authorized copy of the original `clean_dataset.csv` in the project root, run `python -B src/modeling/build_model.py` to produce the modeled CSVs in `data/processed/`. The builder checks the source hash. [Data model](docs/model.md) · [Reproduction guide](docs/reproduction.md)
2. **Run the SQL in SSMS.** Import `fact_sales.csv`, `dim_product.csv`, and `dim_date.csv` into one SQL Server database as `dbo.fact_sales`, `dbo.dim_product`, and `dbo.dim_date`. Keep the original headers and import blank amounts and quantities as SQL `NULL`. Open the portfolio script, select any complete question block, and execute it. [Expected input types](src/analysis/Retail_Sales_Analysis.sql)
3. **Open the report in Power BI Desktop.** Keep the report and semantic model folders next to `RetailSales.pbip`. Set the Power Query parameter `RetailDataRoot` to the absolute path of your `data/processed/` directory, then apply changes and refresh. Power BI uses the modeled CSVs as its import source. [Power BI setup](docs/reproduction.md#power-bi-desktop) · [Desktop validation](docs/powerbi_validation.md)

The [repository's ignore rules](.gitignore) exclude the source and processed CSVs, local Power BI caches, and PBIX exports by default. The screenshots, SQL, and written findings can be reviewed without the CSVs. Anyone who wants to refresh the report or reproduce results needs an authorized copy of the data.

## More project material

- [Detailed insights and prioritized recommendations](reports/insights.md)
- [Data quality assessment](docs/data_quality.md) and [dimensional model](docs/model.md)
- [Project deliverables and verification evidence](docs/deliverables.md)
