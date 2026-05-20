"""
Finance Analytics Project — Source Data Generator
Generates three CSVs simulating ERP, financial, and HR system exports:
  - revenue.csv     (daily revenue by business unit)
  - expenses.csv    (daily expenses by department)
  - headcount.csv   (monthly headcount by department)

The data has realistic patterns: growth trends, seasonality,
weekend effects, and occasional anomalies. Date range: Jan 2023 - Dec 2025.
"""

import csv
import random
from datetime import datetime, timedelta
from pathlib import Path

# Reproducibility
random.seed(42)

OUTPUT_DIR = Path(__file__).parent / "source_data"
OUTPUT_DIR.mkdir(exist_ok=True)

START_DATE = datetime(2023, 1, 1)
END_DATE = datetime(2025, 12, 31)

BUSINESS_UNITS = [
    "Consumer Banking",
    "Commercial Lending",
    "Wealth Management",
    "Insurance",
    "Capital Markets",
]

DEPARTMENTS = [
    "Engineering",
    "Sales",
    "Marketing",
    "Operations",
    "Finance",
    "HR",
    "Legal",
    "Compliance",
    "Customer Service",
]

EXPENSE_CATEGORIES = ["Salaries", "Software", "Travel", "Marketing", "Facilities", "Consulting"]

# ============================================================
# REVENUE GENERATION
# ============================================================
def generate_revenue():
    """Daily revenue per business unit with growth and seasonality."""
    rows = []
    bu_base_revenue = {
        "Consumer Banking":   45000,
        "Commercial Lending": 85000,
        "Wealth Management":  62000,
        "Insurance":          38000,
        "Capital Markets":   120000,
    }

    current = START_DATE
    day_index = 0
    while current <= END_DATE:
        days_since_start = (current - START_DATE).days
        # 8% annual growth, compounded daily
        growth_factor = (1 + 0.08 / 365) ** days_since_start

        # Q4 seasonality (Oct-Dec gets +15%)
        seasonal_factor = 1.15 if current.month in (10, 11, 12) else 1.0

        # Weekend effect — capital markets and consumer banking dip on weekends
        is_weekend = current.weekday() >= 5

        for bu in BUSINESS_UNITS:
            base = bu_base_revenue[bu]

            # Weekend dampening for certain BUs
            weekend_factor = 0.6 if (is_weekend and bu in ["Consumer Banking", "Capital Markets"]) else 1.0

            # Random noise +/- 12%
            noise = random.uniform(0.88, 1.12)

            # Occasional anomaly (2% chance): big day or rough day
            anomaly = 1.0
            if random.random() < 0.02:
                anomaly = random.choice([1.5, 0.6])

            revenue = base * growth_factor * seasonal_factor * weekend_factor * noise * anomaly

            rows.append({
                "transaction_date": current.strftime("%Y-%m-%d"),
                "business_unit": bu,
                "revenue_usd": round(revenue, 2),
                "transaction_count": random.randint(50, 500),
            })

        current += timedelta(days=1)
        day_index += 1

    return rows

# ============================================================
# EXPENSES GENERATION
# ============================================================
def generate_expenses():
    """Daily expenses by department and category."""
    rows = []
    dept_base_expense = {
        "Engineering":      35000,
        "Sales":            22000,
        "Marketing":        18000,
        "Operations":       25000,
        "Finance":          12000,
        "HR":                8000,
        "Legal":            14000,
        "Compliance":       16000,
        "Customer Service": 20000,
    }

    current = START_DATE
    while current <= END_DATE:
        days_since_start = (current - START_DATE).days
        # 5% annual cost inflation
        inflation = (1 + 0.05 / 365) ** days_since_start

        # Salaries paid biweekly (every 14 days)
        is_payroll_day = (days_since_start % 14 == 0)

        for dept in DEPARTMENTS:
            for category in EXPENSE_CATEGORIES:
                base = dept_base_expense[dept]

                # Category weighting
                if category == "Salaries":
                    if not is_payroll_day:
                        continue   # only book on payroll days
                    weight = 1.5
                elif category == "Software":
                    weight = 0.15
                elif category == "Travel":
                    weight = 0.08
                elif category == "Marketing":
                    weight = 0.4 if dept == "Marketing" else 0.05
                elif category == "Facilities":
                    weight = 0.12
                else:  # Consulting
                    weight = 0.10

                noise = random.uniform(0.85, 1.15)
                amount = base * weight * inflation * noise

                rows.append({
                    "expense_date": current.strftime("%Y-%m-%d"),
                    "department": dept,
                    "category": category,
                    "amount_usd": round(amount, 2),
                })

        current += timedelta(days=1)

    return rows

# ============================================================
# HEADCOUNT GENERATION
# ============================================================
def generate_headcount():
    """Monthly headcount snapshot per department with growth over time."""
    rows = []
    dept_base_headcount = {
        "Engineering":      120,
        "Sales":             85,
        "Marketing":         45,
        "Operations":        95,
        "Finance":           28,
        "HR":                18,
        "Legal":             22,
        "Compliance":        35,
        "Customer Service": 110,
    }

    current = START_DATE.replace(day=1)
    while current <= END_DATE:
        months_since_start = (current.year - 2023) * 12 + (current.month - 1)

        for dept in DEPARTMENTS:
            base = dept_base_headcount[dept]
            # Different growth rates per department
            if dept == "Engineering":
                growth_per_month = 1.015   # +1.5%/month
            elif dept in ("Compliance", "Legal"):
                growth_per_month = 1.008   # regulatory growth
            elif dept == "Customer Service":
                growth_per_month = 1.005
            else:
                growth_per_month = 1.003

            headcount = round(base * (growth_per_month ** months_since_start))

            rows.append({
                "snapshot_date": current.strftime("%Y-%m-01"),
                "department": dept,
                "headcount": headcount,
            })

        # Move to next month
        if current.month == 12:
            current = current.replace(year=current.year + 1, month=1)
        else:
            current = current.replace(month=current.month + 1)

    return rows

# ============================================================
# WRITE FILES
# ============================================================
def write_csv(filename, rows, fieldnames):
    filepath = OUTPUT_DIR / filename
    with open(filepath, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)
    return filepath, len(rows)

def main():
    print("Generating revenue data...")
    revenue_rows = generate_revenue()
    rev_path, rev_count = write_csv(
        "revenue.csv",
        revenue_rows,
        ["transaction_date", "business_unit", "revenue_usd", "transaction_count"],
    )
    print(f"  Wrote {rev_count:,} rows to {rev_path}")

    print("Generating expenses data...")
    expense_rows = generate_expenses()
    exp_path, exp_count = write_csv(
        "expenses.csv",
        expense_rows,
        ["expense_date", "department", "category", "amount_usd"],
    )
    print(f"  Wrote {exp_count:,} rows to {exp_path}")

    print("Generating headcount data...")
    headcount_rows = generate_headcount()
    hc_path, hc_count = write_csv(
        "headcount.csv",
        headcount_rows,
        ["snapshot_date", "department", "headcount"],
    )
    print(f"  Wrote {hc_count:,} rows to {hc_path}")

    print("\nDone! Three CSVs created in source_data/")
    print(f"Total rows: {rev_count + exp_count + hc_count:,}")

if __name__ == "__main__":
    main()