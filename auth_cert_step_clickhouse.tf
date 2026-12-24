module "clickhouse" {
  source = "./modules/step_cert_app"

  secret_mount_path   = local.secret_mount_path
  step_cert_auth_path = local.step_cert_auth_path
  consul_mount_path   = local.consul_mount_path
  consul_datacenter   = local.consul_datacenter_homelab

  name = "clickhouse"
  allowed_common_names = [
    "clickhouse-1.us-homelab1.hl.rmb938.me",
  ]
  token_bound_cidrs = [
    "192.168.23.103/32",
  ]

  consul_policy_extra = <<-RULE
service "prometheus-clickhouse-keeper" {
  policy = "write"
}
service "prometheus-clickhouse-server" {
  policy = "write"
}
RULE
}
