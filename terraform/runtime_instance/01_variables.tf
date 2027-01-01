# variables.tf

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "name" {
  description = "Capacity provider name: starts with a letter; letters, digits and underscores only"
  type        = string
  default     = "tf_capacity_provider"

  validation {
    condition     = can(regex("^[a-zA-Z][a-zA-Z0-9_]{0,47}$", var.name))
    error_message = "Start with a letter; use up to 48 letters, digits and underscores."
  }
}

variable "operating_system" {
  description = "LINUX_ARM64 or LINUX_X86_64"
  type        = string
  default     = "LINUX_ARM64"
}

variable "instance_types" {
  description = "Allowed EC2 instance types (1 to 30). They must match the CPU architecture of operating_system"
  type        = list(string)
  default     = ["m7g.large"]
}

variable "runtime_name" {
  description = "Runtime name: starts with a letter; letters, digits and underscores only"
  type        = string
  default     = "tf_runtime_instance"
}
