terraform {
  backend "s3" {
    bucket       = "terraform-states-56772298836"
    key          = "production/gitlab-runner-failover.tfstate"
    region       = "eu-central-1"
    use_lockfile = true
    encrypt      = true
  }
}