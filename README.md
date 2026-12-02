# Expose Localhost Securely with zrok — Labs

The files the labs run, for the CawachLabs course **Expose Localhost Securely with zrok: n8n, MCP, Ollama & SSH** (zrok 2.0, hosted and self-hosted), by Girish Reddy.

**➡ Take the course:** [Expose Localhost Securely with zrok on Udemy](https://cawachlabs.com/go/zr2-enroll) · [course page](https://cawachlabs.com/courses/zr2/)

Each lab lecture on Udemy has its own lab guide (PDF) with every command, the output you should see, and what to do when something goes wrong. This repository holds the files those guides tell you to run.

## Before you start

- Your workstation commands are **Windows PowerShell** (`PS>`); commands on the lab machines are **bash** (`host$`). Each lab guide marks which is which.
- Open a **fresh PowerShell window** for each lab part; every block starts with its own `cd`.
- Secrets never go in git: copy `terraform.tfvars.example` → `terraform.tfvars` and fill it in locally. On the server, `make-env.sh` writes the `.env` file and makes its secrets there.
- OpenTofu: always `tofu plan -out plan.tfplan`, read it, then `tofu apply plan.tfplan`.
- Each lab ends with a **Cleanup** section — run it to stop cloud costs.

## Module map

Module 1 has no lab. Modules 3, 4, 6 and 10 use the machines and files of earlier modules, with the commands in their lab guides, so they have no folder here.

| Module | Folder | What you build |
|---|---|---|
| **2 — Hosted quickstart** | [`m02-hosted-quickstart/tofu/peer/`](m02-hosted-quickstart/tofu/peer/) | OpenTofu for the second machine: one small Ubuntu VM in Azure that opens your private shares, and later runs the zrok agent as a user service |
| **5 — Self-host with Docker Compose** | [`m05-self-host-docker/tofu/docker/`](m05-self-host-docker/tofu/docker/) · [`m05-self-host-docker/docker/zrok2-instance/`](m05-self-host-docker/docker/zrok2-instance/) | OpenTofu for the Docker host, `make-env.sh` (writes `.env`: your zone, every pinned version, the secrets), and `compose.production.yml`, loaded after zrok's own compose files |
| **7 — Production hardening** | [`m07-production-hardening/docker/`](m07-production-hardening/docker/) | `enable-metrics.sh`: turns on metrics for a running instance and backs up every file it changes |
| **8 — Scale on Kubernetes** | [`m08-scale-on-kubernetes/tofu/aks/`](m08-scale-on-kubernetes/tofu/aks/) · [`m08-scale-on-kubernetes/kubernetes/`](m08-scale-on-kubernetes/kubernetes/) | OpenTofu for a two-machine Azure Kubernetes Service (AKS) cluster and its PostgreSQL database, and the Helm values and manifests for certificates, OpenZiti, RabbitMQ and zrok |
| **9 — Operate** | [`m09-operate/docker/`](m09-operate/docker/) | `compose.backup.yml`: backups with docker-volume-backup |

## Licensing

- **Code** (`*.tf`, `*.sh`, `*.yml`, `*.yaml`, `scripts/`) — [MIT](LICENSE)
- **Lab text, PDFs, diagrams** (`*.md`, `*.pdf`, images) — [CC BY-NC-ND 4.0](LICENSE-docs.md)
- **Trademarks:** the CawachLabs name and logo are licensed under neither. Team training? **hello@cawachlabs.com**

*This course and repo are not affiliated with or endorsed by the zrok or OpenZiti projects.*
