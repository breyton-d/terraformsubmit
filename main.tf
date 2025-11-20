terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# ------------------------
# DATA SOURCES FOR NETWORKING
# ------------------------
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# ------------------------
# ECS CLUSTER
# ------------------------
resource "aws_ecs_cluster" "class_cluster" {
  name = "class-ecs-cluster"
}

# ------------------------
# IAM ROLE (LabRole)
# ------------------------
data "aws_iam_role" "labrole" {
  name = "LabRole"
}

# ------------------------
# ECS TASK DEFINITION
# ------------------------
resource "aws_ecs_task_definition" "class_task" {
  family                   = "class-api-task"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = 256
  memory                   = 512
#  execution_role_arn       = data.aws_iam_role.labrole.arn

  container_definitions = jsonencode([
    {
      name      = "class-api"
      image     = "bubbaj/class-api-it4200-2025-fall:20.6.0"
      essential = true
      portMappings = [
        {
          containerPort = 8000
          hostPort = 8000
          protocol      = "tcp"
        }
      ]
    }
  ])
}

# ------------------------
# SECURITY GROUP (ALB)
# ------------------------
resource "aws_security_group" "alb_sg" {
  name        = "class-api-alb-sg"
  description = "Allow HTTP traffic"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 8000
    to_port     = 8000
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

# ------------------------
# APPLICATION LOAD BALANCER
# ------------------------
#resource "aws_lb" "api_alb" {
#  name               = "class-api-alb"
#  internal           = false
#  load_balancer_type = "application"
#  security_groups    = [aws_security_group.alb_sg.id]
#  subnets            = data.aws_subnets.default.ids
#}

# ------------------------
# TARGET GROUP
# ------------------------
#resource "aws_lb_target_group" "api_tg" {
#  name        = "class-api-tg"
#  port        = 8080
#  protocol    = "HTTP"
#  vpc_id      = data.aws_vpc.default.id
#  target_type = "ip"

#  health_check {
#    path                = "/"
#    protocol            = "HTTP"
#    matcher             = "200-399"
#    interval            = 15
#    timeout             = 5
#    healthy_threshold   = 2
#    unhealthy_threshold = 2
#  }
#}

# ------------------------
# LISTENER
# ------------------------
#resource "aws_lb_listener" "http" {
#  load_balancer_arn = aws_lb.api_alb.arn
#  port              = 80
#  protocol          = "HTTP"

#  default_action {
#    type             = "forward"
#    target_group_arn = aws_lb_target_group.api_tg.arn
#  }
#}

# ------------------------
# ECS SERVICE
# ------------------------
resource "aws_ecs_service" "class_service" {
  name            = "class-api-service"
  cluster         = aws_ecs_cluster.class_cluster.id
  task_definition = aws_ecs_task_definition.class_task.arn
  launch_type     = "FARGATE"
  desired_count   = 1

  network_configuration {
    subnets          = data.aws_subnets.default.ids
    assign_public_ip = true
    security_groups  = [aws_security_group.alb_sg.id]
  }
}
#  load_balancer {
#    target_group_arn = aws_lb_target_group.api_tg.arn
#    container_name   = "class-api"
#    container_port   = 8080
#  }

#  depends_on = [aws_lb_listener.http]
#}

# ------------------------
# OUTPUTS
# ------------------------
output "ecs_service_name" {
  value = aws_ecs_service.class_service.name
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.class_cluster.name
}

#output "alb_dns_name" {
#  value = aws_lb.api_alb.dns_name
#}
