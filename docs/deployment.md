# Deployment

## Local controller requirements

The validated controller is Apple Silicon macOS. Required commands: Terraform, Ansible, Python, kubectl, Helm, Git, SSH, jq, yq, and Make. `envsubst` from Homebrew `gettext` is needed only for the application template helper. ShellCheck is useful but optional.

The sandbox audit found Terraform, Ansible, Python, kubectl, Helm, Git, SSH, jq, yq, and Make. Ansible must use the repository-local temp path because the execution environment does not permit writing `~/.ansible`; the Makefile and scripts set this automatically. ShellCheck was not installed.

## Provisioning sequence

```bash
cp .env.example .env
chmod 600 .env
# edit .env, then:
source .env

cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# edit public-key path and both current Mac /32 CIDRs

make preflight
make init
make validate
make plan
```

Review `work/terraform-plan.txt`. It should show four CX23 servers, four labeled Primary IPv4 addresses, one network/subnet, one firewall, and one SSH key. It should not show volumes or a load balancer; CSI creates the four data volumes later.

After explicit approval, personally execute:

```bash
terraform -chdir=terraform apply kafka-sre-lab.tfplan
```

Then:

```bash
make configure
export KUBECONFIG="$PWD/work/kubeconfig"
make status
```

`make configure` is safe to rerun. kubeadm init/join are guarded by existing configuration, Helm uses upgrade/install, Kubernetes resources use apply, baseline topic creation uses `--if-not-exists`, and the PostgreSQL password is reused from its existing Secret.

## State strategy

Terraform uses local state because this is a standalone lab. Keep the entire repository working copy on encrypted local storage, restrict state and `.env` to mode 600, and copy state only through an encrypted channel if moving controllers. Do not put state in Git, cloud drives with broad sharing, or chat. Back up `terraform.tfstate` before routine Terraform upgrades.

## Blocked until provisioning

Live Terraform planning needs `HCLOUD_TOKEN`, a real SSH public-key path, and the two administrator source CIDRs. Live configuration then needs the Terraform outputs and reachable servers. No cloud apply, server mutation, or acceptance test has been executed by repository creation alone.

