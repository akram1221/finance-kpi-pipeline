# Architecture Decisions

This document explains the major design decisions in the pipeline and the tradeoffs involved.

## Why Synapse Serverless over Dedicated SQL pool

**Decision:** Use Synapse Serverless SQL.
**Why:** Dedicated SQL pools charge $1.50/hour minimum, even when idle. Serverless charges per TB scanned — for a dataset under 10 MB, queries cost fractions of a cent.
**Tradeoff:** Slightly slower cold-start performance; not suited for high-concurrency production workloads. For a reporting pipeline that runs queries occasionally, Serverless is dramatically more cost-efficient.

## Why views over CETAS (materialised tables)

**Decision:** Build staging and gold layers as views, not physical tables.
**Why:** At our data scale (~55K rows), views have zero storage cost and always reflect the latest source data. Re-execution overhead is negligible.
**Tradeoff:** Queries re-parse CSVs each time. At TB scale we'd switch to CETAS (CREATE EXTERNAL TABLE AS SELECT) writing Parquet output back to the lake — better query performance, modest storage cost.

## Why Hive-style date partitioning

**Decision:** Use folder paths like `ingest_date=YYYY-MM-DD/`.
**Why:** Synapse Serverless supports partition pruning — when querying recent data, it scans only the matching partition folders instead of the entire dataset. Hive-style naming (`key=value`) is the industry-standard convention recognised by Spark, Databricks, Hive, and dbt.
**Tradeoff:** None significant. Standard practice.

## Why synthetic data

**Decision:** Generate data instead of using a public dataset.
**Why:** The project required three things simultaneously — multiple source systems (ERP/HR style), daily granularity, multi-year span. No public dataset combines all three. The generator also lets me control patterns (Q4 seasonality, biweekly payroll, year-over-year growth) that make the analytics demonstrably interesting.
**Tradeoff:** Lacks real-world data quality issues (encoding, typos). For a more rigorous demo, I'd add controlled imperfections to the generator.

## Why three medallion layers

**Decision:** Separate raw, staging, and gold concerns.
**Why:** Each layer has a single purpose. Bronze is the audit trail. Silver is reusable cleaned data. Gold is business-ready. Changes to one layer don't cascade unnecessarily — adjusting segmentation logic doesn't require re-ingesting data.
**Tradeoff:** More views to maintain. Acceptable given the clarity benefit.

## Known limitations

- Net margins in the synthetic data are unrealistically high (~70% vs. real financial services at 20-30%). Expense and revenue generators are independent and not calibrated against industry ratios.
- No data quality validation step (no Great Expectations, no dbt tests). A production version would add row count checks, null assertions, and freshness monitoring.
- No Azure Data Factory pipeline. The "automation" story is told via Synapse views auto-reflecting raw file changes. At enterprise scale, ADF orchestration would be necessary for cross-system dependencies and error handling.