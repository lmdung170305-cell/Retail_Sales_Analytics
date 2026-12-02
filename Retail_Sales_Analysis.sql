-- Retail Sales Analysis | SQL Server
-- Import data/processed/fact_sales.csv, dim_product.csv and dim_date.csv as
-- dbo.fact_sales, dbo.dim_product and dbo.dim_date, retaining the CSV headers.
-- Use date for [Date], int for [Quantity], and decimal(16,4) for amounts.
-- Import blank amounts and quantities as NULL. Use one row per Transaction ID,
-- one row per Product Key in dim_product, and one row per Date in dim_date.
-- Select any full question block and execute it in the database with those tables.

-- Q1. Which month saw the sharpest revenue increase or decrease?
-- Was the change driven by transaction volume or average order value?

-- Use matching calendar days when the last month is incomplete.
-- January 1-18, 2025 is compared with December 1-18, 2024.
WITH month_dates AS (
    SELECT DATEFROMPARTS(YEAR([Date]), MONTH([Date]), 1) AS month_start,
           MIN([Date]) AS first_date, MAX([Date]) AS last_date
    FROM dbo.dim_date
    GROUP BY DATEFROMPARTS(YEAR([Date]), MONTH([Date]), 1)
),
consecutive_months AS (
    SELECT month_start, first_date, last_date,
           LAG(first_date) OVER (ORDER BY month_start) AS prior_first,
           LAG(last_date) OVER (ORDER BY month_start) AS prior_last
    FROM month_dates
),
comparison_windows AS (
    SELECT month_start,
           first_date AS current_start,
           last_date AS current_end,
           prior_first AS prior_start,
           CASE
               WHEN last_date < EOMONTH(month_start) AND matched.prior_end < prior_last
                   THEN matched.prior_end
               ELSE prior_last
           END AS prior_end
    FROM consecutive_months
    CROSS APPLY (VALUES (
        DATEADD(day, DAY(last_date) - 1, DATEADD(month, -1, month_start))
    )) AS matched(prior_end)
),
period_sales AS (
    SELECT comparison.month_start, period.period_side,
           sales.[Transaction ID] AS transaction_id,
           sales.[Recorded Spend] AS spend
    FROM comparison_windows AS comparison
    CROSS APPLY (VALUES
        ('Current', comparison.current_start, comparison.current_end),
        ('Prior', comparison.prior_start, comparison.prior_end)
    ) AS period(period_side, date_from, date_to)
    JOIN dbo.fact_sales AS sales ON sales.[Date] BETWEEN period.date_from AND period.date_to
),
period_metrics AS (
    SELECT month_start, period_side, COUNT(DISTINCT transaction_id) AS transactions,
           COUNT(DISTINCT CASE WHEN spend IS NOT NULL THEN transaction_id END) AS spend_bearing,
           CAST(SUM(spend) AS decimal(24,4)) AS revenue
    FROM period_sales
    GROUP BY month_start, period_side
),
monthly_changes AS (
    SELECT comparison.*, current_month.transactions, prior_month.transactions AS prior_transactions,
           current_month.spend_bearing, prior_month.spend_bearing AS prior_spend_bearing,
           current_month.revenue, prior_month.revenue AS prior_revenue,
           CAST(current_month.revenue - prior_month.revenue AS decimal(24,4)) AS revenue_change,
           CAST(current_month.revenue / NULLIF(current_month.spend_bearing, 0) AS decimal(22,10)) AS aov,
           CAST(prior_month.revenue / NULLIF(prior_month.spend_bearing, 0) AS decimal(22,10)) AS prior_aov,
           DATEDIFF(day, comparison.current_start, comparison.current_end) + 1 AS current_days,
           DATEDIFF(day, comparison.prior_start, comparison.prior_end) + 1 AS prior_days
    FROM comparison_windows AS comparison
    JOIN period_metrics AS current_month ON current_month.month_start = comparison.month_start AND current_month.period_side = 'Current'
    LEFT JOIN period_metrics AS prior_month ON prior_month.month_start = comparison.month_start AND prior_month.period_side = 'Prior'
),
extrema AS (
    SELECT month_start,
           ROW_NUMBER() OVER (ORDER BY revenue_change DESC, month_start) AS increase_rank,
           ROW_NUMBER() OVER (ORDER BY revenue_change ASC, month_start) AS decrease_rank
    FROM monthly_changes WHERE revenue_change IS NOT NULL
)
SELECT month.month_start, month.current_start, month.current_end, month.prior_start, month.prior_end,
       month.transactions, month.prior_transactions, month.spend_bearing, month.prior_spend_bearing,
       month.revenue, month.prior_revenue, month.revenue_change, month.aov, month.prior_aov,
       month.current_days, month.prior_days, change_rank.increase_rank, change_rank.decrease_rank,
       CAST(100.0 * month.revenue_change / NULLIF(month.prior_revenue, 0) AS decimal(22,8)) AS change_pct,
       daily.daily_revenue, daily.prior_daily_revenue, daily.daily_revenue - daily.prior_daily_revenue AS daily_change,
       effects.volume_effect, effects.aov_effect
