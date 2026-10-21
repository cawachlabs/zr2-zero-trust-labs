# zrok 2.0: Hosted and Self-Hosted — Labs

> Skeleton of the public `zr2-zero-trust-labs` repo. Published one-way from the dev repo by `tools/publish-student.ps1` (allowlist copy → human diff review → push); nothing merges back. This folder is the template the first publish seeds.

Hands-on labs, IaC, and cheat-sheets for **zrok 2.0: Hosted and Self-Hosted** — the companion repo to the course:

**➡ Take the course:** {{UDEMY_URL}}?couponCode=GITHUB-{{MONTH}}

## Before you start

- Your workstation commands are **Windows PowerShell** (`PS>`); commands inside the lab VMs are **bash** (`host$`). Each lab guide marks which is which.
- Open a **fresh PowerShell window** for each lab part; every block starts with its own `cd`.
- Secrets never go in git: copy `.env.example` → `.env` and `terraform.tfvars.example` → `terraform.tfvars`, fill them in locally.
- OpenTofu/Terraform: always `tofu plan -out plan.tfplan`, read it, then `tofu apply plan.tfplan`.
- Each lab ends with a **Cleanup** section — run it to stop cloud costs.

## Module map

Keep this table complete — one row per module, added as each module ships. No module is published yet.

| Module | Folder | What you build |
|---|---|---|

## Licensing

- Code (`*.tf`, `scripts/`) — **MIT** ([LICENSE](LICENSE))
- Lab text, PDFs, diagrams (`*.md`, `*.pdf`) — **CC BY-NC-ND 4.0** ([LICENSE-docs.md](LICENSE-docs.md))
- **Trademarks:** the CawachLabs name and logo are licensed under neither. Team training? hello@cawachlabs.com

*This course and repo are not affiliated with or endorsed by the zrok or OpenZiti projects or NetFoundry.*
