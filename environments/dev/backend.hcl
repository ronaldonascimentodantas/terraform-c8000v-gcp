# Dev environment backend override
# Usage: terraform init -backend-config=environments/dev/backend.hcl

bucket = "my-project-terraform-state-dev"
prefix = "terraform/c8000v-hybrid/dev"
