# ==============================================================================
# File       : modules/security/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : One firewall per layer. Each layer accepts traffic only from the
#              layer in front of it: load balancer, chat screen, API, database.
# Tech Stack : Terraform, AWS security groups
# ==============================================================================

resource "aws_security_group" "alb" {
  name        = "${var.name}-alb-sg"
  description = "Load balancer, the only public entry"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.name}-alb-sg" }
}

resource "aws_security_group" "chat" {
  name        = "${var.name}-chat-sg"
  description = "Chat screen containers"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.name}-chat-sg" }
}

resource "aws_security_group" "api" {
  name        = "${var.name}-api-sg"
  description = "API containers and the policy loader"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.name}-api-sg" }
}

resource "aws_security_group" "db" {
  name        = "${var.name}-db-sg"
  description = "PostgreSQL database"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.name}-db-sg" }
}

# visitors reach the load balancer on http and https
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each          = toset(var.allowed_cidrs)
  security_group_id = aws_security_group.alb.id
  description       = "HTTP from visitors"
  cidr_ipv4         = each.value
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each          = toset(var.allowed_cidrs)
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS from visitors"
  cidr_ipv4         = each.value
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# the load balancer may only talk to the chat screen
resource "aws_vpc_security_group_egress_rule" "alb_to_chat" {
  security_group_id            = aws_security_group.alb.id
  description                  = "To the chat screen"
  referenced_security_group_id = aws_security_group.chat.id
  from_port                    = 8501
  to_port                      = 8501
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "chat_from_alb" {
  security_group_id            = aws_security_group.chat.id
  description                  = "From the load balancer"
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 8501
  to_port                      = 8501
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "api_from_chat" {
  security_group_id            = aws_security_group.api.id
  description                  = "From the chat screen"
  referenced_security_group_id = aws_security_group.chat.id
  from_port                    = 8000
  to_port                      = 8000
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "db_from_api" {
  security_group_id            = aws_security_group.db.id
  description                  = "From the API and the loader"
  referenced_security_group_id = aws_security_group.api.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
}

# containers may call out: pull images, write logs, reach Bedrock
resource "aws_vpc_security_group_egress_rule" "chat_out" {
  security_group_id = aws_security_group.chat.id
  description       = "Outbound to anywhere"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "api_out" {
  security_group_id = aws_security_group.api.id
  description       = "Outbound to anywhere"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
