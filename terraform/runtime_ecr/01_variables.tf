# variables.tf

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "name" {
  description = "Runtime name: letters, digits and underscores only"
  type        = string
  default     = "tf_runtime_ecr"
}

variable "ecr_repo" {
  description = "Existing ECR repository that holds the agent image"
  type        = string
  default     = "agentcore-runtime-ecr"
}

variable "image_tag" {
  type    = string
  default = "latest"
}
