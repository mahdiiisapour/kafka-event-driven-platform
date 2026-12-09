locals {
  control_plane_ip = cidrhost(var.network_cidr, 10)
  worker_ips       = [for i in range(var.worker_count) : cidrhost(var.network_cidr, 20 + i)]
  common_labels    = merge(var.labels, { project = var.project_name })
  ssh_key_id       = var.existing_ssh_key_id == null ? tonumber(hcloud_ssh_key.admin[0].id) : data.hcloud_ssh_key.existing[0].id
}

moved {
  from = hcloud_ssh_key.admin
  to   = hcloud_ssh_key.admin[0]
}

resource "hcloud_ssh_key" "admin" {
  count      = var.existing_ssh_key_id == null ? 1 : 0
  name       = "${var.project_name}-admin"
  public_key = var.ssh_public_key
  labels     = local.common_labels
}

data "hcloud_ssh_key" "existing" {
  count = var.existing_ssh_key_id == null ? 0 : 1
  id    = var.existing_ssh_key_id

  lifecycle {
    postcondition {
      condition     = slice(regexall("\\S+", self.public_key), 0, 2) == slice(regexall("\\S+", var.ssh_public_key), 0, 2)
      error_message = "The registered key does not match ssh_public_key_path."
    }
  }
}

resource "hcloud_network" "cluster" {
  name     = "${var.project_name}-network"
  ip_range = var.network_cidr
  labels   = local.common_labels
}

resource "hcloud_network_subnet" "cluster" {
  network_id   = hcloud_network.cluster.id
  type         = "cloud"
  network_zone = var.network_zone
  ip_range     = var.network_cidr
}

resource "hcloud_firewall" "nodes" {
  name   = "${var.project_name}-nodes"
  labels = local.common_labels
}

resource "hcloud_firewall" "control_plane_ssh" {
  name   = "${var.project_name}-control-ssh"
  labels = local.common_labels

  rule {
    direction   = "in"
    protocol    = "tcp"
    port        = "22"
    source_ips  = ["0.0.0.0/0"]
    description = "Key-authenticated SSH entry point"
  }

  rule {
    direction   = "in"
    protocol    = "tcp"
    port        = "6443"
    source_ips  = ["0.0.0.0/0"]
    description = "Authenticated Kubernetes API"
  }
}

resource "hcloud_primary_ip" "control_plane" {
  name        = "${var.project_name}-control-1-ipv4"
  type        = "ipv4"
  location    = var.location
  auto_delete = false
  labels      = merge(local.common_labels, { role = "control-plane" })
}

resource "hcloud_primary_ip" "workers" {
  count       = var.enable_worker_public_ipv4 ? var.worker_count : 0
  name        = "${var.project_name}-worker-${count.index + 1}-ipv4"
  type        = "ipv4"
  location    = var.location
  auto_delete = false
  labels      = merge(local.common_labels, { role = "worker", worker-index = tostring(count.index + 1) })
}

resource "hcloud_server" "control_plane" {
  name         = "${var.project_name}-control-1"
  server_type  = var.control_plane_type
  image        = var.image
  location     = var.location
  ssh_keys     = [local.ssh_key_id]
  labels       = merge(local.common_labels, { role = "control-plane" })
  firewall_ids = [hcloud_firewall.nodes.id, hcloud_firewall.control_plane_ssh.id]
  user_data    = file("${path.module}/cloud-init.yaml")

  lifecycle {
    # Cloud-init runs on first boot. Preserve existing servers when it changes.
    ignore_changes = [user_data]
  }

  public_net {
    ipv4_enabled = true
    ipv4         = hcloud_primary_ip.control_plane.id
    ipv6_enabled = true
  }

  network {
    network_id = hcloud_network.cluster.id
    ip         = local.control_plane_ip
  }

  depends_on = [hcloud_network_subnet.cluster]

}

resource "hcloud_server" "workers" {
  count        = var.worker_count
  name         = "${var.project_name}-worker-${count.index + 1}"
  server_type  = var.worker_type
  image        = var.image
  location     = var.location
  ssh_keys     = [local.ssh_key_id]
  labels       = merge(local.common_labels, { role = "worker", worker-index = tostring(count.index + 1) })
  firewall_ids = [hcloud_firewall.nodes.id]
  user_data    = file("${path.module}/cloud-init.yaml")

  lifecycle {
    ignore_changes = [user_data]
  }

  public_net {
    ipv4_enabled = var.enable_worker_public_ipv4
    ipv4         = var.enable_worker_public_ipv4 ? hcloud_primary_ip.workers[count.index].id : null
    ipv6_enabled = true
  }

  network {
    network_id = hcloud_network.cluster.id
    ip         = local.worker_ips[count.index]
  }

  depends_on = [hcloud_network_subnet.cluster]

}

