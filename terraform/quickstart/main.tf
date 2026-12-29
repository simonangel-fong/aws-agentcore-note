# main.tf

# ##############################
# S3: upload code
# ##############################
resource "aws_s3_bucket" "code" {
  bucket_prefix = "agentcore-tf-quickstart-"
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
# Agent runtime
# ##############################
resource "aws_bedrockagentcore_agent_runtime" "agent" {
  agent_runtime_name = var.name
  role_arn           = aws_iam_role.agent.arn

  agent_runtime_artifact {
    code_configuration {
      runtime     = "PYTHON_3_13"
      entry_point = ["main.py"]

      code {
        s3 {
          bucket     = aws_s3_object.agent.bucket
          prefix     = aws_s3_object.agent.key
          version_id = aws_s3_object.agent.version_id # new zip = new Runtime version
        }
      }
    }
  }

  network_configuration {
    network_mode = "PUBLIC"
  }

  protocol_configuration {
    server_protocol = "HTTP"
  }

  depends_on = [aws_iam_role_policy.agent]
}

