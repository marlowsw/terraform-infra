# Original independent Proxmox installation on nas1. Never destroy via Terraform.
resource "terraform_data" "ca1" {
  input = "nas1/810"
  provisioner "local-exec" {
    command = "bash ${path.module}/create-ca.sh"
  }
  lifecycle {
    prevent_destroy = true
  }
}
