variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "gitlab-runner-failover"
}

variable "instance_type" {
  description = "Backup Runner EC2 instance type"
  type        = string
  default     = "t3.medium"
}

variable "root_volume_size" {
  description = "EC2 root volume size in GB"
  type        = number
  default     = 40
}

variable "gitlab_url" {
  description = "GitLab external URL"
  type        = string
  default     = "https://gitlab.minikube.local/"
}

variable "gitlab_host_ip" {
  description = "IP address of GitLab reachable through the VPN"
  type        = string
  default     = "192.168.49.2"
}

variable "gitlab_ca_certificate_pem" {
  description = "GitLab CA certificate in PEM format"
  type        = string
  default     = ""
}

variable "gitlab_runner_secret_name" {
  description = "Secrets Manager name containing the independent backup Runner token"
  type        = string
  default     = "gitlab/backup-runner/auth-token"
}

variable "webhook_secret_name" {
  description = "Secrets Manager name containing the API webhook authentication secret"
  type        = string
  default     = "gitlab/runner-failover/webhook-secret"
}

variable "runner_chart_version" {
  description = "Pinned GitLab Runner Helm chart version"
  type        = string
}

variable "runner_namespace" {
  description = "Namespace for the GitLab Runner manager"
  type        = string
  default     = "gitlab-runner"
}

variable "runner_job_namespace" {
  description = "Namespace where CI job pods will run"
  type        = string
  default     = "gitlab-jobs"
}

variable "runner_tag" {
  description = "Tag assigned to the independent backup Runner in GitLab"
  type        = string
  default     = "runner-v1"
}

variable "runner_concurrent" {
  description = "Maximum concurrent jobs"
  type        = number
  default     = 2
}

variable "lambda_timeout" {
  description = "Lambda timeout in seconds"
  type        = number
  default     = 30
}

variable "lambda_log_retention_days" {
  description = "Lambda CloudWatch log retention"
  type        = number
  default     = 30
}