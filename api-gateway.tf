resource "aws_apigatewayv2_api" "failover" {
  name          = "${local.name}-api"
  protocol_type = "HTTP"


  description = "GitLab Runner failover webhook API"

  tags = local.common_tags
}

resource "aws_apigatewayv2_integration" "lambda" {
  api_id = aws_apigatewayv2_api.failover.id

  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.failover.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "failover" {
  api_id = aws_apigatewayv2_api.failover.id

  route_key = "POST /runner/failover"

  target = "integrations/${aws_apigatewayv2_integration.lambda.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id = aws_apigatewayv2_api.failover.id

  name        = "$default"
  auto_deploy = true

  tags = local.common_tags
}

resource "aws_lambda_permission" "api_gateway" {
  statement_id = "AllowExecutionFromAPIGateway"

  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.failover.function_name
  principal     = "apigateway.amazonaws.com"

  source_arn = "${aws_apigatewayv2_api.failover.execution_arn}/*/POST/runner/failover"
}