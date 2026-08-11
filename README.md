# SQL Helpdesk Analytics

A portfolio project that models a small IT helpdesk in SQLite and uses SQL to analyse ticket volume, SLA performance, technician workload and unresolved incidents.

> **Data note:** all records in this repository are synthetic and created only for portfolio/demo purposes.

## Why I built this

My background includes operational coordination, incident handling, reporting and process improvement. I built this project to demonstrate how those skills translate into IT support and data analysis using relational databases and SQL.

## Business questions

The analysis answers practical service-desk questions:

1. How many tickets are resolved and how large is the current backlog?
2. What percentage of resolved tickets meet SLA?
3. Which categories create the most support demand?
4. Which priorities have the weakest SLA performance?
5. How is workload distributed across technicians?
6. Which unresolved high-impact tickets are ageing?
7. How does ticket volume change month by month?
8. Which issue types appear repeatedly?

## Tech stack

- SQLite
- SQL
- Python 3
- CSV
- Relational data modelling

## SQL concepts demonstrated

- `JOIN`
- `GROUP BY`
- `CASE`
- aggregate functions (`COUNT`, `AVG`, `SUM`)
- Common Table Expressions (`WITH`)
- window functions (`LAG`, `SUM() OVER`)
- conditional SLA calculations
- filtering and ordering
- indexes
- foreign keys and relational constraints

## Project structure

```text
sql-helpdesk-analytics/
├── README.md
├── schema.sql
├── queries.sql
├── setup_database.py
├── run_analysis.py
├── .gitignore
├── data/
│   ├── categories.csv
│   ├── technicians.csv
│   └── tickets.csv
└── output/
    └── analysis_results.md
```

## Data model

The project contains three related tables:

- `tickets` — service desk incidents and requests;
- `categories` — Access, Network, Software, Hardware and Email;
- `technicians` — assigned support staff and support level.

Relationships:

```text
categories 1 ───< tickets >─── 1 technicians
```

The `tickets` table also includes priority, status, SLA target and resolution time.

## Current demo results

The synthetic dataset contains **72 tickets**, of which **59 are resolved** and **13 remain in the backlog**.

| KPI | Result |
|---|---:|
| Total tickets | 72 |
| Resolved tickets | 59 |
| Open backlog | 13 |
| SLA compliance | 54.2% |
| Average resolution time | 235.2 min |

### Ticket volume by category

| Category | Tickets |
|---|---:|
| Network | 23 |
| Software | 15 |
| Access | 12 |
| Email | 11 |
| Hardware | 11 |

### SLA compliance by priority

| Priority | Resolved | SLA compliance | Avg. resolution |
|---|---:|---:|---:|
| Critical | 7 | 14.3% | 83.3 min |
| High | 14 | 64.3% | 119.1 min |
| Medium | 25 | 60.0% | 229.2 min |
| Low | 13 | 53.8% | 453.5 min |

The intentionally imperfect synthetic dataset creates a realistic analytical problem: the overall SLA rate is weak, with **Critical tickets showing the largest service-risk signal**.

## Example SQL

### Technician workload and SLA performance with a CTE

```sql
WITH technician_metrics AS (
    SELECT
        technician_id,
        COUNT(*) AS assigned_tickets,
        SUM(CASE WHEN status = 'Resolved' THEN 1 ELSE 0 END) AS resolved_tickets,
        SUM(
            CASE
                WHEN status = 'Resolved'
                 AND resolution_minutes <= sla_minutes
                THEN 1 ELSE 0
            END
        ) AS within_sla
    FROM tickets
    GROUP BY technician_id
)
SELECT
    tech.name,
    tech.support_level,
    tm.assigned_tickets,
    tm.resolved_tickets,
    ROUND(
        100.0 * tm.within_sla / NULLIF(tm.resolved_tickets, 0),
        1
    ) AS sla_compliance_pct
FROM technician_metrics tm
JOIN technicians tech
  ON tech.technician_id = tm.technician_id
ORDER BY tm.assigned_tickets DESC;
```

More examples are available in [`queries.sql`](queries.sql), including backlog ageing and a month-over-month trend using `LAG()`.

## How to run

Requirements: Python 3 with SQLite support (included in standard Python).

Create the database:

```bash
python setup_database.py
```

Run the analysis:

```bash
python run_analysis.py
```

The first command creates `helpdesk.db`. The second prints selected analyses and writes the same results to:

```text
output/analysis_results.md
```

You can also open `helpdesk.db` in **DB Browser for SQLite** and run the queries from `queries.sql` manually.

## What this project demonstrates

- designing a simple relational database;
- importing structured CSV data into SQLite;
- writing SQL for real operational questions;
- calculating SLA and service-desk KPIs;
- analysing backlog and technician workload;
- using CTEs and window functions;
- translating query results into operational conclusions.

## Next improvements

- build a Power BI or Streamlit dashboard;
- add first-response-time and escalation metrics;
- model departments/users as separate tables;
- add automated SQL tests;
- create a PostgreSQL version of the database.
