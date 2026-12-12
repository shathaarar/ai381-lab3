output "app_url" {
  description = "Local URL for the deployed API"
  value       = "http://localhost:${var.host_port}"
}

output "network" {
  value = docker_network.lab.name
}
