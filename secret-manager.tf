resource "aws_secretsmanager_secret" "runner_token" {
  name        = var.gitlab_runner_secret_name
  description = "Independent GitLab backup Runner authentication token"

  recovery_window_in_days = 7

  tags = {
    Name = "${local.name}-runner-token"
  }
}

resource "aws_secretsmanager_secret" "webhook" {
  name        = var.webhook_secret_name
  description = "Authentication secret for the Runner failover webhook"

  recovery_window_in_days = 7

  tags = {
    Name = "${local.name}-webhook-secret"
  }
}