# main.tf

# ##############################
# Security group: outbound traffic only
# ##############################
resource "aws_security_group" "instance" {
  name_prefix = "agentcore-tf-instance-"
  description = "AgentCore Runtime instances"
  vpc_id      = data.aws_vpc.default.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# ##############################
# Capacity provider
# Only the description can be edited: any other change replaces it
# ##############################
resource "awscc_bedrockagentcore_capacity_provider" "agent" {
  name        = var.name
  description = "Capacity provider created with Terraform"

  # Infrastructure role
  permissions_configuration = {
    capacity_provider_operator_role_arn = aws_iam_role.operator.arn
  }

  compute_configuration = {
    ec_2_configuration = {
      launch_template_source = {
        launch_parameters = {
          operating_system     = var.operating_system
          instance_profile_arn = aws_iam_instance_profile.instance.arn

          instance_requirements = {
            allowed_instance_types = var.instance_types
          }
        }
      }

      vpc_configuration = {
        subnets         = data.aws_subnets.default.ids
        security_groups = [aws_security_group.instance.id]
      }

      # Limit the cost of forgotten sessions
      lifecycle_configuration = {
        idle_instance_timeout = 600  # 10 minutes
        max_lifetime          = 3600 # 1 hour
      }
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.operator,
    aws_iam_role_policy_attachment.instance,
  ]
}

# ##############################
# S3: upload code
# ##############################
resource "aws_s3_bucket" "code" {
  bucket_prefix = "agentcore-tf-instance-"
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
# Agent runtime on the capacity provider
# ##############################
resource "awscc_bedrockagentcore_runtime" "agent" {
  agent_runtime_name = var.runtime_name
  role_arn           = aws_iam_role.agent.arn

  agent_runtime_artifact = {
    code_configuration = {
      runtime     = "PYTHON_3_14"
      entry_point = ["opentelemetry-instrument", "main.py"] # start with tracing

      code = {
        s3 = {
          bucket     = aws_s3_object.agent.bucket
          prefix     = aws_s3_object.agent.key
          version_id = aws_s3_object.agent.version_id # new zip = new Runtime version
        }
      }
    }
  }

  # Compute type: Instances
  # No network_configuration: the Runtime uses the network of the capacity provider
  capacity_provider_configuration = {
    capacity_provider_arn = awscc_bedrockagentcore_capacity_provider.agent.arn
  }

  # max_lifetime must not exceed the one of the capacity provider
  lifecycle_configuration = {
    idle_runtime_session_timeout = 300  # 5 minutes
    max_lifetime                 = 1800 # 30 minutes
  }

  protocol_configuration = "HTTP"

  depends_on = [aws_iam_role_policy.agent]
}