FROM monthly_changes AS month
LEFT JOIN extrema AS change_rank ON change_rank.month_start = month.month_start
CROSS APPLY (VALUES (
    CAST(month.revenue / month.current_days AS decimal(22,10)),
    CAST(month.prior_revenue / month.prior_days AS decimal(22,10))
)) AS daily(daily_revenue, prior_daily_revenue)
-- Each effect is the change in one factor times the average of the other.
CROSS APPLY (VALUES (
    (month.spend_bearing - month.prior_spend_bearing) * (month.aov + month.prior_aov) * 0.5,
    (month.aov - month.prior_aov) * (month.spend_bearing + month.prior_spend_bearing) * 0.5
)) AS effects(volume_effect, aov_effect)
ORDER BY month.month_start;


-- Q2. Which category contributed the most to the monthly increase or decrease?
-- Did any category move against the overall trend?

-- Use matching calendar days when the last month is incomplete.
-- January 1-18, 2025 is compared with December 1-18, 2024.
WITH month_dates AS (
    SELECT DATEFROMPARTS(YEAR([Date]), MONTH([Date]), 1) AS month_start,
           MIN([Date]) AS first_date, MAX([Date]) AS last_date
    FROM dbo.dim_date
    GROUP BY DATEFROMPARTS(YEAR([Date]), MONTH([Date]), 1)
),
consecutive_months AS (
    SELECT month_start, first_date, last_date,
           LAG(first_date) OVER (ORDER BY month_start) AS prior_first,
           LAG(last_date) OVER (ORDER BY month_start) AS prior_last
    FROM month_dates
),
comparison_windows AS (
    SELECT month_start,
           first_date AS current_start,
           last_date AS current_end,
           prior_first AS prior_start,
           CASE
               WHEN last_date < EOMONTH(month_start) AND matched.prior_end < prior_last
                   THEN matched.prior_end
               ELSE prior_last
           END AS prior_end
    FROM consecutive_months
    CROSS APPLY (VALUES (
        DATEADD(day, DAY(last_date) - 1, DATEADD(month, -1, month_start))
    )) AS matched(prior_end)
),
period_sales AS (
    SELECT comparison.month_start, period.period_side,
           sales.[Recorded Spend] AS spend,
           product.[Category] AS category
    FROM comparison_windows AS comparison
    CROSS APPLY (VALUES
        ('Current', comparison.current_start, comparison.current_end),
        ('Prior', comparison.prior_start, comparison.prior_end)
    ) AS period(period_side, date_from, date_to)
    JOIN dbo.fact_sales AS sales ON sales.[Date] BETWEEN period.date_from AND period.date_to
    JOIN dbo.dim_product AS product ON product.[Product Key] = sales.[Product Key]
),
-- A period without transactions contributes zero. Existing rows with missing spend stay NULL.
category_and_month_totals AS (
    SELECT month_start, category, GROUPING(category) AS is_month_total,
           CAST(CASE WHEN COUNT(CASE WHEN period_side = 'Current' THEN 1 END) = 0
                     THEN CASE WHEN GROUPING(category) = 0 THEN 0 END
                     ELSE SUM(CASE WHEN period_side = 'Current' THEN spend END) END AS decimal(24,4)) AS revenue,
           CAST(CASE WHEN COUNT(CASE WHEN period_side = 'Prior' THEN 1 END) = 0
                     THEN CASE WHEN GROUPING(category) = 0 THEN 0 END
                     ELSE SUM(CASE WHEN period_side = 'Prior' THEN spend END) END AS decimal(24,4)) AS prior_revenue
    FROM period_sales
    WHERE month_start IN (SELECT month_start FROM comparison_windows WHERE prior_start IS NOT NULL)
    GROUP BY GROUPING SETS ((month_start, category), (month_start))
    HAVING GROUPING(category) = 0 OR COUNT(CASE WHEN period_side = 'Current' THEN 1 END) > 0
),
changes AS (
    SELECT month_start, category, is_month_total, revenue, prior_revenue,
           revenue - prior_revenue AS revenue_change
    FROM category_and_month_totals
),
ranked_changes AS (
    SELECT month_start, category, is_month_total, revenue, prior_revenue, revenue_change,
           ROW_NUMBER() OVER (PARTITION BY is_month_total
               ORDER BY CASE WHEN revenue_change IS NULL THEN 1 ELSE 0 END, revenue_change DESC, month_start) AS rise_rank,
           ROW_NUMBER() OVER (PARTITION BY is_month_total
               ORDER BY CASE WHEN revenue_change IS NULL THEN 1 ELSE 0 END, revenue_change, month_start) AS fall_rank,
           ROW_NUMBER() OVER (PARTITION BY is_month_total
               ORDER BY ABS(revenue_change) DESC, month_start, category) AS largest_movement_rank,
           CASE WHEN revenue_change IS NOT NULL THEN ROW_NUMBER() OVER (
               PARTITION BY month_start, is_month_total
               ORDER BY ABS(revenue_change) DESC, category
           ) END AS contribution_rank
    FROM changes
),
-- Keep the largest rise and fall, December and matched January, and the
-- comparison with the largest absolute category movement.
review_months AS (
    SELECT *,
           MAX(CASE WHEN is_month_total = 1 THEN revenue_change END)
               OVER (PARTITION BY month_start) AS overall_change,
           MAX(CASE
               WHEN is_month_total = 1 AND month_start IN ('20241201', '20250101') THEN 1
               WHEN is_month_total = 1 AND revenue_change IS NOT NULL AND (rise_rank = 1 OR fall_rank = 1) THEN 1
               WHEN is_month_total = 0 AND revenue_change IS NOT NULL AND largest_movement_rank = 1 THEN 1
               ELSE 0
           END) OVER (PARTITION BY month_start) AS include_month
    FROM ranked_changes
)
SELECT category.month_start, category.category, category.revenue, category.prior_revenue,
       category.revenue_change AS category_change, category.contribution_rank, category.overall_change,
       CASE WHEN SIGN(category.revenue_change) * SIGN(category.overall_change) < 0 THEN 1
            WHEN category.revenue_change IS NOT NULL AND category.overall_change IS NOT NULL THEN 0
       END AS against_overall,
       SUM(category.revenue_change) OVER (PARTITION BY category.month_start) AS category_change_sum
