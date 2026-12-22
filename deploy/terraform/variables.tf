variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "us-east-1"
}

variable "email_address" {
  description = "Email address for SNS notifications"
  type        = string
}

variable "bucket_suffix" {
  description = "Suffix for S3 bucket name (bucket will be avpipeline-artifacts-{suffix})"
  type        = string
  default     = "prod"
}

variable "schedule_expression" {
  description = "EventBridge cron expression for the weekly full pipeline run"
  type        = string
  default     = "cron(0 6 ? * SUN *)"
}

variable "quotes_schedule_expression" {
  # The hour is 6 PM ET in winter and 7 PM in summer. It must stay between the
  # close and about 8:30 PM ET: since December 2026 Alpha Vantage blanks the
  # day's prices in its bulk quotes then, when overnight trading starts.
  description = "EventBridge cron expression for the evening capture of the day's closing quotes (Mon-Fri 23:00 UTC)"
  type        = string
  default     = "cron(0 23 ? * MON-FRI *)"
}

variable "daily_schedule_expression" {
  description = "EventBridge cron expression for the daily pipeline run (Tue-Sat 07:00 UTC: new financials, then both artifacts, with the closes the evening capture stored)"
  type        = string
  default     = "cron(0 7 ? * TUE-SAT *)"
}

variable "task_cpu" {
  description = "CPU units for Phase 1 ECS task (4096 = 4 vCPU for parallel S3 writes)"
  type        = number
  default     = 4096
}

variable "task_memory" {
  description = "Memory for Phase 1 ECS task in MB (8GB for parallel batch processing)"
  type        = number
  default     = 8192
}

variable "phase2_cpu" {
  description = "CPU units for Phase 2 ECS task (4096 = 4 vCPU for parallel processing)"
  type        = number
  default     = 4096
}

variable "phase2_memory" {
  description = "Memory for Phase 2 ECS task in MB (8GB for parallel ticker processing)"
  type        = number
  default     = 8192
}

variable "etf_symbol" {
  description = "ETF ticker symbol to fetch holdings from (e.g., IWV, QQQ, SPY)"
  type        = string
  default     = "IWV"
}

variable "start_date" {
  description = "Start date for historical data filtering (YYYY-MM-DD format)"
  type        = string
  default     = "2004-12-31"
}

variable "fetch_mode" {
  description = "Fetch mode for Phase 1 (full, price_only, quarterly_only)"
  type        = string
  default     = "full"
}

variable "phase2_mode" {
  description = "Phase 2 processing mode (incremental, full)"
  type        = string
  default     = "incremental"
}
