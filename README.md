# Lab M3.04 - Deploy 3-Tier Application Architecture

## Architecture Overview
This repository contains the Terraform configuration and documentation for a highly available, secure 3-tier web application deployed on AWS. 

## Reflection Questions

**1. Why 3-tier architecture?**
It provides modularity. You can update, scale, and secure the presentation, application, and data layers completely independently of one another.

**2. Security considerations**
The architecture uses strict Security Group chaining. The database only trusts the app servers, and the app servers only trust the load balancer. The instances sit in private subnets and use a NAT Gateway for safe outbound updates.

**3. Traffic flow explanation**
User -> Internet Gateway -> Application Load Balancer -> App Server (Node.js) -> Database Server -> App Server -> ALB -> User.

**4. What happens if one availability zone fails?**
Because the ALB and App Servers are distributed across `us-east-1a` and `us-east-1b`, if AZ 'A' goes down, the ALB will simply stop routing traffic there and forward 100% of user requests to the surviving App Servers in AZ 'B'.

**5. Future improvements**
- Replace the EC2 database placeholder with a managed Amazon RDS Multi-AZ deployment.
- Place the Application Tier in an Auto Scaling Group to automatically add/remove servers based on CPU load.
