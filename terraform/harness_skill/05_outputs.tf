# outputs.tf

output "region" {
  value = var.region
}

output "harness_arn" {
  value = aws_bedrockagentcore_harness.agent.arn
}

# The harness runs on a Runtime that AgentCore creates. Its ID is in the log group name.
output "runtime_id" {
  value = aws_bedrockagentcore_harness.agent.environment_actual[0].agentcore_runtime_environment[0].agent_runtime_id
}