FROM review_months AS category
WHERE category.is_month_total = 0 AND category.include_month = 1
ORDER BY category.month_start,
         CASE WHEN category.contribution_rank IS NULL THEN 1 ELSE 0 END,
         category.contribution_rank, category.category;


-- Q3. Within the most volatile category, was the change concentrated in a few
-- items or spread across many items?

-- Use matching calendar days when the last month is incomplete.
-- January 1-18, 2025 is compared with December 1-18, 2024.
WITH month_dates AS (
    SELECT DATEFROMPARTS(YEAR([Date]), MONTH([Date]), 1) AS month_start,
           MIN([Date]) AS first_date, MAX([Date]) AS last_date
    FROM dbo.dim_date
    GROUP BY DATEFROMPARTS(YEAR([Date]), MONTH([Date]), 1)
),
consecutive_months AS (
    SELECT month_start, first_date, last_date,
           LAG(first_date) OVER (ORDER BY month_start) AS prior_first,
           LAG(last_date) OVER (ORDER BY month_start) AS prior_last
    FROM month_dates
),
comparison_windows AS (
    SELECT month_start,
           first_date AS current_start,
           last_date AS current_end,
           prior_first AS prior_start,
           CASE
               WHEN last_date < EOMONTH(month_start) AND matched.prior_end < prior_last
                   THEN matched.prior_end
               ELSE prior_last
           END AS prior_end
    FROM consecutive_months
    CROSS APPLY (VALUES (
        DATEADD(day, DAY(last_date) - 1, DATEADD(month, -1, month_start))
    )) AS matched(prior_end)
),
period_sales AS (
    SELECT comparison.month_start, period.period_side,
           sales.[Transaction ID] AS transaction_id,
           sales.[Recorded Spend] AS spend,
           product.[Category] AS category,
           product.[Item] AS item,
           sales.[Channel] AS channel
    FROM comparison_windows AS comparison
    CROSS APPLY (VALUES
        ('Current', comparison.current_start, comparison.current_end),
        ('Prior', comparison.prior_start, comparison.prior_end)
    ) AS period(period_side, date_from, date_to)
    JOIN dbo.fact_sales AS sales ON sales.[Date] BETWEEN period.date_from AND period.date_to
    JOIN dbo.dim_product AS product ON product.[Product Key] = sales.[Product Key]
),
category_and_month_totals AS (
    SELECT month_start, category, GROUPING(category) AS is_month_total,
           CAST(CASE WHEN COUNT(CASE WHEN period_side = 'Current' THEN 1 END) = 0
                     THEN CASE WHEN GROUPING(category) = 0 THEN 0 END
                     ELSE SUM(CASE WHEN period_side = 'Current' THEN spend END) END AS decimal(24,4)) AS revenue,
           CAST(CASE WHEN COUNT(CASE WHEN period_side = 'Prior' THEN 1 END) = 0
                     THEN CASE WHEN GROUPING(category) = 0 THEN 0 END
                     ELSE SUM(CASE WHEN period_side = 'Prior' THEN spend END) END AS decimal(24,4)) AS prior_revenue
    FROM period_sales
    WHERE month_start IN (SELECT month_start FROM comparison_windows WHERE prior_start IS NOT NULL)
    GROUP BY GROUPING SETS ((month_start, category), (month_start))
    HAVING GROUPING(category) = 0 OR COUNT(CASE WHEN period_side = 'Current' THEN 1 END) > 0
),
changes AS (
    SELECT month_start, category, is_month_total, revenue, prior_revenue,
           revenue - prior_revenue AS revenue_change
    FROM category_and_month_totals
),
ranked_changes AS (
    SELECT month_start, category, is_month_total, revenue, prior_revenue, revenue_change,
           ROW_NUMBER() OVER (PARTITION BY is_month_total
               ORDER BY CASE WHEN revenue_change IS NULL THEN 1 ELSE 0 END, revenue_change DESC, month_start) AS rise_rank,
           ROW_NUMBER() OVER (PARTITION BY is_month_total
               ORDER BY CASE WHEN revenue_change IS NULL THEN 1 ELSE 0 END, revenue_change, month_start) AS fall_rank,
           ROW_NUMBER() OVER (PARTITION BY is_month_total
               ORDER BY ABS(revenue_change) DESC, month_start, category) AS largest_movement_rank,
           CASE WHEN revenue_change IS NOT NULL THEN ROW_NUMBER() OVER (
               PARTITION BY month_start, is_month_total
               ORDER BY ABS(revenue_change) DESC, category
           ) END AS contribution_rank
    FROM changes
),
-- Keep the largest rise and fall, December and matched January, and the
-- comparison with the largest absolute category movement.
review_months AS (
    SELECT *,
           MAX(CASE WHEN is_month_total = 1 THEN revenue_change END)
               OVER (PARTITION BY month_start) AS overall_change,
           MAX(CASE
               WHEN is_month_total = 1 AND month_start IN ('20241201', '20250101') THEN 1
               WHEN is_month_total = 1 AND revenue_change IS NOT NULL AND (rise_rank = 1 OR fall_rank = 1) THEN 1
               WHEN is_month_total = 0 AND revenue_change IS NOT NULL AND largest_movement_rank = 1 THEN 1
               ELSE 0
           END) OVER (PARTITION BY month_start) AS include_month
    FROM ranked_changes
),
leaders AS (
    SELECT month_start, category, revenue_change AS category_change
    FROM review_months
    WHERE is_month_total = 0 AND include_month = 1 AND contribution_rank = 1
), item_amounts AS (
    SELECT sales.month_start, sales.category, sales.item, sales.channel, GROUPING(sales.channel) AS is_item_total,
           COUNT(DISTINCT CASE WHEN sales.period_side = 'Prior' THEN sales.transaction_id END) AS prior_transactions,
           COUNT(DISTINCT CASE WHEN sales.period_side = 'Current' THEN sales.transaction_id END) AS transactions,
           CAST(SUM(CASE WHEN sales.period_side = 'Prior' THEN sales.spend END) AS decimal(24,4)) AS prior_sum,
           CAST(SUM(CASE WHEN sales.period_side = 'Current' THEN sales.spend END) AS decimal(24,4)) AS current_sum
    FROM period_sales AS sales
    JOIN leaders AS leading_category ON leading_category.month_start = sales.month_start AND leading_category.category = sales.category
    GROUP BY GROUPING SETS ((sales.month_start, sales.category, sales.item), (sales.month_start, sales.category, sales.item, sales.channel))
),
-- Missing spend is distinct from a window in which the item did not sell.
item_changes AS (
    SELECT month_start, category, item, channel, is_item_total, prior_transactions, transactions,
           CASE WHEN prior_transactions = 0 THEN 0 ELSE prior_sum END AS prior_revenue,
           CASE WHEN transactions = 0 THEN 0 ELSE current_sum END AS revenue,
           (CASE WHEN transactions = 0 THEN 0 ELSE current_sum END) -
           (CASE WHEN prior_transactions = 0 THEN 0 ELSE prior_sum END) AS item_change,
           COALESCE(current_sum, 0) - COALESCE(prior_sum, 0) AS recorded_rollup_change
    FROM item_amounts
), ranked AS (
    SELECT *, CASE WHEN item_change IS NOT NULL THEN
                  ROW_NUMBER() OVER (PARTITION BY month_start, is_item_total
                                     ORDER BY ABS(item_change) DESC, item, channel)
              END AS item_rank,
              CASE WHEN item_change IS NOT NULL THEN COUNT(*) OVER (
                  PARTITION BY month_start, is_item_total, ABS(item_change)) END AS magnitude_tie_count
    FROM item_changes
),
-- Net and absolute shares show whether large item changes offset one another.
concentration AS (
    SELECT *,
           SUM(CASE WHEN item_rank <= 3 THEN item_change END) OVER (PARTITION BY month_start, is_item_total) AS top_three_net,
           SUM(CASE WHEN item_rank <= 3 THEN ABS(item_change) END) OVER (PARTITION BY month_start, is_item_total) AS top_three_absolute,
           SUM(ABS(item_change)) OVER (PARTITION BY month_start, is_item_total) AS ranked_absolute_total,
           SUM(CASE WHEN item_change IS NULL THEN recorded_rollup_change ELSE 0 END)
               OVER (PARTITION BY month_start, is_item_total) AS unranked_recorded_rollup
    FROM ranked
)
SELECT item_result.month_start, item_result.category, item_result.item, item_result.channel, item_result.is_item_total,
       item_result.prior_transactions, item_result.transactions, item_result.prior_revenue, item_result.revenue, item_result.item_change,
       item_result.item_rank, item_result.magnitude_tie_count, item_result.recorded_rollup_change, leading_category.category_change,
       CASE WHEN SIGN(item_result.item_change) * SIGN(leading_category.category_change) < 0 THEN 1
            WHEN item_result.item_change IS NOT NULL THEN 0 END AS against_category,
       CASE WHEN leading_category.category_change = 0 THEN 1 ELSE 0 END AS zero_category_change,
       CASE WHEN item_result.is_item_total = 1 THEN item_result.top_three_net END AS top_three_net,
       CASE WHEN item_result.is_item_total = 1 THEN
           CAST(100.0 * CAST(item_result.top_three_net AS decimal(24,4)) / NULLIF(leading_category.category_change, 0) AS decimal(22,8))
       END AS top_three_net_pct,
       CASE WHEN item_result.is_item_total = 1 THEN
           CAST(100.0 * CAST(item_result.top_three_absolute AS decimal(24,4)) /
                NULLIF(CAST(item_result.ranked_absolute_total AS decimal(24,4)), 0) AS decimal(22,8))
       END AS top_three_absolute_pct,
       item_result.unranked_recorded_rollup
