# Insight Report: Why Olist Customers Rarely Buy Again

## Context

Olist is a Brazilian marketplace that connects small sellers to customers. This analysis covers 97,910 sales orders from 94,707 customers between January 2017 and August 2018 (13.4 million BRL in product revenue, 2.2 million BRL in freight). The question: why do so few customers come back, and what can be done about it?

## Key findings

1. **Almost nobody comes back.** Only **2.17%** of customers bought on two or more different days. 97.8% bought once. Counting by `customer_id` hides this completely, because that id is created per order.
2. **Late delivery destroys reviews.** 6.8% of delivered orders arrive after the promised date. On-time orders average **4.29 stars**; 1 to 3 days late gives 3.29, 4 to 7 days late 2.11, and 8+ days late about 1.7, with **68% to 80%** of those reviews at 1 or 2 stars.
3. **Lateness is a distance and region problem.** Orders shipped under 100 km arrive in 6.5 days and are late 4.5% of the time; orders over 1,000 km take 19.1 days and are late **10.4%** of the time. North-eastern states are hit hardest (Alagoas 21.5% late, Maranhão 17.5%) while São Paulo is at 4.5%. Across states, late rate and average review correlate at **-0.91**.
4. **The revenue at stake sits with one-time big spenders.** The At Risk segment (one purchase, top 40% by spend, no purchase for 177+ days) is **22.7% of customers but 41.1% of revenue**. Champions and Loyal, the only repeat segments, are 2.2% of customers.

Customers who do return do it early: 25% within 23 days, median 74 days, **55% within 90 days**.

## Recommendations

1. **Fix delivery on long routes first.** Add buffer days to the delivery estimate for routes over 1,000 km and north-eastern states, and recruit sellers closer to those customers. Target: bring the >1,000 km late rate (10.4%) toward the national 6.8%.
2. **Run a win-back campaign for At Risk customers.** A voucher or recommendation based on their first category, aimed at the 21,502 customers who brought 41.1% of revenue. Measure it against a holdout group to see the real lift.
3. **Trigger a second-purchase offer within 90 days of the first order**, when most returning customers come back anyway. Hold the offer for customers whose first order was late until the problem has been handled, since their low review suggests a generic offer would land badly.

## Limitations

- Data from one marketplace in Brazil, 2016 to 2018; patterns may not transfer to other markets or today.
- The late-review link is a correlation, not proven cause and effect.
- Customers near the end of the period had little time to return, so the repeat rate is slightly understated.
- Distance is a straight line between zip-prefix centroids, not the road route; 0.5% of delivered orders have no coordinates.
