provider "aws" { 
  region = "us-east-1" 
}

# --- 1. NETWORKING ---
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  tags = { 
    Name = "3-tier-vpc" 
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
}

# Tier 1: Public Subnets (For ALB)
resource "aws_subnet" "public_a" { 
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true
  tags = { 
    Name = "public-subnet-1a" 
  } 
}

resource "aws_subnet" "public_b" { 
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true
  tags = { 
    Name = "public-subnet-1b" 
  } 
}

# Tier 2: App Subnets (Private)
resource "aws_subnet" "app_a" { 
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.11.0/24"
  availability_zone = "us-east-1a"
  tags = { 
    Name = "app-subnet-1a" 
  } 
}

resource "aws_subnet" "app_b" { 
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.12.0/24"
  availability_zone = "us-east-1b"
  tags = { 
    Name = "app-subnet-1b" 
  } 
}

# Tier 3: Data Subnets (Private)
resource "aws_subnet" "data_a" { 
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.21.0/24"
  availability_zone = "us-east-1a"
  tags = { 
    Name = "data-subnet-1a" 
  } 
}

resource "aws_subnet" "data_b" { 
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.22.0/24"
  availability_zone = "us-east-1b"
  tags = { 
    Name = "data-subnet-1b" 
  } 
}

# NAT Gateway for App & DB tiers
resource "aws_eip" "nat" { 
  domain = "vpc" 
}

resource "aws_nat_gateway" "nat_gw" { 
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public_a.id 
}

# Routing
resource "aws_route_table" "public_rt" { 
  vpc_id = aws_vpc.main.id
  route { 
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id 
  } 
}

resource "aws_route_table" "private_rt" { 
  vpc_id = aws_vpc.main.id
  route { 
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat_gw.id 
  } 
}

resource "aws_route_table_association" "pub_a" { 
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public_rt.id 
}

resource "aws_route_table_association" "pub_b" { 
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public_rt.id 
}

resource "aws_route_table_association" "app_a" { 
  subnet_id      = aws_subnet.app_a.id
  route_table_id = aws_route_table.private_rt.id 
}

resource "aws_route_table_association" "app_b" { 
  subnet_id      = aws_subnet.app_b.id
  route_table_id = aws_route_table.private_rt.id 
}

resource "aws_route_table_association" "data_a" { 
  subnet_id      = aws_subnet.data_a.id
  route_table_id = aws_route_table.private_rt.id 
}

resource "aws_route_table_association" "data_b" { 
  subnet_id      = aws_subnet.data_b.id
  route_table_id = aws_route_table.private_rt.id 
}

# --- 2. SECURITY GROUPS ---
resource "aws_security_group" "alb_sg" {
  name   = "alb-sg"
  vpc_id = aws_vpc.main.id

  ingress { 
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] 
  }
  
  egress { 
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] 
  }
}

resource "aws_security_group" "app_sg" {
  name   = "app-tier-sg"
  vpc_id = aws_vpc.main.id

  ingress { 
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id] 
  }

  egress { 
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] 
  }
}

resource "aws_security_group" "data_sg" {
  name   = "data-tier-sg"
  vpc_id = aws_vpc.main.id

  ingress { 
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id] 
  }

  ingress { 
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id] 
  }

  egress { 
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] 
  }
}

# --- 3. TIER 1: ALB ---
resource "aws_lb" "web_alb" {
  name               = "tier1-alb"
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = [aws_subnet.public_a.id, aws_subnet.public_b.id]
}

resource "aws_lb_target_group" "app_tg" {
  name     = "app-tier-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  
  health_check { 
    path     = "/health"
    interval = 15 
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.web_alb.arn
  port              = "80"
  
  default_action { 
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn 
  }
}

# --- 4. TIER 2: APP SERVERS ---
resource "aws_instance" "app_servers" {
  count                  = 4
  ami                    = "ami-0440d3b780d96b29d"
  instance_type          = "t3.micro"
  subnet_id              = count.index % 2 == 0 ? aws_subnet.app_a.id : aws_subnet.app_b.id
  vpc_security_group_ids = [aws_security_group.app_sg.id]
  
  user_data = <<-EOF
#!/bin/bash
yum update -y
yum install -y nodejs git
TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
INSTANCE_ID=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" -s http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" -s http://169.254.169.254/latest/meta-data/placement/availability-zone)
DB_HOST="10.0.21.10"
cat > /home/ec2-user/server.js <<'INNER_EOF'
const http = require('http');
const INSTANCE_ID = process.env.INSTANCE_ID || 'unknown';
const DB_HOST = process.env.DB_HOST || '10.0.21.10';
function queryDatabase() {
  return new Promise((resolve) => {
    setTimeout(() => { resolve({ users: 42, posts: 156, lastUpdate: new Date().toISOString() }); }, 100);
  });
}
const server = http.createServer(async (req, res) => {
  if (req.url === '/health') {
    res.writeHead(200, {'Content-Type': 'application/json'});
    res.end(JSON.stringify({ status: 'healthy', instance: INSTANCE_ID }));
    return;
  }
  const dbData = await queryDatabase();
  res.writeHead(200, {'Content-Type': 'text/html'});
  res.end(`
    <html>
    <body style="font-family: Arial; padding: 50px; background: #2c3e50; color: white; text-align: center;">
      <h1>🏗️ 3-Tier Architecture Demo</h1>
      <div style="background: rgba(255,255,255,0.1); padding: 20px; border-radius: 10px; margin: 10px;">
        <h3>Tier 2: App Server -> $${INSTANCE_ID}</h3>
      </div>
      <div style="background: rgba(0,0,0,0.3); padding: 20px; border-radius: 10px; margin: 10px;">
        <h3>Tier 3: Database Data (from $${DB_HOST})</h3>
        <p>Users: $${dbData.users} | Posts: $${dbData.posts}</p>
      </div>
    </body>
    </html>
  `);
});
server.listen(80, () => { console.log('App server running'); });
INNER_EOF
export INSTANCE_ID=$INSTANCE_ID
export DB_HOST=$DB_HOST
cd /home/ec2-user
nohup node server.js > app.log 2>&1 &
  EOF

  tags = { 
    Name = "app-server-${count.index}"
    Tier = "app" 
  }
}

resource "aws_lb_target_group_attachment" "app_attach" {
  count            = 4
  target_group_arn = aws_lb_target_group.app_tg.arn
  target_id        = aws_instance.app_servers[count.index].id
  port             = 80
}

# --- 5. TIER 3: DB PLACEHOLDER ---
resource "aws_instance" "db_server" {
  ami                    = "ami-0440d3b780d96b29d"
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.data_a.id
  private_ip             = "10.0.21.10"
  vpc_security_group_ids = [aws_security_group.data_sg.id]
  
  user_data = <<-EOF
#!/bin/bash
yum update -y
yum install -y nc
while true; do echo -e "HTTP/1.1 200 OK\n\n{\"status\":\"db_healthy\"}" | nc -l 3306; done &
while true; do echo -e "HTTP/1.1 200 OK\n\n{\"status\":\"db_healthy\"}" | nc -l 5432; done &
  EOF

  tags = { 
    Name = "database-1a"
    Tier = "data" 
  }
}

output "alb_dns_name" { 
  value = aws_lb.web_alb.dns_name 
}