FROM concentration AS item_result
JOIN leaders AS leading_category ON leading_category.month_start = item_result.month_start AND leading_category.category = item_result.category
ORDER BY item_result.month_start, item_result.is_item_total DESC, CASE WHEN item_result.item_rank IS NULL THEN 1 ELSE 0 END, item_result.item_rank, item_result.item, item_result.channel;


-- Q4. When AOV increases, are customers buying more units per transaction
-- or shifting toward higher-priced items?

-- Use matching calendar days when the last month is incomplete.
-- January 1-18, 2025 is compared with December 1-18, 2024.
WITH month_dates AS (
    SELECT DATEFROMPARTS(YEAR([Date]), MONTH([Date]), 1) AS month_start,
           MIN([Date]) AS first_date, MAX([Date]) AS last_date
    FROM dbo.dim_date
    GROUP BY DATEFROMPARTS(YEAR([Date]), MONTH([Date]), 1)
),
consecutive_months AS (
    SELECT month_start, first_date, last_date,
           LAG(first_date) OVER (ORDER BY month_start) AS prior_first,
           LAG(last_date) OVER (ORDER BY month_start) AS prior_last
    FROM month_dates
),
comparison_windows AS (
    SELECT month_start,
           first_date AS current_start,
           last_date AS current_end,
           prior_first AS prior_start,
           CASE
               WHEN last_date < EOMONTH(month_start) AND matched.prior_end < prior_last
                   THEN matched.prior_end
               ELSE prior_last
           END AS prior_end
    FROM consecutive_months
    CROSS APPLY (VALUES (
        DATEADD(day, DAY(last_date) - 1, DATEADD(month, -1, month_start))
    )) AS matched(prior_end)
),
period_sales AS (
    SELECT comparison.month_start, period.period_side,
           sales.[Transaction ID] AS transaction_id,
           sales.[Recorded Spend] AS spend,
           sales.[Quantity] AS quantity,
           sales.[Unit Price] AS unit_price,
           CASE WHEN sales.[Recorded Spend] IS NOT NULL
                     AND sales.[Quantity] IS NOT NULL
                     AND sales.[Unit Price] IS NOT NULL THEN 1 ELSE 0 END AS complete_case
    FROM comparison_windows AS comparison
    CROSS APPLY (VALUES
        ('Current', comparison.current_start, comparison.current_end),
        ('Prior', comparison.prior_start, comparison.prior_end)
    ) AS period(period_side, date_from, date_to)
    JOIN dbo.fact_sales AS sales ON sales.[Date] BETWEEN period.date_from AND period.date_to
),
period_metrics AS (
    SELECT month_start, period_side, COUNT(DISTINCT transaction_id) AS transactions,
           COUNT(DISTINCT CASE WHEN complete_case = 1 THEN transaction_id END) AS complete_cases,
           SUM(CASE WHEN complete_case = 1 THEN CONVERT(bigint, quantity) END) AS complete_units,
           CAST(SUM(CASE WHEN complete_case = 1 THEN spend END) AS decimal(24,4)) AS complete_spend,
           CAST(SUM(CASE WHEN complete_case = 1 THEN unit_price * quantity END) AS decimal(24,4)) AS complete_line,
           SUM(CASE WHEN complete_case = 1 AND spend <> unit_price * quantity THEN 1 ELSE 0 END) AS line_mismatches
    FROM period_sales
    GROUP BY month_start, period_side
),
product_prices AS (
    SELECT [Product Key], MIN([Unit Price]) AS min_price, MAX([Unit Price]) AS max_price
    FROM dbo.fact_sales
    GROUP BY [Product Key]
), price_check AS (
    SELECT COUNT(*) AS tested_products,
           SUM(CASE WHEN min_price <> max_price THEN 1 ELSE 0 END) AS products_with_price_variation
    FROM product_prices
), eligible AS (
    SELECT *, CAST(100.0 * complete_cases / NULLIF(transactions, 0) AS decimal(22,8)) AS coverage_pct,
           CAST(complete_spend / NULLIF(complete_cases, 0) AS decimal(22,10)) AS aov,
           CAST(CAST(complete_units AS decimal(24,4)) / NULLIF(complete_cases, 0) AS decimal(22,10)) AS units_per_transaction,
           CAST(complete_line / NULLIF(complete_units, 0) AS decimal(22,10)) AS weighted_unit_price,
           CAST((complete_spend - complete_line) / NULLIF(complete_cases, 0) AS decimal(22,10)) AS identity_residual
    FROM period_metrics
)
SELECT current_month.month_start, comparison.prior_start, comparison.prior_end, comparison.current_start, comparison.current_end,
       price_check.tested_products, price_check.products_with_price_variation,
       prior_month.complete_cases AS prior_complete_cases, current_month.complete_cases,
       prior_month.coverage_pct AS prior_coverage_pct, current_month.coverage_pct,
       prior_month.line_mismatches AS prior_line_mismatches, current_month.line_mismatches,
       prior_month.identity_residual AS prior_identity_residual, current_month.identity_residual,
       prior_month.aov AS prior_aov, current_month.aov, current_month.aov - prior_month.aov AS delta_aov,
       prior_month.units_per_transaction AS prior_units_per_transaction, current_month.units_per_transaction,
       prior_month.weighted_unit_price AS prior_weighted_unit_price, current_month.weighted_unit_price,
       effects.unit_effect, effects.price_mix_effect
