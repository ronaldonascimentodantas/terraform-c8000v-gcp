# Terraform — Cisco C8000V Hybrid Connectivity on Google Cloud

Production-grade Terraform modules for deploying a **highly available Cisco Catalyst 8000V** topology on GCP, integrated with **Network Connectivity Center (NCC)** for dynamic route injection into the Andromeda SDN fabric.

## Architecture

```
On-Premises DC                        Google Cloud Platform
┌──────────────┐                ┌─────────────────────────────────────┐
│  Core/SD-WAN │── IPsec+GRE ──│  Transit VPC                        │
│  Edge Router │                │  ┌─────────┐  eBGP  ┌────────────┐ │
│              │────────────────│──│ C8000V-a │◄──────►│Cloud Router│ │
│              │────────────────│──│ C8000V-b │◄──────►│  (NCC Hub) │ │
│              │                │  └────┬─────┘        └────────────┘ │
└──────────────┘                │       │ ILB                         │
                                │       ▼                             │
                                │  Workload VPC (via VPC Peering)     │
                                └─────────────────────────────────────┘
```

## Modules

| Module | Description |
|--------|-------------|
| `modules/transit-vpc` | Transit VPC, subnets, firewall rules, VPC peering to workload VPC |
| `modules/c8000v` | HA pair of Cisco Catalyst 8000V instances with IOS-XE bootstrap |
| `modules/ncc` | NCC Hub, Router Appliance spokes, Cloud Router with eBGP peers |
| `modules/ilb` | Internal Passthrough Network Load Balancer with health checks |

## Prerequisites

- Terraform ≥ 1.5
- Google Cloud provider ≥ 5.0
- GCP project with Compute Engine API and Network Connectivity API enabled
- Cisco C8000V image available (Marketplace subscription or custom image)
- Service account with roles: `roles/compute.admin`, `roles/networkconnectivity.admin`, `roles/compute.networkAdmin`

## Quick Start

```bash
cd environments/dev
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
terraform init
terraform plan
terraform apply
```

## Validation

```bash
terraform fmt -recursive -check
terraform validate
checkov -d . --framework terraform
```

## Repository Structure

```
.
├── modules/
│   ├── transit-vpc/        # VPC, subnets, firewall, peering
│   ├── c8000v/             # Compute instances + bootstrap
│   ├── ncc/                # NCC Hub, spokes, Cloud Router, BGP
│   └── ilb/                # Internal LB + health checks
├── environments/
│   ├── dev/                # Dev tfvars + backend
│   └── prod/               # Prod tfvars + backend
├── scripts/
│   └── c8000v_bootstrap.tpl  # IOS-XE day-0 config template
├── docs/
│   └── architecture.md
├── main.tf                 # Root module composition
├── variables.tf            # Root input variables
├── outputs.tf              # Root outputs
├── versions.tf             # Provider + Terraform constraints
├── backend.tf              # GCS remote state
└── .github/workflows/ci.yml
```

## License

Apache 2.0
