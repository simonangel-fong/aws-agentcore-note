# variables.tf

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "name" {
  description = "Harness name: letters, digits and underscores only, 40 characters at most"
  type        = string
  default     = "tf_web_search"
}

variable "model_id" {
  description = "Bedrock model or inference profile ID"
  type        = string
  default     = "global.anthropic.claude-sonnet-5-5"
}
