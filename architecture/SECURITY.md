# Security Group Design
- **alb-sg:** Allows inbound HTTP (80) from the internet (0.0.0.0/0).
- **app-tier-sg:** Blocks the internet entirely. Only allows inbound HTTP (80) from the `alb-sg`.
- **data-tier-sg:** Deepest level of isolation. Only allows inbound MySQL (3306) and PostgreSQL (5432) traffic originating strictly from the `app-tier-sg`.
