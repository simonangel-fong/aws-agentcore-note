# variables.tf

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "name" {
  description = "Runtime name: letters, digits and underscores only"
  type        = string
  default     = "tf_quickstart"
}
