# Deployment

## Local controller requirements

The validated controller is Apple Silicon macOS. Required commands: Terraform, Ansible, Python, kubectl, Helm, Git, SSH, jq, yq, and Make. `envsubst` from Homebrew `gettext` is needed only for the application template helper. ShellCheck is useful but optional.

The sandbox audit found Terraform, Ansible, Python, kubectl, Helm, Git, SSH, jq, yq, and Make. Ansible must use the repository-local temp path because the execution environment does not permit writing `~/.ansible`; the Makefile and scripts set this automatically. ShellCheck was not installed.

## First-time setup

```bash
cp .env.example .env
chmod 600 .env
# Set HCLOUD_TOKEN in .env

cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Check the public-key path

make preflight
make init
make validate
```

## One-apply deployment

Load your SSH private key into your agent if it is passphrase-protected. From the repository root, run:

```bash
bash scripts/with-hcloud-token.sh terraform -chdir=terraform apply -input=false -auto-approve -var='configure_on_apply=true'
```

Terraform provisions the servers, configures Kubernetes, installs Kafka and PostgreSQL, and runs the smoke tests. The wrapper reads `HCLOUD_TOKEN` from `.env`. Setup pins the control plane's SSH host key on first use and learns worker keys through that connection. Each key is associated with its Hetzner server ID. Later connections check the pinned key for that server. The run writes `work/readiness-report.md` and `work/kubeconfig` on the Mac that runs Terraform.

If configuration fails, fix the reported error and rerun the apply command. Terraform retries a failed configuration step independently of the servers.

## Connect and check status

From the repository root, run `kubectl --kubeconfig work/kubeconfig get nodes` or `make status`.

## Saved plan workflow

```bash
TF_VAR_configure_on_apply=true make plan
bash scripts/with-hcloud-token.sh terraform -chdir=terraform apply kafka-sre-lab.tfplan
```

The first command writes `work/terraform-plan.txt` for review. The second applies the saved plan and runs setup. To configure servers provisioned by an infrastructure-only apply, run `make configure`. kubeadm init and join are guarded by existing configuration, Helm uses upgrade/install, Kubernetes resources use apply, and the PostgreSQL password is reused from its Secret.

## State strategy

Terraform uses local state because this is a standalone lab. Keep the entire repository working copy on encrypted local storage, restrict state and `.env` to mode 600, and copy state only through an encrypted channel if moving controllers. Do not put state in Git, cloud drives with broad sharing, or chat. Back up `terraform.tfstate` before routine Terraform upgrades.

## Blocked until provisioning

Live Terraform planning needs `HCLOUD_TOKEN` and an SSH public-key path. Live configuration needs the Terraform outputs and reachable servers.

