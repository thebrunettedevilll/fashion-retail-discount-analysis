# Do Discounts Really Pay Off?

**US fashion retail | PostgreSQL · Python · Power BI**

All 12 promotions in the comparison sold more units per day than in the preceding week. Only **8 of 12** also recorded higher daily gross profit. For a retailer deciding which offers to repeat, the difference matters.

The analysis covers five US stores in a synthetic dataset from January 2023 through March 18, 2025. It compares regular and discounted sales, tracks performance around promotions and checks what customers paid for the same products in December and January.

[SQL analysis](sql/) · [Python notebook](notebooks/06_exploratory_data_analysis.ipynb) · [Data and setup](data/README.md)

## Power BI dashboard

Select a page to see the full-resolution image.

### Executive Overview

[![Executive Overview](visualizations/01_executive_overview.png)](visualizations/01_executive_overview.png)

### Discount Performance

[![Discount Performance](visualizations/02_discount_performance.png)](visualizations/02_discount_performance.png)

### Promotional Effectiveness

[![Promotional Effectiveness](visualizations/03_promotional_effectiveness.png)](visualizations/03_promotional_effectiveness.png)

### Pricing & Strategic Insights

[![Pricing & Strategic Insights](visualizations/04_pricing_strategic_insights.png)](visualizations/04_pricing_strategic_insights.png)

## Which campaigns merit another test?

The table compares two occurrences of each campaign, one in 2023 and one in 2024. The last column sums the gross profit difference during the promotion and the following seven days. The benchmark for each day is the average daily gross profit in the week before that campaign.

| Campaign | Discount | Mean change in daily units | Mean change in daily gross profit | Combined gross profit difference |
|---|---:|---:|---:|---:|
| Fall Collection | 45% | +588.6% | +177.0% | +$682,117 |
| Autumn Essentials | 20% | +242.3% | +127.9% | +$430,983 |
| Early Spring | 35% | +307.3% | +103.2% | +$422,405 |
| Black Friday | 60% | +157.5% | −68.1% | +$310,654 |
| Mid-Spring | 25% | +139.2% | +45.2% | +$173,467 |
| Holiday Season | 50% | +241.9% | −7.2% | −$965,070 |

**Fall Collection** is a candidate for a repeat test with a comparison group. It had the largest positive combined difference. **Holiday Season** warrants a smaller trial at a lower discount before repeating the 50% offer.

**Black Friday** shows why the evaluation window matters. Average daily gross profit fell during the promotion, while the combined difference turned positive once the following week was included. Seasonal demand could explain part of that rebound.

## How much extra volume would offset the lower profit per unit?

| Metric | Regular price | Discounted |
|---|---:|---:|
| Gross margin | 65.88% | 42.28% |
| Estimated gross profit per unit | $34.06 | $12.27 |
| Average units per active day | 1,602.91 | 2,901.61 |
| Average gross profit per active day | $54,599 | $35,596 |

At the observed profit per unit, discounted sales would need **177.66% more units** to match regular-price gross profit. The observed difference was **81.02%** using each group's active dates. On the 148 dates when both groups sold products, the difference fell to **23.26%**. The comparison is sensitive to which dates and products are included.

## Did the larger discount offer a lower price?

Across 1,380 matched products, December's original prices averaged **42.14% higher** than January's. Even with 50% off in December versus 40% in January, December selling prices averaged **18.45% higher**. These are averages of product-level percentage differences with January as the baseline.

For example, product 5981 sold for $54.25 in December and $45.90 in January. Its original price was $108.50 in December and $76.50 in January.

A separate check tracked 1,348 product-year pairs across December 13–19, December 20–31 and January 1–7. Average original prices were unchanged to the cent between the first two windows and fell by about 30% in January. The January window overlaps another promotion, so this pattern cannot establish pricing intent.

## Methods and limitations

- **PostgreSQL** preserves signed amounts for 1,687,764 US transaction lines. Net revenue was $75.02M and estimated gross profit was $46.16M. Returns reverse production cost under a recoverable inventory assumption. Gross profit excludes overhead.
- **Python** compares sales only because recorded return discounts sometimes differ from implied refunds. The campaign analysis retains 509,851 sales lines across 144 campaign and product-group combinations with complete daily coverage. Ambiguous overlapping periods are excluded.
- **Statistics** include Pearson and Spearman correlations, sign tests and paired comparisons. The two-sided sign test for higher volume gave p = 0.00049 across 12 occurrences and p = 0.03125 after averaging within six recurring campaign types. Tests are exploratory, with no multiple-testing adjustment. The sample is small and recurring campaigns may be dependent.
- **Power BI** presents four views covering executive performance, discount economics, campaign windows and pricing. In the week after a promotion, units fell below baseline in seven cases and gross profit in six.

These comparisons describe synthetic transactions. Seasonality, assortment and campaign timing limit causal interpretation. A future test could randomly assign eligible products to different discount levels and track gross profit through the following week.

## Reproduce the analysis

1. Follow the [data guide](data/README.md) and [SQL instructions](sql/README.md) to create the PostgreSQL views.
2. In a Python 3.11 virtual environment, run `python -m pip install -r requirements.txt` from the repository root.
3. Start Jupyter with `python -m notebook` and run the [analysis notebook](notebooks/06_exploratory_data_analysis.ipynb) in order. Enter the database password only at the local prompt.
4. To regenerate Power BI inputs, enable `WRITE_CSV` in the first code cell. See the [data guide](data/README.md) for the export names and keys.
