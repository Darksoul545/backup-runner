import os
import json
import hmac
import boto3
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)

asg = boto3.client("autoscaling")
secrets = boto3.client("secretsmanager")

ASG_NAME = os.environ["ASG_NAME"]
WEBHOOK_SECRET_ARN = os.environ["WEBHOOK_SECRET_ARN"]

_cached_secret = None


def get_webhook_secret():
    global _cached_secret

    if _cached_secret is None:
        response = secrets.get_secret_value(
            SecretId=WEBHOOK_SECRET_ARN
        )
        _cached_secret = response["SecretString"]

    return _cached_secret


def response(status_code, message):
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json"
        },
        "body": json.dumps({
            "message": message
        })
    }


def lambda_handler(event, context):

    logger.info("Received failover request")

    # --------------------------------
    # Validate webhook secret
    # --------------------------------

    headers = event.get("headers") or {}

    supplied_secret = headers.get("x-recovery-token", "")
    expected_secret = get_webhook_secret()

    if not hmac.compare_digest(
        supplied_secret,
        expected_secret
    ):
        logger.warning("Invalid webhook authentication")

        return response(401, "Unauthorized")

    # --------------------------------
    # Parse request body
    # --------------------------------

    try:
        body = event.get("body") or "{}"

        if event.get("isBase64Encoded"):
            import base64
            body = base64.b64decode(body).decode("utf-8")

        payload = json.loads(body)

    except Exception:
        return response(400, "Invalid JSON body")

    if payload.get("event") != "runner_down":
        return response(400, "Unsupported event")

    if payload.get("source") != "minikube-runner":
        return response(400, "Unsupported source")

    # --------------------------------
    # Get Auto Scaling Group
    # --------------------------------

    result = asg.describe_auto_scaling_groups(
        AutoScalingGroupNames=[ASG_NAME]
    )

    groups = result.get("AutoScalingGroups", [])

    if not groups:
        logger.error("ASG not found: %s", ASG_NAME)

        return response(404, "Auto Scaling Group not found")

    group = groups[0]

    desired_capacity = group["DesiredCapacity"]

    logger.info(
        "Current desired capacity: %s",
        desired_capacity
    )

    # --------------------------------
    # Start backup Runner
    # --------------------------------

    if desired_capacity < 1:

        asg.set_desired_capacity(
            AutoScalingGroupName=ASG_NAME,
            DesiredCapacity=1,
            HonorCooldown=False
        )

        logger.info("Backup Runner startup requested")

        return response(
            202,
            "Backup Runner startup requested"
        )

    logger.info("Backup Runner already requested")

    return response(
        200,
        "Backup Runner is already requested"
    )