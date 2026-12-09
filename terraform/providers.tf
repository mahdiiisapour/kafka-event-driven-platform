provider "hcloud" {
  # Reads HCLOUD_TOKEN. The token is deliberately not a Terraform variable so it
  # is not copied into plans or state through provider configuration.
}

