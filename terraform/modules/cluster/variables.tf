variable "project_name" { type = string }
variable "location" { type = string }
variable "image" { type = string }
variable "control_plane_type" { type = string }
variable "worker_type" { type = string }
variable "worker_count" { type = number }
variable "network_cidr" { type = string }
variable "network_zone" { type = string }
variable "ssh_public_key" {
  type      = string
  sensitive = true
}
variable "existing_ssh_key_id" {
  type    = number
  default = null
}
variable "enable_worker_public_ipv4" { type = bool }
variable "labels" { type = map(string) }

