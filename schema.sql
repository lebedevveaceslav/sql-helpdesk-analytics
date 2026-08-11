PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS technicians;

CREATE TABLE technicians (
    technician_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    support_level TEXT NOT NULL
);

CREATE TABLE categories (
    category_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL UNIQUE
);

CREATE TABLE tickets (
    ticket_id INTEGER PRIMARY KEY,
    opened_at TEXT NOT NULL,
    resolved_at TEXT,
    title TEXT NOT NULL,
    category_id INTEGER NOT NULL,
    priority TEXT NOT NULL CHECK (priority IN ('Low','Medium','High','Critical')),
    status TEXT NOT NULL CHECK (status IN ('Open','In Progress','Resolved')),
    technician_id INTEGER NOT NULL,
    resolution_minutes INTEGER,
    sla_minutes INTEGER NOT NULL CHECK (sla_minutes > 0),
    FOREIGN KEY (category_id) REFERENCES categories(category_id),
    FOREIGN KEY (technician_id) REFERENCES technicians(technician_id)
);

CREATE INDEX idx_tickets_status ON tickets(status);
CREATE INDEX idx_tickets_priority ON tickets(priority);
CREATE INDEX idx_tickets_category ON tickets(category_id);
CREATE INDEX idx_tickets_technician ON tickets(technician_id);
