resource "aws_s3_bucket" "site" {
    bucket = var.bucket_name
}

resource "aws_s3_bucket_public_access_block" "site" {
  bucket = aws_s3_bucket.site.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_cloudfront_origin_access_control" "site" {
  name                              = "${var.bucket_name}-${var.environment}-oac"
  description                       = "Access to S3 bucket ${var.bucket_name} for ${var.environment} environment"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "s3_distribution" {
  origin {
    domain_name = aws_s3_bucket.site.bucket_regional_domain_name
    origin_id   = "myS3Origin"
    origin_access_control_id = aws_cloudfront_origin_access_control.site.id
  }
  enabled             = true
  comment             = "Resume website - ${var.environment}"
  default_root_object = "index.html"
  price_class         = "PriceClass_100"

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD", "OPTIONS"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "myS3Origin"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
    forwarded_values {
        query_string = false
        cookies { forward = "none" }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

}

data "aws_iam_policy_document" "s3_policy" {
  statement {
    sid       = "AllowCloudFrontServicePrincipalReadOnly"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.site.arn}/*"]
    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }
    condition {
        test     = "StringEquals"
        variable = "AWS:SourceArn"
        values   = [aws_cloudfront_distribution.s3_distribution.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "site" {
  bucket = aws_s3_bucket.site.id
  policy = data.aws_iam_policy_document.s3_policy.json
}

resource "aws_dynamodb_table" "visitors" {
  name = "${var.project_name}-${var.environment}-visitors"
  billing_mode = "PAY_PER_REQUEST"
  hash_key = "id"
  attribute { 
    name = "id" 
    type = "S" 
  }
  server_side_encryption { enabled = true }
  point_in_time_recovery { enabled = true }
}

data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    effect = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

locals {
  lambda_name = "${var.project_name}-${var.environment}-visitor-counter"
}

resource "aws_iam_role" "visitor_lambda" {
  name = "${local.lambda_name}-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

data "aws_iam_policy_document" "lambda_permissions" {
  statement {
    sid = "UpdateVisitorCounter"
    effect = "Allow"
    actions = ["dynamodb:UpdateItem"]
    resources = [aws_dynamodb_table.visitors.arn]
  }
  statement {
    sid = "WriteLambdaLogs"
    effect = "Allow"
    actions = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.visitor_lambda.arn}:*"]
  }
}

resource "aws_iam_role_policy" "visitor_lambda" {
  name = "${local.lambda_name}-policy"
  role = aws_iam_role.visitor_lambda.id
  policy = data.aws_iam_policy_document.lambda_permissions.json
}

resource "aws_cloudwatch_log_group" "visitor_lambda" {
  name = "/aws/lambda/${local.lambda_name}"
  retention_in_days = var.lambda_log_retention_days
}

data "archive_file" "visitor_lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../backend/lambda-function.py"
  output_path = "${path.module}/visitor_counter.zip"
}

resource "aws_lambda_function" "visitor_counter" {
  function_name = local.lambda_name
  role = aws_iam_role.visitor_lambda.arn
  handler = "lambda_function.lambda_handler"
  runtime = "python3.12"
  filename = data.archive_file.visitor_lambda_zip.output_path
  source_code_hash = data.archive_file.visitor_lambda_zip.output_base64sha256
  timeout = 10
  memory_size = 128
  environment {
    variables = { DYNAMODB_TABLE = aws_dynamodb_table.visitors.name }
  }
  depends_on = [aws_iam_role_policy.visitor_lambda, aws_cloudwatch_log_group.visitor_lambda]
}

resource "aws_apigatewayv2_api" "visitor" {
  name = "${var.project_name}-${var.environment}-visitor-api"
  protocol_type = "HTTP"
  cors_configuration {
    allow_headers = ["content-type"]
    allow_methods = ["GET", "OPTIONS"]
    allow_origins = var.cors_allowed_origins
    max_age = 300
  }
}

resource "aws_apigatewayv2_integration" "visitor_lambda" {
  api_id = aws_apigatewayv2_api.visitor.id
  integration_type = "AWS_PROXY"
  integration_uri = aws_lambda_function.visitor_counter.invoke_arn
  integration_method = "POST"
  payload_format_version = "2.0"
  timeout_milliseconds = 10000
}

resource "aws_apigatewayv2_route" "visitor_route" {
  api_id = aws_apigatewayv2_api.visitor.id
  route_key = "GET /visitors"
  target = "integrations/${aws_apigatewayv2_integration.visitor_lambda.id}"
}

resource "aws_apigatewayv2_stage" "visitor_stage" {
  api_id = aws_apigatewayv2_api.visitor.id
  name = "$default"
  auto_deploy = true
}

resource "aws_lambda_permission" "apigw_lambda" {
  statement_id = "AllowAPIGatewayInvoke"
  action = "lambda:InvokeFunction"
  function_name = aws_lambda_function.visitor_counter.function_name
  principal = "apigateway.amazonaws.com"
  source_arn = "${aws_apigatewayv2_api.visitor.execution_arn}/*/*"
}