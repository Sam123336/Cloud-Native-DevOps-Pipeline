# EC2-Based SupportBro Infrastructure with Puppet & Nagios
# Simplified deployment without EKS

################################################################################
# Local Variables
################################################################################

locals {
  name_ec2   = var.project_name
  region     = var.aws_region
  vpc_cidr   = var.vpc_cidr
  
  tags = merge(
    var.tags,
    {
      Environment = var.environment
      Project     = "SupportBro-EC2"
      ManagedBy   = "Terraform"
    }
  )
}

################################################################################
# VPC Module
################################################################################

module "vpc_ec2" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${local.name_ec2}-vpc"
  cidr = local.vpc_cidr

  azs             = ["${var.aws_region}a", "${var.aws_region}b"]
  public_subnets  = [cidrsubnet(local.vpc_cidr, 8, 0), cidrsubnet(local.vpc_cidr, 8, 1)]
  private_subnets = [cidrsubnet(local.vpc_cidr, 8, 10), cidrsubnet(local.vpc_cidr, 8, 11)]

  enable_nat_gateway   = true
  single_nat_gateway   = true
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = local.tags
}

################################################################################
# Security Groups
################################################################################

# Web Server Security Group
resource "aws_security_group" "web_server" {
  name        = "${local.name_ec2}-web-server-sg"
  description = "Security group for web servers"
  vpc_id      = module.vpc_ec2.vpc_id

  # HTTP
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow HTTP from anywhere"
  }

  # HTTPS
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow HTTPS from anywhere"
  }

  # Backend API
  ingress {
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow Backend API"
  }

  # Frontend Dev Server
  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow Frontend"
  }

  # SSH from anywhere (you can restrict this to your IP)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "SSH access"
  }

  # Puppet agent communication
  ingress {
    from_port   = 8140
    to_port     = 8140
    protocol    = "tcp"
    cidr_blocks = [local.vpc_cidr]
    description = "Puppet agent to master"
  }

  # Allow all outbound
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.tags, { Name = "${local.name_ec2}-web-server-sg" })
}

# Puppet Master Security Group
resource "aws_security_group" "puppet_master" {
  name        = "${local.name_ec2}-puppet-master-sg"
  description = "Security group for Puppet master"
  vpc_id      = module.vpc_ec2.vpc_id

  # Puppet master port
  ingress {
    from_port   = 8140
    to_port     = 8140
    protocol    = "tcp"
    cidr_blocks = [local.vpc_cidr]
    description = "Puppet agent connections"
  }

  # SSH
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "SSH access"
  }

  # Nagios web interface
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Nagios web UI"
  }

  # Allow all outbound
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.tags, { Name = "${local.name_ec2}-puppet-master-sg" })
}

################################################################################
# SSH Key Pair
################################################################################

resource "aws_key_pair" "deployer" {
  key_name   = "${local.name_ec2}-deployer-key"
  public_key = file(var.ssh_public_key_path)

  tags = local.tags
}

################################################################################
# EC2 Instances
################################################################################

# Puppet Master & Nagios Server
resource "aws_instance" "puppet_master" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.puppet_master_instance_type
  subnet_id              = module.vpc_ec2.public_subnets[0]
  vpc_security_group_ids = [aws_security_group.puppet_master.id]
  key_name               = aws_key_pair.deployer.key_name

  associate_public_ip_address = true

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
  }

  user_data = templatefile("${path.module}/user-data/puppet-master.sh", {
    hostname = "puppet-master"
  })

  tags = merge(local.tags, {
    Name = "${local.name_ec2}-puppet-master"
    Role = "puppet-master"
  })
}

# Web Server 1 (Puppet Slave)
resource "aws_instance" "web_server_1" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.web_server_instance_type
  subnet_id              = module.vpc_ec2.public_subnets[0]
  vpc_security_group_ids = [aws_security_group.web_server.id]
  key_name               = aws_key_pair.deployer.key_name

  associate_public_ip_address = true

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = templatefile("${path.module}/user-data/web-server.sh", {
    hostname       = "web-server-1"
    puppet_master  = aws_instance.puppet_master.private_ip
    nagios_server  = aws_instance.puppet_master.private_ip
  })

  depends_on = [aws_instance.puppet_master]

  tags = merge(local.tags, {
    Name = "${local.name_ec2}-web-server-1"
    Role = "web-server"
  })
}

# Web Server 2 (Puppet Slave) - High Availability
resource "aws_instance" "web_server_2" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.web_server_instance_type
  subnet_id              = module.vpc_ec2.public_subnets[1]
  vpc_security_group_ids = [aws_security_group.web_server.id]
  key_name               = aws_key_pair.deployer.key_name

  associate_public_ip_address = true

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = templatefile("${path.module}/user-data/web-server.sh", {
    hostname       = "web-server-2"
    puppet_master  = aws_instance.puppet_master.private_ip
    nagios_server  = aws_instance.puppet_master.private_ip
  })

  depends_on = [aws_instance.puppet_master]

  tags = merge(local.tags, {
    Name = "${local.name_ec2}-web-server-2"
    Role = "web-server"
  })
}

################################################################################
# Application Load Balancer
################################################################################

resource "aws_lb" "web" {
  name               = "${local.name_ec2}-web-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.web_server.id]
  subnets            = module.vpc_ec2.public_subnets

  enable_deletion_protection = false

  tags = merge(local.tags, { Name = "${local.name_ec2}-web-alb" })
}

# Target Group for Backend
resource "aws_lb_target_group" "backend" {
  name     = "${local.name_ec2}-backend-tg"
  port     = 5000
  protocol = "HTTP"
  vpc_id   = module.vpc_ec2.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/api/health"
    port                = "5000"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = local.tags
}

# Target Group for Frontend
resource "aws_lb_target_group" "frontend" {
  name     = "${local.name_ec2}-frontend-tg"
  port     = 3000
  protocol = "HTTP"
  vpc_id   = module.vpc_ec2.vpc_id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/"
    port                = "3000"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = local.tags
}

# Register instances to target groups
resource "aws_lb_target_group_attachment" "backend_1" {
  target_group_arn = aws_lb_target_group.backend.arn
  target_id        = aws_instance.web_server_1.id
  port             = 5000
}

resource "aws_lb_target_group_attachment" "backend_2" {
  target_group_arn = aws_lb_target_group.backend.arn
  target_id        = aws_instance.web_server_2.id
  port             = 5000
}

resource "aws_lb_target_group_attachment" "frontend_1" {
  target_group_arn = aws_lb_target_group.frontend.arn
  target_id        = aws_instance.web_server_1.id
  port             = 3000
}

resource "aws_lb_target_group_attachment" "frontend_2" {
  target_group_arn = aws_lb_target_group.frontend.arn
  target_id        = aws_instance.web_server_2.id
  port             = 3000
}

# Listener for Frontend (Port 80)
resource "aws_lb_listener" "frontend" {
  load_balancer_arn = aws_lb.web.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontend.arn
  }
}

# Listener for Backend API (Port 5000)
resource "aws_lb_listener" "backend" {
  load_balancer_arn = aws_lb.web.arn
  port              = "5000"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.backend.arn
  }
}

################################################################################
# Data Sources
################################################################################

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_caller_identity" "current" {}
