# main.tf

# ##############################
# Agent runtime
# ##############################
resource "aws_bedrockagentcore_agent_runtime" "agent" {
  agent_runtime_name = var.name
  role_arn           = aws_iam_role.agent.arn

  agent_runtime_artifact {
    container_configuration {
      # Digest, not tag: new image = new Runtime version
      container_uri = "${data.aws_ecr_repository.agent.repository_url}@${data.aws_ecr_image.agent.image_digest}"
    }
  }

  network_configuration {
    network_mode = "PUBLIC"
  }

  lifecycle_configuration = [{
    idle_runtime_session_timeout = 300  # 5 minutes
    max_lifetime                 = 1800 # 30 minutes
  }]

  depends_on = [aws_iam_role_policy.agent]
}
