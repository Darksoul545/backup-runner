output "default_vpc_id" {
  description = "Default VPC ID"
  value       = data.aws_vpc.default.id
}

output "default_subnet_ids" {
  description = "Default VPC subnet IDs"
  value       = data.aws_subnets.default.ids
}

output "ubuntu_ami_id" {
  description = "Selected Ubuntu AMI"
  value       = data.aws_ami.ubuntu.id
}

output "runner_security_group_id" {
  description = "Backup Runner security group"
  value       = aws_security_group.runner.id
}

output "runner_asg_name" {
  description = "Backup Runner Auto Scaling Group"
  value       = aws_autoscaling_group.runner.name
}

output "runner_secret_arn" {
  description = "Backup Runner token secret ARN"
  value       = aws_secretsmanager_secret.runner_token.arn
}

output "webhook_secret_arn" {
  description = "Webhook secret ARN"
  value       = aws_secretsmanager_secret.webhook.arn
}

output "lambda_function_name" {
  description = "Failover Lambda function name"
  value       = aws_lambda_function.failover.function_name
}

output "api_gateway_url" {
  description = "OpenObserve webhook URL"
  value       = "${aws_apigatewayv2_api.failover.api_endpoint}/runner/failover"
}

output "asg_initial_desired_capacity" {
  description = "Initial ASG desired capacity"
  value       = aws_autoscaling_group.runner.desired_capacity
}