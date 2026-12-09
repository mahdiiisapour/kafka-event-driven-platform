module "cluster" {
  source = "./modules/cluster"

  project_name              = var.project_name
  location                  = var.location
  image                     = var.image
  control_plane_type        = var.control_plane_type
  worker_type               = var.worker_type
  worker_count              = var.worker_count
  network_cidr              = var.network_cidr
  network_zone              = var.network_zone
  ssh_public_key            = trimspace(file(pathexpand(var.ssh_public_key_path)))
  existing_ssh_key_id       = var.existing_ssh_key_id
  enable_worker_public_ipv4 = var.enable_worker_public_ipv4
  labels                    = var.labels
}

