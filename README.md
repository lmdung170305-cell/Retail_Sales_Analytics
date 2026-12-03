
# Retail Sales Analytics

An end-to-end data analytics portfolio project using **SQL Server, Python, and Power BI** to investigate retail sales performance, identify revenue drivers, evaluate customer purchasing behavior, and deliver actionable business recommendations.

The project covers **12,575 distinct transactions** from January 1, 2022, to January 18, 2025, addressing eight business questions and delivering a three-page interactive Power BI dashboard.

[SQL Analysis](Retail_Sales_Analysis.sql) | [Power BI Dashboard](RetailSales.pbix) | [Business Analysis Report](Retail_Sales_Analysis.pdf)

## 1. Project Objectives

- Analyze revenue trends and identify significant monthly fluctuations.
- Determine whether revenue changes are driven by transaction volume or average order value (AOV).
- Evaluate product category and item-level sales performance.
- Compare online and in-store sales performance.
- Investigate customer purchasing frequency and spending behavior.
- Examine purchasing patterns across recorded discount statuses.
- Translate analytical findings into actionable business recommendations.

## 2. Tools and Technologies

| Tool | Purpose |
| --- | --- |
| Python | Data preparation, quality assessment, and dimensional modeling |
| SQL Server | Business analysis, data aggregation, ranking, and analytical decomposition |
| Power BI | Data modeling, DAX measures, interactive dashboards, and visualization |
| GitHub | Project documentation and portfolio presentation |

## 3. Dataset Overview

| Metric | Value |
| --- | ---: |
| Analysis Period | Jan 2022 – Jan 2025 |
| Distinct Transactions | 12,575 |
| Transactions with Recorded Spend | 11,971 |
| Total Recorded Revenue | 1,552,071.00 |
| Average Order Value (AOV) | 129.65 |
| Business Questions | 8 |
| Interactive Dashboard Pages | 3 |

**Data considerations:**

- Revenue is presented in the source dataset's unspecified monetary units.
- AOV is calculated using transactions with recorded spend.
- Recorded zero values are included in AOV calculations, while missing spend values are excluded.
- January 2025 represents a partial month and is evaluated using comparable calendar-day windows where appropriate.

## 4. Power BI Dashboard

The interactive dashboard consists of three pages designed to support revenue monitoring, product performance analysis, and customer and sales channel evaluation.

### 4.1. Sales Overview

<p align="center">
  <img src="dashboard_previews/sales-overview.png" alt="Retail Sales Overview Dashboard" width="750">
</p>

The Sales Overview page provides a high-level view of overall business performance, including:

- Total recorded revenue, distinct transactions, and average order value.
- Monthly revenue trends and performance fluctuations.
- Transaction spend completeness.
- Revenue contributions across product categories.
- Category-level contributions to revenue changes.

### 4.2. Categories and Items

<p align="center">
  <img src="dashboard_previews/categories-and-items.png" alt="Categories and Items Dashboard" width="750">
</p>

This page supports detailed product performance analysis through:

- Category-level revenue comparisons.
- Category contributions to monthly revenue movements.
- Item-level revenue and units sold.
- Product performance rankings.
- Drill-through analysis from selected months.

### 4.3. Sales Channels and Customers

<p align="center">
  <img src="dashboard_previews/sales-channels-and-customers.png" alt="Sales Channels and Customers Dashboard" width="750">
</p>

This page focuses on sales channels and customer purchasing behavior, including:

- Online versus in-store sales performance.
- Dynamic comparisons of revenue, transaction counts, and AOV.
- Customer purchase frequency and spending behavior.
- Customer-level performance comparisons.
- Recorded discount status distribution.

<details>
<summary><b>Additional Dashboard Previews — January Analysis</b></summary>

### Sales Overview — January 2025

<p align="center">
  <img src="dashboard_previews/sales-overview-january.png" alt="January 2025 Sales Overview" width="750">
</p>

### Categories and Items — January 2025

<p align="center">
  <img src="dashboard_previews/categories-and-items-january.png" alt="January 2025 Categories and Items Analysis" width="750">
</p>

</details>

The complete interactive dashboard is available in the [Power BI file](RetailSales.pbix).

## 5. SQL Business Analysis

The [SQL analysis script](Retail_Sales_Analysis.sql) contains eight independently executable T-SQL query blocks, each addressing a specific business question.

| Question | Analytical Focus |
| --- | --- |
| Q1 | Identify the largest monthly revenue movements and determine the contributions of transaction volume and AOV. |
| Q2 | Evaluate category contributions to revenue changes and identify categories moving against the overall trend. |
| Q3 | Identify item-level and sales channel drivers within the leading category, including top-three concentration. |
| Q4 | Decompose AOV changes into units per transaction and weighted unit price using complete cases. |
| Q5 | Compare online and in-store revenue, transaction counts, and AOV overall and by category. |
| Q6 | Identify differences between item rankings based on units sold and revenue within each category. |
| Q7 | Rank customers and determine the contributions of purchase frequency and spending per visit. |
| Q8 | Compare quantity and AOV across recorded discount statuses within product categories and sales channels. |

### SQL Techniques

- Common Table Expressions (CTEs)
- Window functions
- Conditional aggregation
- Ranking and partitioning
- Period-over-period comparisons
- Revenue and AOV decomposition
- Matched-period analysis
- NULL-aware calculations

### Analytical Validation

Each query block was tested independently in SQL Server Express.

