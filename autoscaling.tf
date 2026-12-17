resource "aws_autoscaling_group" "runner" {
  name = local.asg_name

  min_size         = 0
  desired_capacity = 0
  max_size         = 1

  vpc_zone_identifier = data.aws_subnets.default.ids

  health_check_type         = "EC2"
  health_check_grace_period = 900

  default_cooldown = 300

  launch_template {
    id      = aws_launch_template.runner.id
    version = aws_launch_template.runner.latest_version
  }

  # Keep the backup Runner instance when it is started.
  # Failback and shutdown will be a separate controlled operation.

  dynamic "tag" {
    for_each = local.common_tags

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  tag {
    key                 = "Name"
    value               = "${local.name}-instance"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}