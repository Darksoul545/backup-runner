resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${local.lambda_name}"
  retention_in_days = var.lambda_log_retention_days

  tags = local.common_tags
}

data "archive_file" "lambda" {
  type        = "zip"
  source_file = "${path.module}/lambda/handler.py"
  output_path = "${path.module}/lambda/failover.zip"
}

resource "aws_lambda_function" "failover" {
  function_name = local.lambda_name
  description   = "Starts independent AWS backup GitLab Runner"

  role = aws_iam_role.lambda.arn

  runtime = "python3.12"
  handler = "handler.lambda_handler"

  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256

  timeout     = var.lambda_timeout
  memory_size = 128

  environment {
    variables = {
      ASG_NAME           = aws_autoscaling_group.runner.name
      WEBHOOK_SECRET_ARN = aws_secretsmanager_secret.webhook.arn
    }
  }

  depends_on = [
    aws_cloudwatch_log_group.lambda,
    aws_iam_role_policy.lambda_policy
  ]

  tags = local.common_tags
}