All **11,407 compared business values** matched the original SQL implementation exactly, including rankings, NULL values, and decomposition results.

## 6. Key Business Findings

### Revenue Growth Was Primarily Volume-Driven

Recorded revenue increased by **4,390.50 (+9.96%)** from November to December 2024.

The transaction count component contributed **3,356.49** to the overall increase, indicating that growth was primarily driven by a higher number of transactions with recorded spend.

Milk Products generated the largest category-level revenue increase, contributing **2,792.00**.

### January Performance Revealed Declining Average Order Value

During the matched January 1–18, 2025 period, recorded revenue decreased by **961.00 (−3.63%)** compared with December 1–18, 2024.

Although transactions with recorded spend increased from **197 to 202**, AOV declined from **134.57 to 126.48**.

This indicates that the decline in transaction value outweighed the increase in transaction volume.

### Purchase Frequency Was a Key Driver of Customer Revenue

Purchase frequency contributed more than AOV to the revenue performance of the three highest-spending customers.

The leading customer, **CUST_24**, generated **68,452.00** in recorded revenue across 543 transactions, including 519 transactions with recorded spend.

The customer ranked first by recorded revenue but ninth by AOV, highlighting the importance of repeat purchasing behavior.

### Discount Reporting Revealed a Data Coverage Gap

Discount status was classified as Unknown for **4,199 transactions (33.39%)**.

This limitation reduces confidence in evaluating promotional effectiveness. Observed differences in purchasing behavior should therefore be interpreted as descriptive comparisons rather than causal evidence.

Additional information about discount assignment and discount amounts would be necessary to assess promotion effectiveness reliably.

## 7. Business Recommendations

| Business Area | Recommended Action |
| --- | --- |
| Revenue Performance | Monitor transaction volume and AOV separately to identify the underlying drivers of revenue changes. |
| Product Strategy | Prioritize investigation of high-contribution categories and items while monitoring underperforming products. |
| Customer Retention | Develop and test retention initiatives focused on repeat purchasing behavior and high-value customers. |
| Sales Channels | Evaluate channel-specific performance to identify opportunities for improving customer experience and sales efficiency. |
| Promotion Management | Improve discount data completeness before drawing conclusions about promotional effectiveness. |
| Performance Monitoring | Use matched-period comparisons when evaluating incomplete months to avoid misleading conclusions. |

Further analysis, supporting evidence, and business recommendations are presented in the [Business Analysis Report](Retail_Sales_Analysis.pdf).

## 8. Repository Structure

```text
Retail_Sales_Analytics/
├── Data/                                        # Raw and dimensional modeling CSV files
│   ├── Retail_Sales.csv                         # Cleaned/integrated sales dataset
│   ├── dim_channel.csv                          # Sales channel dimension table
│   ├── dim_customer.csv                         # Customer dimension table
│   ├── dim_date.csv                             # Date dimension table
│   ├── dim_product.csv                          # Product dimension table
│   └── fact_sales.csv                           # Sales transaction fact table
├── dashboard_previews/                          # Dashboard screenshots used in this README
│   ├── sales-overview.png                       # Overall sales performance view
│   ├── categories-and-items.png                 # Product category & item breakdown
│   ├── sales-channels-and-customers.png         # Sales channel & customer analysis
│   ├── sales-overview-january.png               # Sales overview (filtered for January)
│   └── categories-and-items-january.png         # Category & item view (filtered for January)
├── README.md                                    # Project documentation and key insights
├── Retail Sales.csv                             # Original raw sales dataset
├── RetailSales.pbix                             # Interactive Power BI report
├── Retail_Sales_Analysis.pdf                    # Executive summary & presentation report
└── Retail_Sales_Analysis.sql                    # SQL queries for data exploration & KPIs
```

## 9. How to Explore the Project

### Power BI Dashboard

1. Download the [RetailSales.pbix](RetailSales.pbix) file.
2. Open it using Microsoft Power BI Desktop.
3. Explore the dashboard pages, filters, and interactive visualizations.

Refreshing the report requires access to the original modeled data and may require updating the local data source paths.

### SQL Analysis

1. Download the [Retail_Sales_Analysis.sql](Retail_Sales_Analysis.sql) file.
2. Open it in SQL Server Management Studio (SSMS).
3. Review the eight business questions and their corresponding SQL queries.

To reproduce the analytical results, the following modeled tables must be available in the SQL Server database:

- `dbo.fact_sales`
- `dbo.dim_product`
- `dbo.dim_date`

Each complete question block can be executed independently once the required data has been prepared and imported.

### Business Analysis Report

Download the [Retail_Sales_Analysis.pdf](Retail_Sales_Analysis.pdf) file to review the project's analytical findings and business recommendations.

**Note:** The original dataset, processed datasets, and intermediate development files are not included in this repository. This repository is intended primarily to showcase the analytical methodology, SQL implementation, dashboard, and business findings.

## 10. Skills Demonstrated

- Data Cleaning and Quality Assessment
- Dimensional Data Modeling
- Advanced SQL and Business Analysis
- Exploratory Data Analysis
- KPI Development
- Revenue Driver Decomposition
- Product and Customer Analytics
- Power BI and DAX
- Dashboard Design and Data Storytelling
- Business Insight Communication

---

This project demonstrates an end-to-end approach to retail data analytics, combining data preparation, analytical rigor, interactive visualization, and business-oriented decision support.
