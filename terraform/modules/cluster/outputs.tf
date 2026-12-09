output "control_plane" {
  value = {
    name        = hcloud_server.control_plane.name
    id          = hcloud_server.control_plane.id
    public_ipv4 = hcloud_server.control_plane.ipv4_address
    public_ipv6 = hcloud_server.control_plane.ipv6_address
    private_ip  = one(hcloud_server.control_plane.network).ip
    server_type = hcloud_server.control_plane.server_type
  }
}

output "workers" {
  value = [for server in hcloud_server.workers : {
    name        = server.name
    id          = server.id
    public_ipv4 = server.ipv4_address
    public_ipv6 = server.ipv6_address
    private_ip  = one(server.network).ip
    server_type = server.server_type
  }]
}

output "network" {
  value = {
    id   = hcloud_network.cluster.id
    name = hcloud_network.cluster.name
    cidr = hcloud_network.cluster.ip_range
  }
}

output "ansible_inventory" {
  sensitive = true
  value = {
    control_plane = {
      (hcloud_server.control_plane.name) = {
        ansible_host = hcloud_server.control_plane.ipv4_address
        private_ip   = one(hcloud_server.control_plane.network).ip
      }
    }
    workers = {
      for server in hcloud_server.workers : server.name => {
        ansible_host = one(server.network).ip
        private_ip   = one(server.network).ip
      }
    }
  }
}

output "billable_resources" {
  value = {
    servers        = 1 + length(hcloud_server.workers)
    primary_ipv4s  = 1 + (var.enable_worker_public_ipv4 ? length(hcloud_server.workers) : 0)
    load_balancers = 0
    static_volumes = 0
    note           = "CSI dynamically creates 3x10 GiB Kafka and 1x10 GiB PostgreSQL volumes after platform deployment."
  }
}
