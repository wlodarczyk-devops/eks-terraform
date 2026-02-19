# Simple EKS Terraform (Existing or New VPC)

This project deploys a **EKS cluster** with:

- EKS control plane
- EKS managed node groups (on-demand by default)
- Core managed addons required for cluster health (`coredns`, `kube-proxy`, `vpc-cni`)
- Optional local kubeconfig generation
- Optional VPC creation (or use existing VPC discovered by tags)
- IMDSv2 hardening on worker nodes (`http_tokens=required`, hop limit `1`)

## Project Structure

- `versions.tf`: Terraform/provider version constraints
- `providers.tf`: AWS provider and default tags
- `variables.tf`: root variables
- `main.tf`: VPC selection/creation, EKS module call, kubeconfig file generation
- `outputs.tf`: root outputs
- `modules/vpc`: VPC resources (used only when `create_vpc = true`)
- `modules/eks`: EKS resources
- `terraform.tfvars.example`: sample values

## Deployment Modes

### 1. Use existing VPC
Set:

```hcl
create_vpc = false
```

The code discovers an existing VPC by tags:

- `owner`
- `product`
- `environment`

Then it discovers subnets in that VPC using `subnet_selector` (default `tier = "private"`).

### 2. Create a new VPC
Set:

```hcl
create_vpc = true
```

The `modules/vpc` module creates:

- VPC
- Internet Gateway
- Public and private subnets across `new_vpc_az_count` AZs
- Public and private route tables
- Optional NAT gateway(s) (`new_vpc_enable_nat_gateway = true`) using `new_vpc_nat_ha`:
  - `true` = one NAT gateway per AZ
  - `false` = one shared NAT gateway

## What EKS Module Creates

Inside `modules/eks`:

- IAM role for EKS control plane + `AmazonEKSClusterPolicy`
- EKS cluster
- EKS API authentication mode set to `API_AND_CONFIG_MAP` (required for `aws_eks_access_entry`)
- EKS access entry for the current Terraform caller principal ARN
- EKS access policy association granting `AmazonEKSClusterAdminPolicy` at cluster scope
- IAM role for nodes + required managed policies:
  - `AmazonEKSWorkerNodePolicy`
  - `AmazonEKS_CNI_Policy`
  - `AmazonEC2ContainerRegistryReadOnly`
- Launch templates for node groups with IMDSv2 hardening
- EKS managed node groups (node group `version` is set from `cluster_version`)
- EKS managed addons (`coredns`, `kube-proxy`, `vpc-cni`)

## Cluster Access Entry

The EKS module creates:

- `aws_eks_access_entry` for `data.aws_caller_identity.current.arn`
- `aws_eks_access_policy_association` with:
  - policy: `AmazonEKSClusterAdminPolicy`
  - scope: cluster

This gives the IAM principal running Terraform admin access to the cluster API.

Important:

- If Terraform is run from a temporary STS assumed-role session ARN, EKS may reject that principal format.
- In that case, use a direct IAM role ARN to apply Terraform.

## Kubeconfig Generation

If enabled:

```hcl
create_kubeconfig = true
```

Terraform writes kubeconfig to `kubeconfig_path` using cluster endpoint/CA and `aws eks get-token` exec auth.

Requirements for using generated kubeconfig:

- AWS CLI installed
- Valid AWS credentials/profile in your shell/session

## Addon Version Pinning

Addon versions are pinned in:

- `terraform.tfvars`
- `terraform.tfvars.example`

Current pinned versions:

- `coredns`: `v1.12.3-eksbuild.1`
- `kube-proxy`: `v1.34.0-eksbuild.2`
- `vpc-cni`: `v1.20.4-eksbuild.2`

Pins prevent unexpected addon upgrades, but versions must match your cluster Kubernetes version and AWS region support.

If AWS rejects a pinned version, either update the pin to a supported version or remove `addon_version` (use `{}`) and let EKS choose a compatible default.

## Built-in Input Validations

The root module validates:

- `new_vpc_az_count > 0`
- if custom subnet CIDRs are provided, their count must match `new_vpc_az_count`
- when `endpoint_public_access = true`, `public_access_cidrs` must not be empty

## Usage

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan
terraform apply
```

## Practical Notes

- Restrict `public_access_cidrs` to your real public IP ranges (office/VPN/NAT), not broad CIDRs.
- Keep addon versions pinned and review before upgrading cluster version.