FROM eligible AS current_month
JOIN eligible AS prior_month ON prior_month.month_start = current_month.month_start AND prior_month.period_side = 'Prior'
JOIN comparison_windows AS comparison ON comparison.month_start = current_month.month_start
CROSS JOIN price_check AS price_check
CROSS APPLY (VALUES (
    (current_month.units_per_transaction - prior_month.units_per_transaction) * (current_month.weighted_unit_price + prior_month.weighted_unit_price) * 0.5,
    (current_month.weighted_unit_price - prior_month.weighted_unit_price) * (current_month.units_per_transaction + prior_month.units_per_transaction) * 0.5
)) AS effects(unit_effect, price_mix_effect)
WHERE current_month.period_side = 'Current'
ORDER BY current_month.month_start;


-- Q5. Where does the revenue difference between Online and In-store come from?

WITH sales AS (
    SELECT sales.[Transaction ID] AS transaction_id,
sales.[Recorded Spend] AS spend,
           product.[Category] AS category,
           sales.[Channel] AS channel,
           sales.[Quantity] AS quantity,
           sales.[Unit Price] AS unit_price,
           CASE WHEN sales.[Recorded Spend] IS NOT NULL
                 AND sales.[Quantity] IS NOT NULL
                 AND sales.[Unit Price] IS NOT NULL THEN 1 ELSE 0 END AS complete_case
    FROM dbo.fact_sales AS sales
    JOIN dbo.dim_product AS product ON product.[Product Key] = sales.[Product Key]
),
channel_metrics AS (
    SELECT category, GROUPING(category) AS is_total, channel,
           COUNT(DISTINCT transaction_id) AS transactions,
           COUNT(DISTINCT CASE WHEN spend IS NOT NULL THEN transaction_id END) AS spend_bearing,
           CAST(SUM(spend) AS decimal(24,4)) AS revenue,
           COUNT(DISTINCT CASE WHEN complete_case = 1 THEN transaction_id END) AS complete_cases,
           SUM(CASE WHEN complete_case = 1 THEN CONVERT(bigint, quantity) END) AS complete_units,
           CAST(SUM(CASE WHEN complete_case = 1 THEN unit_price * quantity END) AS decimal(24,4)) AS complete_line
    FROM sales
    GROUP BY GROUPING SETS ((category, channel), (channel))
), rates AS (
    SELECT *, CAST(revenue / NULLIF(spend_bearing, 0) AS decimal(22,10)) AS aov,
           CAST(CAST(complete_units AS decimal(24,4)) / NULLIF(complete_cases, 0) AS decimal(22,10)) AS units_per_transaction,
           CAST(complete_line / NULLIF(complete_units, 0) AS decimal(22,10)) AS weighted_unit_price
    FROM channel_metrics
)
SELECT COALESCE(online.category, 'All categories') AS category, online.is_total,
       online.transactions AS online_transactions, in_store.transactions AS in_store_transactions,
       online.spend_bearing AS online_spend_bearing, in_store.spend_bearing AS in_store_spend_bearing,
       online.revenue AS online_revenue, in_store.revenue AS in_store_revenue,
       online.aov AS online_aov, in_store.aov AS in_store_aov,
       online.complete_cases AS online_complete_cases, in_store.complete_cases AS in_store_complete_cases,
       online.units_per_transaction AS online_complete_units_per_transaction,
       in_store.units_per_transaction AS in_store_complete_units_per_transaction,
       online.weighted_unit_price AS online_weighted_unit_price, in_store.weighted_unit_price AS in_store_weighted_unit_price,
       online.revenue - in_store.revenue AS online_minus_store, effects.volume_effect, effects.aov_effect,
       (online.units_per_transaction - in_store.units_per_transaction) * (online.weighted_unit_price + in_store.weighted_unit_price) * 0.5 AS aov_quantity_effect,
       (online.weighted_unit_price - in_store.weighted_unit_price) * (online.units_per_transaction + in_store.units_per_transaction) * 0.5 AS aov_price_mix_effect,
       SUM(CASE WHEN online.is_total = 0 THEN online.revenue - in_store.revenue END) OVER () AS sum_category_gaps
