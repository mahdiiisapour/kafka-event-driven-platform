output "control_plane" {
  value = module.cluster.control_plane
}

output "workers" {
  value = module.cluster.workers
}

output "network" {
  value = module.cluster.network
}

output "ansible_inventory" {
  value     = module.cluster.ansible_inventory
  sensitive = true
}

output "billable_resources" {
  value = module.cluster.billable_resources
}

