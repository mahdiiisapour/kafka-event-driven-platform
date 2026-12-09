locals {
  control_plane_ip = cidrhost(var.network_cidr, 10)
  worker_ips       = [for i in range(var.worker_count) : cidrhost(var.network_cidr, 20 + i)]
  common_labels    = merge(var.labels, { project = var.project_name })
}

resource "hcloud_ssh_key" "admin" {
  name       = "${var.project_name}-admin"
  public_key = var.ssh_public_key
  labels     = local.common_labels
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

  rule {
    direction   = "in"
    protocol    = "tcp"
    port        = "22"
    source_ips  = var.admin_cidrs
    description = "SSH from approved Macs"
  }

  rule {
    direction   = "in"
    protocol    = "tcp"
    port        = "6443"
    source_ips  = concat(var.admin_cidrs, [var.network_cidr])
    description = "Kubernetes API from admins and nodes"
  }

  rule {
    direction   = "in"
    protocol    = "tcp"
    port        = "2379-2380"
    source_ips  = [var.network_cidr]
    description = "etcd private network"
  }

  rule {
    direction   = "in"
    protocol    = "tcp"
    port        = "10250"
    source_ips  = [var.network_cidr]
    description = "kubelet private network"
  }

  rule {
    direction   = "in"
    protocol    = "tcp"
    port        = "10257-10259"
    source_ips  = [var.network_cidr]
    description = "control plane private network"
  }

  rule {
    direction   = "in"
    protocol    = "udp"
    port        = "8472"
    source_ips  = [var.network_cidr]
    description = "Cilium VXLAN private network"
  }

  rule {
    direction   = "in"
    protocol    = "tcp"
    port        = "30080"
    source_ips  = var.admin_cidrs
    description = "Traefik HTTP NodePort from approved Macs"
  }

  rule {
    direction   = "in"
    protocol    = "tcp"
    port        = "30443"
    source_ips  = var.admin_cidrs
    description = "Traefik HTTPS NodePort from approved Macs"
  }

  apply_to {
    label_selector = "project=${var.project_name}"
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
  name        = "${var.project_name}-control-1"
  server_type = var.control_plane_type
  image       = var.image
  location    = var.location
  ssh_keys    = [hcloud_ssh_key.admin.id]
  labels      = merge(local.common_labels, { role = "control-plane" })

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
  count       = var.worker_count
  name        = "${var.project_name}-worker-${count.index + 1}"
  server_type = var.worker_type
  image       = var.image
  location    = var.location
  ssh_keys    = [hcloud_ssh_key.admin.id]
  labels      = merge(local.common_labels, { role = "worker", worker-index = tostring(count.index + 1) })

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

