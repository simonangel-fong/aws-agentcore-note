# data.tf

data "aws_caller_identity" "current" {}

# The repository and image pushed with docker
data "aws_ecr_repository" "agent" {
  name = var.ecr_repo
}

data "aws_ecr_image" "agent" {
  repository_name = data.aws_ecr_repository.agent.name
  image_tag       = var.image_tag
}
