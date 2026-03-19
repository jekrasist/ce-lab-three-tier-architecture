# Network & Routing Design
- **Public Subnets:** Route outbound traffic through an Internet Gateway (IGW).
- **Private Subnets (App & Data):** Route outbound internet traffic (for downloading updates/packages) through a NAT Gateway located in the public subnet. They have no direct inbound path from the internet.
