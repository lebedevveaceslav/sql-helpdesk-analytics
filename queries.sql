-- SQL Helpdesk Analytics
-- SQLite-compatible portfolio queries.

-- 1. Overall helpdesk KPIs
SELECT
    COUNT(*) AS total_tickets,
    SUM(CASE WHEN status = 'Resolved' THEN 1 ELSE 0 END) AS resolved_tickets,
    SUM(CASE WHEN status <> 'Resolved' THEN 1 ELSE 0 END) AS open_backlog,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN status = 'Resolved' AND resolution_minutes <= sla_minutes THEN 1
                ELSE 0
            END
        ) / NULLIF(SUM(CASE WHEN status = 'Resolved' THEN 1 ELSE 0 END), 0),
        1
    ) AS sla_compliance_pct,
    ROUND(AVG(CASE WHEN status = 'Resolved' THEN resolution_minutes END), 1)
        AS avg_resolution_minutes
FROM tickets;

-- 2. Ticket volume by category
SELECT
    c.name AS category,
    COUNT(*) AS ticket_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_total
FROM tickets t
JOIN categories c ON c.category_id = t.category_id
GROUP BY c.name
ORDER BY ticket_count DESC, category;

-- 3. SLA compliance by priority
SELECT
    priority,
    COUNT(*) AS resolved_tickets,
    SUM(CASE WHEN resolution_minutes <= sla_minutes THEN 1 ELSE 0 END) AS within_sla,
    ROUND(
        100.0 * SUM(CASE WHEN resolution_minutes <= sla_minutes THEN 1 ELSE 0 END)
        / COUNT(*),
        1
    ) AS sla_compliance_pct,
    ROUND(AVG(resolution_minutes), 1) AS avg_resolution_minutes
FROM tickets
WHERE status = 'Resolved'
GROUP BY priority
ORDER BY
    CASE priority
        WHEN 'Critical' THEN 1
        WHEN 'High' THEN 2
        WHEN 'Medium' THEN 3
        WHEN 'Low' THEN 4
    END;

-- 4. Technician workload and SLA performance using a CTE
WITH technician_metrics AS (
    SELECT
        technician_id,
        COUNT(*) AS assigned_tickets,
        SUM(CASE WHEN status = 'Resolved' THEN 1 ELSE 0 END) AS resolved_tickets,
        SUM(
            CASE
                WHEN status = 'Resolved' AND resolution_minutes <= sla_minutes THEN 1
                ELSE 0
            END
        ) AS within_sla,
        ROUND(AVG(CASE WHEN status = 'Resolved' THEN resolution_minutes END), 1)
            AS avg_resolution_minutes
    FROM tickets
    GROUP BY technician_id
)
SELECT
    tech.name AS technician,
    tech.support_level,
    tm.assigned_tickets,
    tm.resolved_tickets,
    ROUND(100.0 * tm.within_sla / NULLIF(tm.resolved_tickets, 0), 1)
        AS sla_compliance_pct,
    tm.avg_resolution_minutes
FROM technician_metrics tm
JOIN technicians tech ON tech.technician_id = tm.technician_id
ORDER BY tm.assigned_tickets DESC, technician;

-- 5. Backlog: unresolved high-impact tickets and current age
SELECT
    t.ticket_id,
    t.title,
    c.name AS category,
    t.priority,
    t.status,
    tech.name AS technician,
    CAST(julianday('2026-08-11') - julianday(t.opened_at) AS INTEGER) AS age_days
FROM tickets t
JOIN categories c ON c.category_id = t.category_id
JOIN technicians tech ON tech.technician_id = t.technician_id
WHERE t.status <> 'Resolved'
  AND t.priority IN ('High', 'Critical')
ORDER BY age_days DESC, t.ticket_id;

-- 6. Category resolution performance
SELECT
    c.name AS category,
    COUNT(*) AS resolved_tickets,
    ROUND(AVG(t.resolution_minutes), 1) AS avg_resolution_minutes,
    ROUND(
        100.0 * SUM(CASE WHEN t.resolution_minutes <= t.sla_minutes THEN 1 ELSE 0 END)
        / COUNT(*),
        1
    ) AS sla_compliance_pct
FROM tickets t
JOIN categories c ON c.category_id = t.category_id
WHERE t.status = 'Resolved'
GROUP BY c.name
ORDER BY avg_resolution_minutes DESC;

-- 7. Monthly ticket trend with month-over-month change (window function)
WITH monthly AS (
    SELECT
        substr(opened_at, 1, 7) AS month,
        COUNT(*) AS tickets_opened
    FROM tickets
    GROUP BY substr(opened_at, 1, 7)
)
SELECT
    month,
    tickets_opened,
    LAG(tickets_opened) OVER (ORDER BY month) AS previous_month,
    tickets_opened - LAG(tickets_opened) OVER (ORDER BY month) AS change_vs_previous
FROM monthly
ORDER BY month;

-- 8. Most frequent issue types
SELECT
    title,
    COUNT(*) AS occurrences,
    ROUND(AVG(CASE WHEN status = 'Resolved' THEN resolution_minutes END), 1)
        AS avg_resolution_minutes
FROM tickets
GROUP BY title
HAVING COUNT(*) >= 2
ORDER BY occurrences DESC, avg_resolution_minutes DESC;