FROM rates AS online
JOIN rates AS in_store ON online.is_total = in_store.is_total AND (online.is_total = 1 OR online.category = in_store.category)
                 AND in_store.channel = 'In-store'
CROSS APPLY (VALUES (
    (online.spend_bearing - in_store.spend_bearing) * (online.aov + in_store.aov) * 0.5,
    (online.aov - in_store.aov) * (online.spend_bearing + in_store.spend_bearing) * 0.5
)) AS effects(volume_effect, aov_effect)
WHERE online.channel = 'Online'
ORDER BY online.is_total DESC, online.category;


-- Q6. Which items sell in high unit volumes but contribute little revenue?
-- Which items exhibit the opposite pattern?

WITH item_totals AS (
    SELECT product.[Category] AS category, product.[Item] AS item,
           SUM(CONVERT(bigint, sales.[Quantity])) AS units,
           SUM(sales.[Recorded Spend]) AS revenue
    FROM dbo.fact_sales AS sales
    JOIN dbo.dim_product AS product ON product.[Product Key] = sales.[Product Key]
    GROUP BY product.[Category], product.[Item]
), ranks AS (
    SELECT *, CASE WHEN units IS NOT NULL THEN DENSE_RANK() OVER (PARTITION BY category ORDER BY units DESC) END AS unit_rank,
           CASE WHEN revenue IS NOT NULL THEN DENSE_RANK() OVER (PARTITION BY category ORDER BY revenue DESC) END AS revenue_rank
    FROM item_totals
), gaps AS (
    SELECT *, revenue_rank - unit_rank AS rank_gap FROM ranks
), examples AS (
    SELECT *, CASE WHEN rank_gap <> 0 THEN ROW_NUMBER() OVER (
                    PARTITION BY category, SIGN(rank_gap)
                    ORDER BY ABS(rank_gap) DESC, CASE WHEN rank_gap > 0 THEN unit_rank ELSE revenue_rank END, item
              ) END AS example_rank
    FROM gaps
)
SELECT *,
       CASE WHEN rank_gap > 0 THEN 'Volume over value' WHEN rank_gap < 0 THEN 'Value over volume'
            WHEN rank_gap = 0 THEN 'Equal ranks' ELSE 'Unranked' END AS rank_pattern,
       CASE WHEN example_rank <= 3 THEN 1 ELSE 0 END AS top_three_example
