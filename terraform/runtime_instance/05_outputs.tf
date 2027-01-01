# outputs.tf

output "region" {
  value = var.region
}

output "capacity_provider_arn" {
  value = awscc_bedrockagentcore_capacity_provider.agent.arn
}

output "capacity_provider_id" {
  value = awscc_bedrockagentcore_capacity_provider.agent.capacity_provider_id
}

output "capacity_provider_status" {
  value = awscc_bedrockagentcore_capacity_provider.agent.status
}

output "runtime_arn" {
  value = awscc_bedrockagentcore_runtime.agent.agent_runtime_arn
}

output "runtime_id" {
  value = awscc_bedrockagentcore_runtime.agent.agent_runtime_id
}
