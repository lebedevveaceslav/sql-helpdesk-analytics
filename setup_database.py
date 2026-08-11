from pathlib import Path
import csv
import sqlite3

BASE = Path(__file__).parent
DB_PATH = BASE / "helpdesk.db"
DATA_DIR = BASE / "data"

def load_csv(path):
    with open(path, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))

def main():
    if DB_PATH.exists():
        DB_PATH.unlink()

    conn = sqlite3.connect(DB_PATH)
    conn.execute("PRAGMA foreign_keys = ON;")
    conn.executescript((BASE / "schema.sql").read_text(encoding="utf-8"))

    technicians = load_csv(DATA_DIR / "technicians.csv")
    categories = load_csv(DATA_DIR / "categories.csv")
    tickets = load_csv(DATA_DIR / "tickets.csv")

    conn.executemany(
        "INSERT INTO technicians (technician_id, name, support_level) VALUES (?, ?, ?)",
        [(int(r["technician_id"]), r["name"], r["support_level"]) for r in technicians]
    )

    conn.executemany(
        "INSERT INTO categories (category_id, name) VALUES (?, ?)",
        [(int(r["category_id"]), r["name"]) for r in categories]
    )

    conn.executemany(
        """INSERT INTO tickets (
            ticket_id, opened_at, resolved_at, title, category_id, priority,
            status, technician_id, resolution_minutes, sla_minutes
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
        [
            (
                int(r["ticket_id"]),
                r["opened_at"],
                r["resolved_at"] or None,
                r["title"],
                int(r["category_id"]),
                r["priority"],
                r["status"],
                int(r["technician_id"]),
                int(r["resolution_minutes"]) if r["resolution_minutes"] else None,
                int(r["sla_minutes"]),
            )
            for r in tickets
        ],
    )

    conn.commit()
    ticket_count = conn.execute("SELECT COUNT(*) FROM tickets").fetchone()[0]
    resolved_count = conn.execute(
        "SELECT COUNT(*) FROM tickets WHERE status = 'Resolved'"
    ).fetchone()[0]
    print(f"Created {DB_PATH.name}: {ticket_count} tickets, {resolved_count} resolved.")
    conn.close()

if __name__ == "__main__":
    main()
