# 3-Tier Architecture Design
Our architecture is separated into three distinct layers:
1. **Presentation Tier (Public):** An Application Load Balancer spanning two public subnets.
2. **Application Tier (Private):** 4 Node.js EC2 instances spanning two private subnets.
3. **Data Tier (Private):** 1 simulated database instance in a dedicated private subnet.

**Why separate application and database tiers?**
Separation of concerns and security. If the application tier is compromised, the attacker still doesn't have direct access to the database. It also allows us to scale the web servers independently of the database hardware.
