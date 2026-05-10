resource "aws_vpc" "muchtodo_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "muchtodo-vpc"
  }
}

resource "aws_subnet" "public_subnet_1" {
  vpc_id                  = aws_vpc.muchtodo_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet-1"
  }
}

resource "aws_subnet" "public_subnet_2" {
  vpc_id                  = aws_vpc.muchtodo_vpc.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true

  tags = {
    Name = "public-subnet-2"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.muchtodo_vpc.id

  tags = {
    Name = "muchtodo-igw"
  }
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.muchtodo_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "public-route-table"
  }
}

resource "aws_route_table_association" "subnet1_assoc" {
  subnet_id      = aws_subnet.public_subnet_1.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "subnet2_assoc" {
  subnet_id      = aws_subnet.public_subnet_2.id
  route_table_id = aws_route_table.public_rt.id
}
resource "aws_security_group" "alb_sg" {
  name        = "muchtodo-alb-sg"
  description = "Security group for ALB"
  vpc_id      = aws_vpc.muchtodo_vpc.id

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

  tags = {
    Name = "muchtodo-alb-sg"
  }
}


resource "aws_security_group" "ec2_sg" {
  name        = "muchtodo-ec2-sg"
  description = "Security group for EC2 instances"
  vpc_id      = aws_vpc.muchtodo_vpc.id

  ingress {
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  ingress {
    from_port   = 22
    to_port     = 22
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
    Name = "muchtodo-ec2-sg"
  }
}

resource "aws_instance" "app_server_1" {
  ami                    = "ami-0c02fb55956c7d316"
  instance_type          = "t3.small"
  subnet_id              = aws_subnet.public_subnet_1.id
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]
  key_name               = "muchtodo-key-new"

  tags = {
    Name = "muchtodo-server-1"
  }
}

resource "aws_instance" "app_server_2" {
  ami                    = "ami-0c02fb55956c7d316"
  instance_type          = "t3.small"
  subnet_id              = aws_subnet.public_subnet_2.id
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]
  key_name               = "muchtodo-key-new"

  tags = {
    Name = "muchtodo-server-2"
  }
}

resource "aws_lb" "muchtodo_alb" {
  name               = "muchtodo-alb-tf"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]

  subnets = [
    aws_subnet.public_subnet_1.id,
    aws_subnet.public_subnet_2.id
  ]

  tags = {
    Name = "muchtodo-alb-tf"
  }
}

resource "aws_lb_target_group" "muchtodo_tg" {
  name     = "muchtodo-target-group"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = aws_vpc.muchtodo_vpc.id

  health_check {
    path                = "/ping"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "muchtodo-target-group"
  }
}

resource "aws_lb_listener" "http_listener" {
  load_balancer_arn = aws_lb.muchtodo_alb.arn
  port              = 80
  protocol          = "HTTP"


  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.muchtodo_tg.arn
  }
}

resource "aws_lb_target_group_attachment" "server1_attach" {
  target_group_arn = aws_lb_target_group.muchtodo_tg.arn
  target_id        = aws_instance.app_server_1.id
  port             = 8080
}

resource "aws_lb_target_group_attachment" "server2_attach" {
  target_group_arn = aws_lb_target_group.muchtodo_tg.arn
  target_id        = aws_instance.app_server_2.id
  port             = 8080
}
