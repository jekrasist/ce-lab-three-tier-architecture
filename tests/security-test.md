# Security Isolation Verification
Attempted to connect directly to the database IP (10.0.21.10) on port 3306 from the local machine using `nc -zv`. 
Result: Connection timed out. The Data Tier is successfully isolated in a private subnet and protected by the data-tier-sg.
