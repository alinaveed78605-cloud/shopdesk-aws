# ==============================================================================
# File       : modules/ecs/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Runs the chat screen and the API on Fargate, and loads the policy
#              into the database before the API starts.
# Tech Stack : Terraform, Amazon ECS on Fargate, CloudWatch Logs, IAM
# ==============================================================================

resource "aws_ecs_cluster" "this" {
  name = var.name
}

# lets the chat screen find the API by name instead of by address
resource "aws_service_discovery_http_namespace" "this" {
  name        = var.name
  description = "Names for containers that talk to each other"
}

resource "aws_cloudwatch_log_group" "chat" {
  name              = "/${var.name}/chat"
  retention_in_days = var.log_days
}

resource "aws_cloudwatch_log_group" "api" {
  name              = "/${var.name}/api"
  retention_in_days = var.log_days
}

locals {
  trust_ecs_tasks = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })

  # the API and the policy loader use the same image, settings and password
  api_environment = [
    { name = "AWS_REGION", value = var.region },
    { name = "CHAT_MODEL", value = var.chat_model },
    { name = "DB_HOST", value = var.db_address },
    { name = "DB_PORT", value = tostring(var.db_port) },
    { name = "DB_NAME", value = var.db_name },
    { name = "DB_USER", value = var.db_user },
  ]
  api_secrets = [
    { name = "DB_PASSWORD", valueFrom = "${var.db_secret_arn}:password::" },
  ]
}

# used by ECS itself: pull images, write logs, read the database password
resource "aws_iam_role" "execution" {
  name               = "${var.name}-execution-role"
  assume_role_policy = local.trust_ecs_tasks
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "read_secret" {
  name = "read-db-password"
  role = aws_iam_role.execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "secretsmanager:GetSecretValue"
      Resource = var.db_secret_arn
    }]
  })
}

# used by the API code: call two models and read one policy file, nothing else
resource "aws_iam_role" "api" {
  name               = "${var.name}-api-task-role"
  assume_role_policy = local.trust_ecs_tasks
}

resource "aws_iam_role_policy" "api" {
  name = "models-and-policy-file"
  role = aws_iam_role.api.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "bedrock:InvokeModel"
        Resource = [
          "arn:aws:bedrock:*::foundation-model/amazon.titan-embed-text-v2:0",
          "arn:aws:bedrock:*::foundation-model/${trimprefix(var.chat_model, "us.")}",
          "arn:aws:bedrock:${var.region}:${var.account_id}:inference-profile/${var.chat_model}",
        ]
      },
      {
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "arn:aws:s3:::${var.policy_bucket}/${var.policy_key}"
      },
    ]
  })
}

resource "aws_ecs_task_definition" "api" {
  family                   = "${var.name}-api"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 512
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.api.arn

  container_definitions = jsonencode([{
    name        = "api"
    image       = var.api_image
    essential   = true
    environment = local.api_environment
    secrets     = local.api_secrets

    portMappings = [{
      name          = "api"
      containerPort = 8000
      protocol      = "tcp"
      appProtocol   = "http"
    }]

    healthCheck = {
      command     = ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:8000/live')"]
      interval    = 15
      timeout     = 5
      retries     = 3
      startPeriod = 40
    }

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.api.name
        "awslogs-region"        = var.region
        "awslogs-stream-prefix" = "api"
      }
    }
  }])
}

resource "aws_ecs_task_definition" "loader" {
  family                   = "${var.name}-loader"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 512
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.api.arn

  container_definitions = jsonencode([{
    name      = "loader"
    image     = var.api_image
    essential = true
    command   = ["python", "load_policy.py"]
    secrets   = local.api_secrets
    environment = concat(local.api_environment, [
      { name = "POLICY_SOURCE", value = "s3://${var.policy_bucket}/${var.policy_key}" },
    ])

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.api.name
        "awslogs-region"        = var.region
        "awslogs-stream-prefix" = "loader"
      }
    }
  }])
}

resource "aws_ecs_task_definition" "chat" {
  family                   = "${var.name}-chat"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 1024
  execution_role_arn       = aws_iam_role.execution.arn

  container_definitions = jsonencode([{
    name        = "chat"
    image       = var.chat_image
    essential   = true
    environment = [{ name = "API_URL", value = "http://shop-api:8000" }]

    portMappings = [{
      name          = "chat"
      containerPort = 8501
      protocol      = "tcp"
      appProtocol   = "http"
    }]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.chat.name
        "awslogs-region"        = var.region
        "awslogs-stream-prefix" = "chat"
      }
    }
  }])
}

# fill the policy table; runs again when the policy or the image changes
resource "terraform_data" "load_policy" {
  triggers_replace = [var.policy_version, aws_ecs_task_definition.loader.arn]

  provisioner "local-exec" {
    command = "python3 ${path.module}/run_loader.py"

    environment = {
      LOADER_REGION          = var.region
      LOADER_CLUSTER         = aws_ecs_cluster.this.name
      LOADER_TASK_DEFINITION = aws_ecs_task_definition.loader.arn
      LOADER_SUBNETS         = join(",", var.private_subnet_ids)
      LOADER_SECURITY_GROUP  = var.api_security_group_id
      LOADER_LOG_GROUP       = aws_cloudwatch_log_group.api.name
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.execution,
    aws_iam_role_policy.read_secret,
    aws_iam_role_policy.api,
  ]
}

resource "aws_ecs_service" "api" {
  name                  = "shop-api"
  cluster               = aws_ecs_cluster.this.id
  task_definition       = aws_ecs_task_definition.api.arn
  desired_count         = var.copies
  launch_type           = "FARGATE"
  wait_for_steady_state = true

  network_configuration {
    subnets         = var.private_subnet_ids
    security_groups = [var.api_security_group_id]
  }

  # a release that never becomes healthy is rolled back
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  service_connect_configuration {
    enabled   = true
    namespace = aws_service_discovery_http_namespace.this.arn

    service {
      port_name      = "api"
      discovery_name = "shop-api"

      client_alias {
        dns_name = "shop-api"
        port     = 8000
      }

      # the model can take longer than the default 15 seconds
      timeout {
        idle_timeout_seconds        = 300
        per_request_timeout_seconds = 90
      }
    }
  }

  depends_on = [terraform_data.load_policy]
}

resource "aws_ecs_service" "chat" {
  name                              = "shop-chat"
  cluster                           = aws_ecs_cluster.this.id
  task_definition                   = aws_ecs_task_definition.chat.arn
  desired_count                     = var.copies
  launch_type                       = "FARGATE"
  health_check_grace_period_seconds = 60
  wait_for_steady_state             = true

  network_configuration {
    subnets         = var.private_subnet_ids
    security_groups = [var.chat_security_group_id]
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = "chat"
    container_port   = 8501
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  # client only: it calls shop-api by name
  service_connect_configuration {
    enabled   = true
    namespace = aws_service_discovery_http_namespace.this.arn
  }

  depends_on = [aws_ecs_service.api, aws_iam_role_policy_attachment.execution]
}
