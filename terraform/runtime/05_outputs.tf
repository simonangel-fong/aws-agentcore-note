# outputs.tf

output "region" {
  value = var.region
}

output "runtime_arn" {
  value = aws_bedrockagentcore_agent_runtime.agent.agent_runtime_arn
}

output "runtime_id" {
  value = aws_bedrockagentcore_agent_runtime.agent.agent_runtime_id
}

output "memory_id" {
  value = aws_bedrockagentcore_memory.agent.id
}
