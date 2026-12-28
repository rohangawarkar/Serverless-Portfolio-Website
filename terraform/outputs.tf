# output "Account_ID" { value = data.aws_caller_identity.current.account_id }
# output "User_ID" { value = data.aws_caller_identity.current.user_id }

output "website_url" {
  value = "https://${aws_cloudfront_distribution.s3_distribution.domain_name}"
}
output "cloudfront_distribution_id" {
  value = aws_cloudfront_distribution.s3_distribution.id
}
output "visitor_api_url" {
  value = "${aws_apigatewayv2_api.visitor.api_endpoint}/visitors"
}