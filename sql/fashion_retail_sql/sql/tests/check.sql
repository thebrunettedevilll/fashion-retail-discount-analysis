-- Run only against the bundled eight-row fixture in a disposable database.
DO $$
BEGIN
    IF (SELECT COUNT(*) = 7 AND SUM(net_quantity) = 4
               AND SUM(net_revenue) = 44 AND SUM(estimated_gross_profit) = 24
               AND COUNT(*) FILTER (WHERE campaign_period = 'Overlapping Period'
                   AND campaign_name IS NULL AND NOT within_data_range) = 2
               AND COUNT(DISTINCT campaign_period) = 5
        FROM public.final_sales_analysis) IS NOT TRUE THEN
        RAISE EXCEPTION 'Unexpected ledger totals or campaign classification';
    END IF;
END $$;
