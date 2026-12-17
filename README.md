# E-Commerce Order Health Tracker

**Where do delivery problems hurt customer experience, and how much money is at risk from orders canceled after payment?**

An end-to-end analysis of 99,441 orders from the Olist Brazilian e-commerce marketplace, built with **MySQL** (cleaning, modelling, business queries) and **Power BI** (2-page dashboard + documentation page). No statistical modelling is used: every number comes from counting, joining and grouping.

![Overview dashboard](Images/Page1_Overview.png)
![Customer Experience dashboard](Images/Page2_Customer_Experience.png)
![About dashboard](Images/Page3_About.png)


## Key findings

| # | Finding | Evidence |
|---|---------|----------|
| 1 | **Late delivery is the main driver of bad reviews.** | On-time orders get an average review of 4.29 and 9.3% are 1–2 stars. Late orders average 2.27, and 62.4% are 1–2 stars. |
| 2 | **Reviews collapse once an order is about 4 days late.** | 1–3 days late: 32.1% low reviews. 4–7 days late: 67.7%. 8+ days late: 79.3%. |
| 3 | **A handful of states have much higher late rates.** | Overall late rate is 6.77% of delivered orders. MA 17.4%, CE 13.8%, BA 12.2%, RJ 12.1%. Best: PR 4.0%, SP 4.5%, MG 4.6%. |
| 4 | **Orders grew about 9× in 2017, then plateaued.** | 800 orders in Jan 2017, 7,544 in Nov 2017 (a spike consistent with Black Friday), then roughly 6,200–7,300 a month through Aug 2018. Average order value is about R$138. |
| 5 | **Refund exposure is small.** | 1,093 orders were canceled after approval, about R$235K in payments (roughly 1.7% of the R$13.59M item sales). Monthly rate stayed between 0.3% and 3.4% of orders, and was lower in 2018. |

### Recommendations

- **Intervene before day 4.** The sharp jump in low reviews between the 1–3 and 4–7 day buckets suggests proactive messages or compensation for orders heading past 3 days late.
- **Reset delivery estimates in the worst states** (MA, CE, BA, RJ). Realistic promises lower the number of orders counted as late.
- **Look at Rio de Janeiro first for volume impact.** RJ has a much smaller order count than SP but about as many late orders (roughly 1,500 against 1,800).
- **Treat refund risk as a monitoring item, not a priority.** It is small and not rising with volume.

These are hypotheses from the data. Lateness is *associated* with low reviews; this project does not prove cause.

## Dashboard

| Page | What it answers |
|------|-----------------|
| **Overview** | How big is the business and how is it trending? Cards for orders, item sales, average order value, late rate and average review. Monthly orders, top 10 categories, late rate by state. |
| **Customer Experience** | Why does lateness matter? Low-review % by delay bucket, late rate by state, refund-risk orders as a % of all orders. |
| **About** | Scope, definitions, data-quality notes, limitations and validation. |

## Definitions

| Term | Definition |
|------|------------|
| Late order | Delivered after the estimated date, comparing dates (a same-day delivery is on time). Late rate = late orders ÷ delivered orders. |
| Delay bucket | Days between estimated and actual delivery: on time, 1–3, 4–7, 8+ days late. |
| Low review | 1–2 stars. Low review % = low reviews ÷ orders that have a review. |
| Refund risk | Canceled or unavailable **after** approval. Orders canceled before approval are excluded because no payment was captured. |
| Item sales | Item price, excluding freight, including later-canceled orders. |
| Average order value | Item sales ÷ orders with at least one item. |

## How it was built

1. **Load** (`sql/create_tables_and_load.sql`): 8 tables created in MySQL with primary keys, loaded from CSV with `LOAD DATA LOCAL INFILE`, blank values converted to `NULL`, dates parsed with `STR_TO_DATE`.
2. **Check** (`sql/data_quality_checks.sql`): row counts, order status mix, orders per month, missing delivery dates, orders without items or reviews, untranslated categories.
3. **Model** (`sql/create_views.sql`): the core design problem is that orders have many items, payments and reviews, so a direct join multiplies rows. I summarised each table to **one row per order** (CTEs, `ROW_NUMBER()` to pick the main payment and latest review), then joined them to `orders`. Each step was tested: `COUNT(*) = COUNT(DISTINCT order_id)`. Result: `v_order_summary` (99,441 rows, one per order) plus `v_order_items_detail` (112,650 item rows).
4. **Analyse** (`sql/business_questions.sql`): five business questions, each with its result as a comment.
5. **Visualise** (`powerbi/`): date table, relationships, DAX measures, two report pages and an About page.

## Data quality notes

- 99,441 orders; 96,096 distinct customers (`customer_id` is per order, `customer_unique_id` is the person).
- 8 delivered orders have no delivery date, and 6 non-delivered orders have one. Lateness uses delivered orders with a date only.
- 775 orders have no items (mostly canceled or unavailable). 770 have no review. 547 have more than one review, so the latest is kept.
- 610 products have no category. Two categories have no English translation. The translation file supplied had 5 rows with English text in the Portuguese key column; I corrected this by reloading the original file.
- Sep–Dec 2016 has only a few hundred orders and Nov 2016 is missing, so trend charts cover Jan 2017 to Aug 2018.
- Late rate is 6.77% when comparing dates and 8.11% when comparing timestamps; the difference is same-day deliveries. I chose dates, because the estimated date is stored at midnight.

## Validation

I reconciled every dashboard number against SQL. One difference turned up: Power BI treated orders without a review differently from MySQL, so the Low Review % denominator counted orders that had no review, giving 77.0% instead of 79.3% for the 8+ day bucket. I changed the measure to divide by reviewed orders, and the dashboard now matches SQL exactly.

## Limitations

- Olist has no returns table, so refund risk is a **proxy** (orders canceled after approval), not actual refunds.
- Lateness and low reviews are associated; this project does not test cause.
- Item sales exclude freight and include orders canceled later.
- Estimated delivery dates are set by the platform at purchase time.

## Repository structure

```text
olist-order-health-tracker/
├── sql/
│   └── create_tables_and_load.sql
|   └── data_quality_checks.sql
|   └── create_views.sql
|   └── business_questions.sql
├── powerbi/
│   └── olist_order_health.pbix
├── images/
|   └── Page1_Overview.png
|   └── Page2_Customer_Experience.png
|   └── Page3_About.png
└── README.md
