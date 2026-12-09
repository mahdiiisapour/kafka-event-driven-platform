variable "project_name" {
  type        = string
  description = "Prefix and project label for every resource."
  default     = "kafka-sre-lab"
  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$", var.project_name))
    error_message = "project_name must be a lowercase DNS-style name (3-63 characters)."
  }
}

variable "location" {
  type        = string
  description = "Hetzner location; nbg1 is the default European x86 location."
  default     = "nbg1"
  validation {
    condition     = contains(["nbg1", "fsn1", "hel1"], var.location)
    error_message = "Use a European Hetzner location: nbg1, fsn1, or hel1."
  }
}

variable "network_zone" {
  type        = string
  default     = "eu-central"
  description = "Hetzner private network zone."
}

variable "image" {
  type        = string
  default     = "ubuntu-24.04"
  description = "Supported Ubuntu LTS image."
}

variable "control_plane_type" {
  type        = string
  default     = "cx23"
  description = "2 vCPU/4 GiB x86 control-plane node."
}

variable "worker_type" {
  type        = string
  default     = "cx23"
  description = "2 vCPU/4 GiB x86 worker nodes."
}

variable "worker_count" {
  type        = number
  default     = 3
  description = "The lab topology requires exactly three workers by default."
  validation {
    condition     = var.worker_count == 3
    error_message = "This learning topology is designed for exactly three workers."
  }
}

variable "network_cidr" {
  type        = string
  default     = "10.10.0.0/16"
  description = "Private node CIDR; must not overlap Pod or Service CIDRs."
  validation {
    condition     = can(cidrhost(var.network_cidr, 10))
    error_message = "network_cidr must be valid IPv4 CIDR notation."
  }
}

variable "ssh_public_key_path" {
  type        = string
  description = "Path to an existing public SSH key (never the private key)."
}

variable "admin_cidrs" {
  type        = list(string)
  description = "Public source CIDRs allowed to use SSH, Kubernetes API, and Traefik NodePorts."
  validation {
    condition     = length(var.admin_cidrs) > 0 && alltrue([for cidr in var.admin_cidrs : can(cidrhost(cidr, 0)) && cidr != "0.0.0.0/0"])
    error_message = "Provide at least one valid, restricted CIDR; 0.0.0.0/0 is forbidden."
  }
}

variable "enable_worker_public_ipv4" {
  type        = bool
  default     = true
  description = "Workers need direct outbound image/package access. Disable only with a tested IPv6/NAT design."
}

variable "labels" {
  type = map(string)
  default = {
    project     = "kafka-sre-lab"
    environment = "learning"
    managed-by  = "terraform"
    cost-center = "kafka-sre-lab"
  }
}

