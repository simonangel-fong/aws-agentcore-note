# main.tf

# ##############################
# S3: upload the skill
# ##############################
resource "aws_s3_bucket" "skills" {
  bucket_prefix = "agentcore-tf-skill-"
  force_destroy = true # let terraform destroy delete the files
}

resource "aws_s3_object" "skill" {
  for_each = fileset("${path.module}/skills", "**")

  bucket      = aws_s3_bucket.skills.id
  key         = "skills/${each.value}"
  source      = "${path.module}/skills/${each.value}"
  source_hash = filesha256("${path.module}/skills/${each.value}")
}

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
    text = "You are a writing assistant. Use your skills when they match the request."
  }

  # The S3 folder that contains SKILL.md
  skill {
    s3 {
      uri = "s3://${aws_s3_bucket.skills.id}/skills/company-style/"
    }
  }

  # Stateless: no memory
  memory {
    disabled {}
  }

  # Limits for each invocation
  max_iterations  = 10
  max_tokens      = 8192
  timeout_seconds = 300

  depends_on = [
    aws_iam_role_policy.harness,
    aws_s3_object.skill,
  ]
}
