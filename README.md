# tf_hashicorp_vault_apps
Terraform to manage Hashicorp Vault Roles &amp; Policies

## CI setup

* Tailscale trust credentials (admin console → Settings → Trust credentials → OpenID Connect, issuer GitHub),
  no Tailscale secret in GitHub. Both have subject `repo:rmb938/tf_hashicorp_vault_apps:*` and a writable
  `auth_keys` scope:
  * `apply`: claims `repository_id=929992146` + `environment=apply`, tag `tag:githubactions-tf-hashicorp-vault-apps`.
  * `plan`: claim `repository_id=929992146`, tag `tag:githubactions-tf-hashicorp-vault-apps-plan`.

  Their client IDs and audiences go in `main.yaml` / `pr.yaml` (not secret). Both tags need a `tagOwners`
  entry in the tailnet policy.
