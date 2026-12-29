# main.tf

# ##############################
# AgentCore harness
# ##############################
resource "aws_bedrockagentcore_harness" "agent" {
  harness_name       = var.name
  execution_role_arn = aws_iam_role.harness.arn

  model {
    bedrock_model_config {
      model_id = var.model_id
    }
  }

  system_prompt {
    text = "You are a helpful research assistant. Use tools when appropriate."
  }

  # Managed memory: AgentCore creates it with the harness
  memory {
    managed_memory_configuration {
      strategies            = ["SEMANTIC", "SUMMARIZATION"]
      event_expiry_duration = 30 # days
    }
  }

  # Limits for each invocation
  max_iterations  = 20
  max_tokens      = 8192
  timeout_seconds = 600

  depends_on = [aws_iam_role_policy.harness]
}
