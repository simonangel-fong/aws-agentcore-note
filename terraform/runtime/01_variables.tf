# variables.tf

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "name" {
  description = "Prefix of the Runtime and Memory names: letters, digits and underscores only"
  type        = string
  default     = "tf_runtime"
}
