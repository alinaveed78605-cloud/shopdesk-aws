# ==============================================================================
# File       : modules/alb/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Public front door. Shares visitors between the chat screen
#              copies and skips a copy that is not healthy.
# Tech Stack : Terraform, AWS Application Load Balancer
# ==============================================================================

locals {
  https = var.certificate_arn != ""
}

resource "aws_lb" "this" {
  name                       = "${var.name}-alb"
  load_balancer_type         = "application"
  security_groups            = [var.security_group_id]
  subnets                    = var.public_subnet_ids
  drop_invalid_header_fields = true

  # the chat screen keeps one connection open while the page is in use
  idle_timeout = 300

  tags = { Name = "${var.name}-alb" }
}

resource "aws_lb_target_group" "chat" {
  name                 = "${var.name}-chat"
  port                 = 8501
  protocol             = "HTTP"
  target_type          = "ip"
  vpc_id               = var.vpc_id
  deregistration_delay = 30

  health_check {
    path                = "/_stcore/health"
    matcher             = "200"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  # chat history lives in one copy, so keep a visitor on the same copy
  stickiness {
    type            = "lb_cookie"
    cookie_duration = 3600
    enabled         = true
  }

  tags = { Name = "${var.name}-chat" }
}

# with a certificate, http only redirects to https; without one it serves the site
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = local.https ? "redirect" : "forward"
    target_group_arn = local.https ? null : aws_lb_target_group.chat.arn

    dynamic "redirect" {
      for_each = local.https ? [1] : []
      content {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
  }
}

resource "aws_lb_listener" "https" {
  count             = local.https ? 1 : 0
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.chat.arn
  }
}
