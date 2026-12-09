resource "terraform_data" "configure" {
  count = var.configure_on_apply ? 1 : 0

  triggers_replace = concat([module.cluster.control_plane.id], module.cluster.workers[*].id)

  provisioner "local-exec" {
    working_dir = abspath("${path.root}/..")
    command     = "bash scripts/configure-cluster.sh"

    environment = {
      LAB_ANSIBLE_INVENTORY = nonsensitive(jsonencode(module.cluster.ansible_inventory))
      LAB_CONTROL_PLANE     = jsonencode(module.cluster.control_plane)
      LAB_WORKERS           = jsonencode(module.cluster.workers)
      LAB_NETWORK_ID        = tostring(module.cluster.network.id)
      ACCEPT_SSH_HOST_KEYS  = "yes"
    }
  }
}
