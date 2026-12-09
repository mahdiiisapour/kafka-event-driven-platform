SHELL := /bin/bash
.DEFAULT_GOAL := help

.PHONY: help preflight init validate plan configure deploy-platform verify smoke-test kubeconfig status destroy-plan cleanup fmt

help:
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z_-]+:.*##/ {printf "%-18s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

preflight: ## Check local tools, configuration, and cost guardrails
	./scripts/preflight.sh

init: ## Initialize Terraform providers (does not create resources)
	terraform -chdir=terraform init

fmt: ## Format Terraform and check YAML readability
	terraform -chdir=terraform fmt -recursive

validate: ## Validate Terraform and Ansible syntax
	terraform -chdir=terraform validate
	ANSIBLE_CONFIG="$$PWD/ansible/ansible.cfg" ANSIBLE_LOCAL_TEMP="$$PWD/work/ansible-local" ansible-playbook -i ansible/inventory/example.yml ansible/playbooks/site.yml --syntax-check
	./tests/static.sh

plan: ## Create a saved Terraform plan; never applies it
	./scripts/terraform-plan.sh

configure: ## Post-apply: inventory, kubeadm, platform, and verification
	./scripts/configure-cluster.sh

deploy-platform: ## Reconcile cloud integrations, Traefik, Strimzi, Kafka, PostgreSQL
	./scripts/deploy-platform.sh

verify: ## Run non-destructive acceptance checks and write a report
	./scripts/verify.sh

smoke-test: ## Run disposable Kafka/PostgreSQL/Ingress smoke tests
	./scripts/smoke-test.sh

kubeconfig: ## Retrieve and rewrite a kubeconfig for public API access
	./scripts/get-kubeconfig.sh

status: ## Show nodes, workloads, PVCs, Kafka, and PostgreSQL
	./scripts/status.sh

destroy-plan: ## Produce a destroy plan only; never destroys resources
	terraform -chdir=terraform plan -destroy -out=destroy.tfplan

cleanup: ## Remove disposable learning and test workloads only
	./scripts/cleanup.sh