FROM examples
ORDER BY category, CASE WHEN example_rank <= 3 THEN 0 ELSE 1 END, ABS(rank_gap) DESC, item;


-- Q7. Among the 25 customers in the dataset, do top spenders stand out because
-- they purchase frequently or because they spend more per transaction?

WITH customer_totals AS (
    SELECT [Customer ID] AS customer_id, COUNT(DISTINCT [Transaction ID]) AS transactions,
           COUNT(DISTINCT CASE WHEN [Recorded Spend] IS NOT NULL THEN [Transaction ID] END) AS spend_bearing,
           CAST(SUM([Recorded Spend]) AS decimal(24,4)) AS revenue
    FROM dbo.fact_sales
    GROUP BY [Customer ID]
),
-- Compare each customer with the mean spend-bearing count and pooled AOV.
baseline AS (
    SELECT COUNT(*) AS customer_count,
           CAST(AVG(CAST(spend_bearing AS decimal(22,10))) AS decimal(22,10)) AS mean_customer_spend_bearing_count,
           CAST(CAST(SUM(revenue) AS decimal(24,4)) / NULLIF(SUM(spend_bearing), 0) AS decimal(22,10)) AS pooled_aov
    FROM customer_totals
), rates AS (
    SELECT *, CAST(revenue / NULLIF(spend_bearing, 0) AS decimal(22,10)) AS aov FROM customer_totals
), ranks AS (
    SELECT *, DENSE_RANK() OVER (ORDER BY transactions DESC) AS transactions_rank,
              DENSE_RANK() OVER (ORDER BY spend_bearing DESC) AS spend_bearing_rank,
              CASE WHEN revenue IS NOT NULL THEN DENSE_RANK() OVER (ORDER BY revenue DESC) END AS revenue_rank,
              CASE WHEN aov IS NOT NULL THEN DENSE_RANK() OVER (ORDER BY aov DESC) END AS aov_rank,
              ROW_NUMBER() OVER (ORDER BY revenue DESC, customer_id) AS spender_position
    FROM rates
)
SELECT customer.*, baseline.*, effects.volume_effect, effects.aov_effect,
       effects.volume_effect + effects.aov_effect AS reconciled_delta,
       CASE WHEN customer.spender_position <= 3 AND customer.revenue IS NOT NULL THEN 1 ELSE 0 END AS top_three_spender,
       CASE WHEN effects.volume_effect > effects.aov_effect THEN 'Purchase frequency'
            WHEN effects.volume_effect < effects.aov_effect THEN 'Spend per transaction'
            WHEN effects.volume_effect = effects.aov_effect THEN 'Equal' END AS larger_signed_effect
