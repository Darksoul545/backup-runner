locals {
  name = var.project_name

  common_tags = {
    Project     = var.project_name
    Environment = "production"
    ManagedBy   = "Terraform"
  }

  lambda_name = "${local.name}-trigger"

  asg_name = "${local.name}-asg"

  ec2_role_name = "${local.name}-ec2-role"

  lambda_role_name = "${local.name}-lambda-role"
}