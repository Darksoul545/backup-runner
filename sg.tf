resource "aws_security_group" "runner" {
  name        = "${local.name}-sg"
  description = "Security group for independent backup GitLab Runner"
  vpc_id      = data.aws_vpc.default.id

  # No inbound rules.
  # Administration will use AWS Systems Manager.

  egress {
    description = "Allow outbound traffic for bootstrap and GitLab connectivity"

    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name}-sg"
  }
}