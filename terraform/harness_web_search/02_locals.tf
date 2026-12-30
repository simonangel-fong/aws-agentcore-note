# locals.tf

locals {
  account_id   = data.aws_caller_identity.current.account_id
  log_groups   = "arn:aws:logs:${var.region}:${local.account_id}:log-group"
  gateway_name = "tf-web-search"
}
