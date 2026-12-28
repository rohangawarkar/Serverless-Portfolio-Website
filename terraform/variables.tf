variable "backend_bucket" {
  type        = string
  description = "Name of backend bucket"
}

variable "bucket_name" {
  type        = string
  description = "Name of bucket"
  default     = "dev-portfolio-site-bucket"
}

variable "project_name" {
  type        = string
  description = "Name of project"
}

variable "environment" {
  type        = string
  description = "Environment name"
}

variable "lambda_log_retention_days" {
  type       = number
  description = "Number of days to retain Lambda logs"
  default     = 14
}

variable "cors_allowed_origins" {
  type        = list(string)
  description = "List of allowed origins for CORS"
  default     = ["*"]
}