FROM ranks AS customer
CROSS JOIN baseline AS baseline
CROSS APPLY (VALUES (
    (customer.spend_bearing - baseline.mean_customer_spend_bearing_count) * (customer.aov + baseline.pooled_aov) * 0.5,
    (customer.aov - baseline.pooled_aov) * (customer.spend_bearing + baseline.mean_customer_spend_bearing_count) * 0.5
)) AS effects(volume_effect, aov_effect)
ORDER BY customer.spender_position;


-- Q8. Within the same category and sales channel, do transactions with a
-- recorded discount differ in purchase quantity or AOV from non-discounted transactions?

WITH sales AS (
    SELECT sales.[Transaction ID] AS transaction_id,
sales.[Recorded Spend] AS spend,
           product.[Category] AS category,
           sales.[Channel] AS channel,
           sales.[Quantity] AS quantity,
           sales.[Discount Status] AS discount_status
    FROM dbo.fact_sales AS sales
    JOIN dbo.dim_product AS product ON product.[Product Key] = sales.[Product Key]
),
discount_groups AS (
    SELECT category, channel, GROUPING(category) AS is_total, discount_status,
           COUNT(DISTINCT transaction_id) AS transactions,
           COUNT(DISTINCT CASE WHEN spend IS NOT NULL THEN transaction_id END) AS spend_bearing,
           COUNT(DISTINCT CASE WHEN quantity IS NOT NULL THEN transaction_id END) AS quantity_observations,
           CAST(SUM(spend) AS decimal(24,4)) AS revenue, SUM(CONVERT(bigint, quantity)) AS units
    FROM sales
    GROUP BY GROUPING SETS ((category, channel, discount_status), (discount_status))
), contexts AS (
    SELECT DISTINCT category, channel, is_total FROM discount_groups
), metrics AS (
    SELECT c.category, c.channel, c.is_total, statuses.discount_status,
           COALESCE(g.transactions, 0) AS transactions, COALESCE(g.spend_bearing, 0) AS spend_bearing,
           COALESCE(g.quantity_observations, 0) AS quantity_observations,
           g.revenue, g.units,
           CAST(g.revenue / NULLIF(g.spend_bearing, 0) AS decimal(22,10)) AS aov,
           CAST(CAST(g.units AS decimal(24,4)) / NULLIF(g.quantity_observations, 0) AS decimal(22,10)) AS average_quantity
    FROM contexts AS c
    CROSS JOIN (VALUES ('Yes'), ('No'), ('Unknown')) AS statuses(discount_status)
    LEFT JOIN discount_groups AS g ON g.is_total = c.is_total AND g.discount_status = statuses.discount_status
         AND (c.is_total = 1 OR (g.category = c.category AND g.channel = c.channel))
)
SELECT *, transactions - quantity_observations AS missing_quantity,
       transactions - spend_bearing AS missing_spend,
       CAST(100.0 * transactions / NULLIF(SUM(transactions) OVER (PARTITION BY category, channel), 0) AS decimal(22,8)) AS transaction_share_pct,
       CASE WHEN is_total = 0 THEN
           MAX(CASE WHEN discount_status = 'Yes' THEN aov END) OVER (PARTITION BY category, channel) -
           MAX(CASE WHEN discount_status = 'No' THEN aov END) OVER (PARTITION BY category, channel)
       END AS yes_minus_no_aov,
       CASE WHEN is_total = 0 THEN
           MAX(CASE WHEN discount_status = 'Yes' THEN average_quantity END) OVER (PARTITION BY category, channel) -
           MAX(CASE WHEN discount_status = 'No' THEN average_quantity END) OVER (PARTITION BY category, channel)
       END AS yes_minus_no_average_quantity,
       CASE WHEN is_total = 0 THEN
           MAX(CASE WHEN discount_status IN ('Yes', 'No') AND (spend_bearing < 30 OR quantity_observations < 30)
                    THEN 1 ELSE 0 END) OVER (PARTITION BY category, channel)
       END AS small_group
FROM metrics
-- Differences are observational and omit Unknown. Counts and shares retain it.
ORDER BY is_total DESC, category, channel, CASE discount_status WHEN 'Yes' THEN 1 WHEN 'No' THEN 2 ELSE 3 END;
