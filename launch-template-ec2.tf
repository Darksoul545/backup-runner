
resource "aws_launch_template" "runner" {
  name_prefix   = "${local.name}-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = var.instance_type

  update_default_version = true

  iam_instance_profile {
    name = aws_iam_instance_profile.runner.name
  }

  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.runner.id]
    delete_on_termination       = true
  }

  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_size           = var.root_volume_size
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  user_data = base64encode(
    templatefile("${path.module}/userdata/bootstrap.sh", {
      aws_region           = var.aws_region
      runner_secret_arn    = aws_secretsmanager_secret.runner_token.arn
      gitlab_url           = var.gitlab_url
      gitlab_host_ip       = var.gitlab_host_ip
      gitlab_ca_pem_b64    = base64encode(var.gitlab_ca_certificate_pem)
      runner_namespace     = var.runner_namespace
      runner_job_namespace = var.runner_job_namespace
      runner_concurrent    = var.runner_concurrent
      runner_chart_version = var.runner_chart_version
      runner_tag           = var.runner_tag

      runner_values_yml = templatefile(
        "${path.module}/userdata/runner-values.yml",
        {
          gitlab_url           = var.gitlab_url
          runner_concurrent    = var.runner_concurrent
          runner_job_namespace = var.runner_job_namespace
        }
      )
    })
  )

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${local.name}-ec2"
    }
  }

  tag_specifications {
    resource_type = "volume"

    tags = {
      Name = "${local.name}-volume"
    }
  }

  tags = {
    Name = "${local.name}-launch-template"
  }
}
