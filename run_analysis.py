from pathlib import Path
import sqlite3

BASE = Path(__file__).parent
DB_PATH = BASE / "helpdesk.db"
OUTPUT = BASE / "output" / "analysis_results.md"

QUERIES = {
    "Overall KPIs": """
        SELECT
            COUNT(*) AS total_tickets,
            SUM(CASE WHEN status = 'Resolved' THEN 1 ELSE 0 END) AS resolved_tickets,
            SUM(CASE WHEN status <> 'Resolved' THEN 1 ELSE 0 END) AS open_backlog,
            ROUND(
                100.0 * SUM(CASE
                    WHEN status = 'Resolved' AND resolution_minutes <= sla_minutes THEN 1
                    ELSE 0 END
                ) / NULLIF(SUM(CASE WHEN status = 'Resolved' THEN 1 ELSE 0 END), 0),
                1
            ) AS sla_compliance_pct,
            ROUND(AVG(CASE WHEN status = 'Resolved' THEN resolution_minutes END), 1)
                AS avg_resolution_minutes
        FROM tickets
    """,
    "Tickets by category": """
        SELECT c.name AS category, COUNT(*) AS ticket_count
        FROM tickets t
        JOIN categories c ON c.category_id = t.category_id
        GROUP BY c.name
        ORDER BY ticket_count DESC, category
    """,
    "SLA by priority": """
        SELECT
            priority,
            COUNT(*) AS resolved_tickets,
            ROUND(
                100.0 * SUM(CASE WHEN resolution_minutes <= sla_minutes THEN 1 ELSE 0 END)
                / COUNT(*),
                1
            ) AS sla_compliance_pct,
            ROUND(AVG(resolution_minutes), 1) AS avg_resolution_minutes
        FROM tickets
        WHERE status = 'Resolved'
        GROUP BY priority
        ORDER BY CASE priority
            WHEN 'Critical' THEN 1 WHEN 'High' THEN 2
            WHEN 'Medium' THEN 3 WHEN 'Low' THEN 4 END
    """,
    "Technician performance": """
        WITH m AS (
            SELECT
                technician_id,
                COUNT(*) AS assigned,
                SUM(CASE WHEN status='Resolved' THEN 1 ELSE 0 END) AS resolved,
                SUM(CASE WHEN status='Resolved' AND resolution_minutes <= sla_minutes THEN 1 ELSE 0 END) AS within_sla
            FROM tickets
            GROUP BY technician_id
        )
        SELECT
            tech.name,
            tech.support_level,
            m.assigned,
            m.resolved,
            ROUND(100.0 * m.within_sla / NULLIF(m.resolved, 0), 1) AS sla_compliance_pct
        FROM m
        JOIN technicians tech ON tech.technician_id = m.technician_id
        ORDER BY m.assigned DESC, tech.name
    """,
}

def markdown_table(columns, rows):
    lines = [
        "| " + " | ".join(columns) + " |",
        "| " + " | ".join(["---"] * len(columns)) + " |",
    ]
    for row in rows:
        lines.append("| " + " | ".join("" if v is None else str(v) for v in row) + " |")
    return "\n".join(lines)

def main():
    if not DB_PATH.exists():
        raise SystemExit("Database not found. Run: python setup_database.py")

    conn = sqlite3.connect(DB_PATH)
    output = ["# Analysis Results", "", "Generated from the synthetic helpdesk dataset.", ""]

    for title, query in QUERIES.items():
        cur = conn.execute(query)
        rows = cur.fetchall()
        columns = [d[0] for d in cur.description]
        print(f"\n{title}")
        print(markdown_table(columns, rows))
        output.extend([f"## {title}", "", markdown_table(columns, rows), ""])

    OUTPUT.parent.mkdir(exist_ok=True)
    OUTPUT.write_text("\n".join(output), encoding="utf-8")
    print(f"\nSaved {OUTPUT.relative_to(BASE)}")
    conn.close()

if __name__ == "__main__":
    main()
