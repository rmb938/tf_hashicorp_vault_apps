terraform {
  required_providers {
    vault = {
      source = "hashicorp/vault"
    }
    consul = {
      source = "hashicorp/consul"
    }
  }
}

module "app" {
  source = "../app"

  consul_datacenter = var.consul_datacenter
  secret_mount_path = var.secret_mount_path
  consul_mount_path = var.consul_mount_path

  name                = var.name
  vault_policy_extra  = var.vault_policy_extra
  consul_policy_extra = var.consul_policy_extra
}

locals {
  # CA bundle for the role: root first (OpenBao checks that the role's first cert is a CA), then the
  # intermediates. Logins through HAProxy t2 carry only the leaf (`X-SSL-Client-Cert`), and cert auth
  # gets intermediates only from the client's chain, so the role has to trust the intermediate itself.
  # Both files are fetched from step-ca by the workflow on every run, so an intermediate renewal
  # reaches the roles on the next apply.
  step_ca_bundle = join("", [
    "${trimspace(file("/usr/local/share/ca-certificates/smallstep-homelab-prod.crt"))}\n",
    "${trimspace(file("/usr/local/share/ca-certificates/smallstep-homelab-prod-intermediates.crt"))}\n",
  ])
}

resource "vault_cert_auth_backend_role" "role" {
  depends_on = [module.app]

  backend = var.step_cert_auth_path

  name         = module.app.vault_name
  display_name = module.app.vault_name

  certificate = local.step_ca_bundle

  allowed_common_names = var.allowed_common_names
  token_bound_cidrs    = var.token_bound_cidrs

  token_policies = [
    "default",
    module.app.vault_policy_name
  ]
}

resource "vault_consul_secret_backend_role" "role" {
  depends_on = [module.app]

  backend = var.consul_mount_path

  name = module.app.vault_name

  consul_policies = [
    module.app.consul_acl_policy_name
  ]

  node_identities = [
    for name in vault_cert_auth_backend_role.role.allowed_common_names : "${split(".", "${name}")[0]}:${var.consul_datacenter}"
  ]
}
