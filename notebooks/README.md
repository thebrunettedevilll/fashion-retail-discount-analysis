# US fashion retail analysis

Open 06_exploratory_data_analysis.ipynb to read the original charts and tables alongside the revised code. This directory complements the project's sql folder. No raw ledger or password is included.

## Reproduce the analysis

1. Use Python 3.11 in a virtual environment. From the repository root run `python -m pip install -r requirements.txt`. The version ranges are compatibility targets, not a lockfile.
2. Follow sql/README.md to load the full dataset and build public.final_sales_analysis. The eight-row SQL fixture cannot support the statistical analysis.
3. Set PGHOST, PGPORT, PGDATABASE and PGUSER if necessary. Defaults are localhost, 5432, fashion_retail and postgres. Prefer a read-only role. The password prompt appears when section 4 loads the ledger.
4. Run `python -m notebook`, open the notebook, restart the kernel and run all cells. Compare results with the reference figures before updating Power BI.
5. For files, set WRITE_CSV or WRITE_FIGURES to True in section 1 before running. The default destination is exports under the kernel working directory. To reuse existing Power BI paths, explicitly select the current CSV directory and back up the old files first. The CSV switch writes campaign_performance.csv, pricing_comparison.csv and pricing_evolution.csv. The figures switch saves selected charts in the figures subfolder.

## Review notes

The original outputs are a historical snapshot. All 103 code cells compiled and the notebook passed schema validation. An independent calculation using 36 rounded campaign-period summaries reproduced the direction counts and all ten unadjusted decisions at 5%. Absolute p-value differences were below 0.00001. Shortened labels and rounded numbers make the displayed tables unsuitable as a substitute for the full input.

The winter price export was checked with product 5981 in reversed discount order. The January selling price was $45.90 and December was $54.25. Full source-to-export execution still requires the PostgreSQL data.

When checking the report, distinguish the seven campaigns with lower post-period units from the six with lower post-period profit. Both comparisons use the preceding week as baseline. The 12 observations include recurring promotions, so individual p-values are exploratory.
