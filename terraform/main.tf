
# AWS provider configuration
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "ssh_allowed_cidr" {
  description = "Public IP address allowed to SSH into the EC2 instance, in CIDR notation"
  type        = string

  validation {
    condition     = can(cidrhost(var.ssh_allowed_cidr, 0))
    error_message = "Provide a valid CIDR range, such as your-public-ip/32."
  }
}

provider "aws" {
  region = "ap-south-1"
}

# Create our QKart VPC
resource "aws_vpc" "qkart_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "qkart-vpc"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}


# Create a public subnet
resource "aws_subnet" "qkart_public_subnet" {
  vpc_id                  = aws_vpc.qkart_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true

  tags = {
    Name        = "qkart-public-subnet"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}


# Create an Internet Gateway
resource "aws_internet_gateway" "qkart_igw" {
  vpc_id = aws_vpc.qkart_vpc.id

  tags = {
    Name        = "qkart-igw"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}

resource "aws_route_table" "qkart_public_rt" {
  vpc_id = aws_vpc.qkart_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.qkart_igw.id
  }

  tags = {
    Name        = "qkart-public-rt"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}

resource "aws_route_table_association" "qkart_public_rta" {
  subnet_id      = aws_subnet.qkart_public_subnet.id
  route_table_id = aws_route_table.qkart_public_rt.id
}

resource "aws_security_group" "qkart_sg" {
  name        = "qkart-security-group"
  description = "Security group for QKart EC2 instance"
  vpc_id      = aws_vpc.qkart_vpc.id

  # SSH access - only your IP
  ingress {
    description = "SSH from configured IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  # HTTP access - public website
  ingress {
    description     = "HTTP from ALB only"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.qkart_alb_sg.id]
  }

  # Kubernetes Traefik NodePort - HTTP from ALB only
  ingress {
    description     = "Kubernetes HTTP from ALB"
    from_port       = 30798
    to_port         = 30798
    protocol        = "tcp"
    security_groups = [aws_security_group.qkart_alb_sg.id]
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "qkart-sg"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}

resource "aws_instance" "qkart_server" {
  ami           = "ami-07a348a62693d5f3f"
  instance_type = "m7i-flex.large"

  subnet_id              = aws_subnet.qkart_public_subnet.id
  vpc_security_group_ids = [aws_security_group.qkart_sg.id]

  key_name = "qkart-key"

  root_block_device {
    volume_size = 25
    volume_type = "gp3"
  }

  tags = {
    Name        = "qkart-server"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}


# Create a second public subnet for ALB
resource "aws_subnet" "qkart_public_subnet_2" {
  vpc_id                  = aws_vpc.qkart_vpc.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "ap-south-1b"
  map_public_ip_on_launch = true

  tags = {
    Name        = "qkart-public-subnet-2"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}

# Associate second subnet with existing public route table
resource "aws_route_table_association" "qkart_public_rta_2" {
  subnet_id      = aws_subnet.qkart_public_subnet_2.id
  route_table_id = aws_route_table.qkart_public_rt.id
}


resource "aws_security_group" "qkart_alb_sg" {
  name        = "qkart-alb-security-group"
  description = "Allow HTTP traffic to QKart Application Load Balancer"
  vpc_id      = aws_vpc.qkart_vpc.id

  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  # Temporary HTTP access for Kubernetes testing
  ingress {
    description = "Temporary Kubernetes test listener"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "qkart-alb-sg"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}


resource "aws_lb_target_group" "qkart_tg" {
  name     = "qkart-target-group"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.qkart_vpc.id

  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name        = "qkart-target-group"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}


resource "aws_lb" "qkart_alb" {
  name               = "qkart-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.qkart_alb_sg.id]

  subnets = [
    aws_subnet.qkart_public_subnet.id,
    aws_subnet.qkart_public_subnet_2.id
  ]

  ip_address_type = "ipv4"

  tags = {
    Name        = "qkart-alb"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}

resource "aws_lb_listener" "qkart_http_listener" {
  load_balancer_arn = aws_lb.qkart_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.qkart_k8s_tg.arn
  }
}

resource "aws_lb_target_group_attachment" "qkart_attachment" {
  target_group_arn = aws_lb_target_group.qkart_tg.arn
  target_id        = aws_instance.qkart_server.id
  port             = 80
}

# Kubernetes Target Group
resource "aws_lb_target_group" "qkart_k8s_tg" {
  name        = "qkart-k8s-tg"
  port        = 30798
  protocol    = "HTTP"
  vpc_id      = aws_vpc.qkart_vpc.id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name        = "qkart-k8s-target-group"
    Environment = "Dev"
    Project     = "QKart-DevOps"
  }
}

# Register EC2 instance with Kubernetes Target Group
resource "aws_lb_target_group_attachment" "qkart_k8s_attachment" {
  target_group_arn = aws_lb_target_group.qkart_k8s_tg.arn
  target_id        = aws_instance.qkart_server.id
  port             = 30798
}

# Temporary ALB Listener for Kubernetes Testing
resource "aws_lb_listener" "qkart_k8s_test_listener" {
  load_balancer_arn = aws_lb.qkart_alb.arn
  port              = 8080
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.qkart_k8s_tg.arn
  }
}