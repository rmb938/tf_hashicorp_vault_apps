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

# Vault-side names (Vault policy, cert role, Consul secret role, Consul ACL
# policy) get the app- prefix, so the apps CI role can only touch app-* paths.
# Consul KV/service rules and secret/<name>/* keep the bare name.
locals {
  vault_name = "app-${var.name}"
}

resource "vault_policy" "policy" {
  name = local.vault_name

  policy = <<EOT
# DEFAULT
path "${var.secret_mount_path}/consul/encrypt_key" {
  capabilities = ["read"]
}

# APP SPECIFIC
path "${var.consul_mount_path}/creds/${local.vault_name}" {
  capabilities = ["read"]
}

path "${var.secret_mount_path}/${var.name}/*" {
  capabilities = ["read", "list"]
}

# APP EXTRA
${var.vault_policy_extra}
EOT
}

resource "consul_acl_policy" "policy" {
  name  = local.vault_name
  rules = <<-RULE
# DEFAULT
# Allow reading all nodes
node_prefix "" {
  policy = "read"
}
# Allow reading all services
service_prefix "" {
  policy = "read"
}
# Allow to write sessions
session_prefix "" {
    policy = "write"
}
# Every VM runs node-exporter. Other prometheus-* exporters are app-specific
# and go in the app's consul_policy_extra as exact service rules.
service "prometheus-node-exporter" {
  policy = "write"
}
# Every VM also runs fluent-bit, registered so Prometheus scrapes its
# metrics endpoint (:2020).
service "fluent-bit" {
  policy = "write"
}

# APP SPECIFIC
# KV only under "<app>/" (patroni namespace + databases, RabbitMQ startup lock).
# write includes list and read.
key_prefix "${var.name}/" {
  policy = "write"
}
# The app's own service, exact match only.
service "${var.name}" {
  policy = "write"
}
# The app's other services, "<app>-*". The dash keeps app "en" from
# registering "ente" services.
service_prefix "${var.name}-" {
  policy = "write"
}

# APP EXTRA
${var.consul_policy_extra}
    RULE
}
