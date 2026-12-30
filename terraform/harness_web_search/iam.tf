# iam.tf

# ##############################
# IAM trust policy: Who can use the role: AgentCore, only for this account
# ##############################
data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["bedrock-agentcore.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:aws:bedrock-agentcore:${var.region}:${local.account_id}:*"]
    }
  }
}

# ##############################
# IAM policy: What the harness can do
# ref: https://docs.aws.amazon.com/bedrock-agentcore/latest/devguide/harness-security.html
# ##############################
data "aws_iam_policy_document" "harness" {
  # Call models
  statement {
    actions = ["bedrock:InvokeModel", "bedrock:InvokeModelWithResponseStream"]
    resources = [
      "arn:aws:bedrock:*::foundation-model/*",
      "arn:aws:bedrock:${var.region}:${local.account_id}:*",
    ]
  }

  # Pull the managed harness image from ECR Public
  statement {
    actions   = ["ecr-public:GetAuthorizationToken", "sts:GetServiceBearerToken"]
    resources = ["*"]
  }

  # Call the Gateway
  statement {
    actions   = ["bedrock-agentcore:InvokeGateway"]
    resources = [aws_bedrockagentcore_gateway.search.gateway_arn]
  }

  # Workload identity
  statement {
    actions = [
      "bedrock-agentcore:GetWorkloadAccessToken",
      "bedrock-agentcore:GetWorkloadAccessTokenForJWT",
    ]
    resources = [
      "arn:aws:bedrock-agentcore:${var.region}:${local.account_id}:workload-identity-directory/default",
      "arn:aws:bedrock-agentcore:${var.region}:${local.account_id}:workload-identity-directory/default/workload-identity/harness_${var.name}-*",
    ]
  }

  # Logs
  statement {
    actions   = ["logs:CreateLogGroup", "logs:DescribeLogStreams"]
    resources = ["${local.log_groups}:/aws/bedrock-agentcore/runtimes/*"]
  }

  statement {
    actions   = ["logs:DescribeLogGroups"]
    resources = ["${local.log_groups}:*"]
  }

  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${local.log_groups}:/aws/bedrock-agentcore/runtimes/*:log-stream:*"]
  }

  statement {
    actions   = ["logs:PutResourcePolicy"]
    resources = ["*"]
  }

  # Traces and metrics
  statement {
    actions = [
      "xray:PutTraceSegments",
      "xray:PutTelemetryRecords",
      "xray:GetSamplingRules",
      "xray:GetSamplingTargets",
    ]
    resources = ["*"]
  }

  statement {
    actions   = ["cloudwatch:PutMetricData"]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "cloudwatch:namespace"
      values   = ["bedrock-agentcore"]
    }
  }
}

# ##############################
# IAM Role: harness
# ##############################
resource "aws_iam_role" "harness" {
  name_prefix        = "agentcore-tf-web-search-"
  assume_role_policy = data.aws_iam_policy_document.trust.json
}

resource "aws_iam_role_policy" "harness" {
  name   = "harness"
  role   = aws_iam_role.harness.id
  policy = data.aws_iam_policy_document.harness.json
}

# ##############################
# IAM policy: What the Gateway can do: call web search
# ##############################
data "aws_iam_policy_document" "gateway" {
  statement {
    actions   = ["bedrock-agentcore:InvokeGateway"]
    resources = ["arn:aws:bedrock-agentcore:${var.region}:${local.account_id}:gateway/${local.gateway_name}-*"]
  }

  statement {
    actions   = ["bedrock-agentcore:InvokeWebSearch"]
    resources = ["arn:aws:bedrock-agentcore:${var.region}:aws:tool/web-search.v1"] # owned by AWS
  }
}

# ##############################
# IAM Role: Gateway
# ##############################
resource "aws_iam_role" "gateway" {
  name_prefix        = "agentcore-tf-web-search-gw-"
  assume_role_policy = data.aws_iam_policy_document.trust.json
}

resource "aws_iam_role_policy" "gateway" {
  name   = "gateway"
  role   = aws_iam_role.gateway.id
  policy = data.aws_iam_policy_document.gateway.json
}
