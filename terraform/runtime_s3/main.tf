# main.tf

# ##############################
# S3: upload code
# ##############################
resource "aws_s3_bucket" "code" {
  bucket_prefix = "agentcore-tf-runtime-"
  force_destroy = true # let terraform destroy delete the zip versions
}

resource "aws_s3_bucket_versioning" "code" {
  bucket = aws_s3_bucket.code.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Zip the build/ folder
data "archive_file" "agent" {
  type             = "zip"
  source_dir       = "${path.module}/build"
  output_path      = "${path.module}/agent.zip"
  output_file_mode = "0755"
}

# upload
resource "aws_s3_object" "agent" {
  bucket      = aws_s3_bucket.code.id
  key         = "agent.zip"
  source      = data.archive_file.agent.output_path
  source_hash = data.archive_file.agent.output_base64sha256

  depends_on = [aws_s3_bucket_versioning.code]
}

# ##############################
# AgentCore Memory
# ##############################
resource "aws_bedrockagentcore_memory" "agent" {
  name                  = "${var.name}_memory"
  event_expiry_duration = 30 # days
}

# Facts about the user, shared by all of the user's sessions
resource "aws_bedrockagentcore_memory_strategy" "semantic" {
  memory_id           = aws_bedrockagentcore_memory.agent.id
  name                = "semantic"
  type                = "SEMANTIC"
  namespace_templates = ["/users/{actorId}/facts"]
}

# What happened in each session
resource "aws_bedrockagentcore_memory_strategy" "episodic" {
  memory_id           = aws_bedrockagentcore_memory.agent.id
  name                = "episodic"
  type                = "EPISODIC"
  namespace_templates = ["/episodes/{actorId}/{sessionId}"]

  reflection_configuration {
    namespace_templates = ["/episodes/{actorId}"]
  }

  # Update the memory one strategy at a time
  depends_on = [aws_bedrockagentcore_memory_strategy.semantic]
}

# ##############################
# Agent runtime
# ##############################
resource "aws_bedrockagentcore_agent_runtime" "agent" {
  agent_runtime_name = "${var.name}_agent"
  role_arn           = aws_iam_role.agent.arn

  agent_runtime_artifact {
    code_configuration {
      runtime     = "PYTHON_3_14"
      entry_point = ["opentelemetry-instrument", "main.py"] # start with tracing

      code {
        s3 {
          bucket     = aws_s3_object.agent.bucket
          prefix     = aws_s3_object.agent.key
          version_id = aws_s3_object.agent.version_id # new zip = new Runtime version
        }
      }
    }
  }

  # Read by memory/session.py
  environment_variables = {
    MEMORY_AGENTMEMORY_ID = aws_bedrockagentcore_memory.agent.id
  }

  network_configuration {
    network_mode = "PUBLIC"
  }

  protocol_configuration {
    server_protocol = "HTTP"
  }

  depends_on = [
    aws_iam_role_policy.agent,
    aws_bedrockagentcore_memory_strategy.episodic,
  ]
}
