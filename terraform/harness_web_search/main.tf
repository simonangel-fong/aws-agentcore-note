# main.tf

# ##############################
# Gateway: exposes web search as an MCP tool
# ##############################
resource "aws_bedrockagentcore_gateway" "search" {
  name            = local.gateway_name
  role_arn        = aws_iam_role.gateway.arn
  protocol_type   = "MCP"
  authorizer_type = "AWS_IAM"
}

resource "aws_bedrockagentcore_gateway_target" "search" {
  name               = "web-search"
  gateway_identifier = aws_bedrockagentcore_gateway.search.gateway_id

  target_configuration {
    mcp {
      connector {
        source {
          connector_id = "web-search" # AWS managed connector, no API key
        }

        configuration {
          name             = "WebSearch"
          parameter_values = jsonencode({})
        }
      }
    }
  }

  credential_provider_configuration {
    gateway_iam_role {}
  }

  depends_on = [aws_iam_role_policy.gateway]
}

# ##############################
# Harness: uses the Gateway as a tool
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
    text = "You are a research assistant. Search the web for current information and cite the source URLs."
  }

  tool {
    type = "agentcore_gateway"
    name = "web_search"

    config {
      agentcore_gateway {
        gateway_arn = aws_bedrockagentcore_gateway.search.gateway_arn

        outbound_auth {
          aws_iam = true
        }
      }
    }
  }

  # Only web search: no shell or file tools
  allowed_tools = ["@web_search"]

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
    aws_bedrockagentcore_gateway_target.search,
  ]
}
