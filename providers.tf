provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "gitlab-runner-failover"
      Environment = "production"
      ManagedBy   = "Terraform"
    }
  }
}