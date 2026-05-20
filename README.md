\# Finance KPI Reporting Pipeline



End-to-end cloud data analytics project: financial reporting pipeline on Azure with Power BI for executive stakeholders.



!\[Dashboard Preview](Screenshots/dashboard.png)



\---



\## Project Overview



Automated KPI reporting pipeline simulating a Finance team's reporting cycle. Three synthetic data sources (revenue, expenses, headcount) representing typical ERP/HR system exports flow through a medallion architecture and surface in a Power BI dashboard with executive metrics.



\*\*Data volume:\*\* 55,835 rows across 3 source CSVs, spanning Jan 2023 – Dec 2025



\---



\## Tech Stack



| Layer | Technology |

|---|---|

| Storage | Azure Data Lake Storage Gen2 (hierarchical namespace) |

| Compute | Azure Synapse Analytics — Serverless SQL Pool |

| Modelling | T-SQL — medallion architecture (bronze/silver/gold) |

| Visualisation | Power BI Desktop |

| Source Data | Synthetic (Python generator included) |



\---



\## Architecture



The pipeline flows through three logical layers:



\*\*Bronze (Raw)\*\* — Three CSVs uploaded to ADLS Gen2 with Hive-style date partitioning (`ingest\_date=YYYY-MM-DD/`) for partition pruning.



\*\*Silver (Staging)\*\* — `stg\_revenue`, `stg\_expenses`, `stg\_headcount` views read raw files via `OPENROWSET`, cast types, add audit columns.



\*\*Gold (Analytics)\*\* — KPI views built on top: `vw\_kpi\_revenue\_monthly` (YoY + rolling averages), `vw\_kpi\_expenses\_monthly` (department + category breakdown), `vw\_kpi\_executive\_summary` (P\&L with YTD cumulatives).



\*\*Visualisation\*\* — Power BI Desktop connects to Synapse Serverless via Import mode, reading from gold views.



\---



\## Repository Structure



\- `SQL/01\_setup\_database.sql` — Database creation, master key, external data source

\- `SQL/02\_staging\_views.sql` — Silver layer views (stg\_revenue, stg\_expenses, stg\_headcount)

\- `SQL/03\_gold\_views.sql` — Gold layer KPI views with window functions

\- `PowerBI/finance\_kpi\_dashboard.pbix` — Power BI Desktop file (open with Power BI Desktop — free download)

\- `Screenshots/dashboard.png` — Dashboard preview

\- `DataGenerator/generate\_data.py` — Python script that generates the three source CSVs

\- `Docs/architecture\_decisions.md` — Design tradeoffs explained

\- `README.md` — This file



\---



\## Key Technical Highlights



\- \*\*Window functions for KPIs:\*\* `LAG(revenue, 12)` for YoY comparisons, `AVG OVER (ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)` for 3-month rolling averages, `SUM OVER (PARTITION BY year ORDER BY month\_start)` for YTD cumulatives

\- \*\*Hive-style date partitioning:\*\* `ingest\_date=YYYY-MM-DD/` folder naming supports Synapse partition pruning — the difference between a 1-cent query and a $1 query at scale

\- \*\*Views over materialised tables:\*\* Zero storage cost, always-fresh data; would switch to CETAS-materialised Parquet at TB scale

\- \*\*UTF-8 collation handling:\*\* All VARCHAR columns explicitly use `Latin1\_General\_100\_BIN2\_UTF8` to silence Synapse OPENROWSET warnings



\---



\## How to Reproduce



1\. Sign up for an Azure free trial ($200 credit, 30 days) at https://azure.microsoft.com/en-us/free/

2\. Create an ADLS Gen2 storage account with hierarchical namespace enabled

3\. Create a Synapse Analytics workspace pointing to that storage

4\. Run `DataGenerator/generate\_data.py` to produce the 3 source CSVs

5\. Upload CSVs to the `raw/` container using the path structure: `<domain>/<dataset>/ingest\_date=YYYY-MM-DD/`

6\. Run SQL files in order (`01\_` → `03\_`) — first against `master`, then `finance\_analytics`

7\. Open `PowerBI/finance\_kpi\_dashboard.pbix` in Power BI Desktop and refresh



\---



\## Known Limitations



See \[Docs/architecture\_decisions.md](Docs/architecture\_decisions.md) for full details. Summary:



\- Net margins are unrealistically high (\~70%) — synthetic generator isn't calibrated to industry ratios

\- No data quality validation framework (would add dbt tests / Great Expectations in production)

\- No Azure Data Factory orchestration — pipeline relies on Synapse views auto-reflecting raw file changes



\---



\## About



Built by \*\*Akram Ahmed\*\* as part of a Cloud Data Analytics portfolio. Designed to demonstrate end-to-end Azure pipeline construction, T-SQL window functions, dimensional modelling, and Power BI dashboard development.



🔗 Related project: \[Retail Customer Segmentation (Snowflake + Tableau)](https://github.com/akram1221/retail-customer-segmentation)

