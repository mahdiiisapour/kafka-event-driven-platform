mock_provider "hcloud" {}

variables {
  project_name              = "kafka-sre-lab"
  location                  = "nbg1"
  image                     = "ubuntu-24.04"
  control_plane_type        = "cx23"
  worker_type               = "cx23"
  worker_count              = 3
  network_cidr              = "10.10.0.0/16"
  network_zone              = "eu-central"
  ssh_public_key            = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC2dGqP+m0OHrYHCRhKaUtNIM8hq5SPytpTRjF/fBJ8x"
  enable_worker_public_ipv4 = true
  labels                    = {}
}

run "ssh_and_kubernetes_api_are_public_on_the_control_plane" {
  command = plan

  override_resource {
    target          = hcloud_firewall.nodes
    override_during = plan
    values          = { id = "101" }
  }

  override_resource {
    target          = hcloud_firewall.control_plane_ssh
    override_during = plan
    values          = { id = "102" }
  }

  assert {
    condition     = length(hcloud_firewall.nodes.rule) == 0
    error_message = "The shared node firewall must block unsolicited public inbound connections."
  }

  assert {
    condition = (
      length(hcloud_firewall.control_plane_ssh.rule) == 2 &&
      toset([for rule in hcloud_firewall.control_plane_ssh.rule : rule.port]) == toset(["22", "6443"]) &&
      alltrue([
        for rule in hcloud_firewall.control_plane_ssh.rule :
        rule.direction == "in" && rule.protocol == "tcp" &&
        toset(rule.source_ips) == toset(["0.0.0.0/0"])
      ])
    )
    error_message = "The public firewall must allow IPv4 access to SSH and the Kubernetes API."
  }

  assert {
    condition = hcloud_server.control_plane.firewall_ids == toset([101, 102]) && alltrue([
      for worker in hcloud_server.workers : worker.firewall_ids == toset([101])
    ])
    error_message = "The control plane needs both firewalls and workers need only the shared firewall."
  }
}
