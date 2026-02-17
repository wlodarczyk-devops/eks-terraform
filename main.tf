locals {
  discovery_tags = {
    owner       = var.owner
    product     = var.product
    environment = var.environment
  }

  common_tags = merge(local.discovery_tags, var.tags)

  selected_vpc_id     = var.create_vpc ? module.vpc[0].vpc_id : data.aws_vpc.selected[0].id
  selected_subnet_ids = var.create_vpc ? module.vpc[0].private_subnet_ids : data.aws_subnets.selected[0].ids

  kubeconfig_context_name = var.kubeconfig_context_name == null ? module.eks.cluster_name : var.kubeconfig_context_name
  kubeconfig_exec_args = concat(
    ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.aws_region],
    var.kubeconfig_role_arn == null ? [] : ["--role-arn", var.kubeconfig_role_arn]
  )
  kubeconfig_content = yamlencode({
    apiVersion = "v1"
    kind       = "Config"
    clusters = [
      {
        name = module.eks.cluster_name
        cluster = {
          server                       = module.eks.cluster_endpoint
          "certificate-authority-data" = module.eks.cluster_certificate_authority_data
        }
      }
    ]
    contexts = [
      {
        name = local.kubeconfig_context_name
        context = {
          cluster = module.eks.cluster_name
          user    = module.eks.cluster_name
        }
      }
    ]
    "current-context" = local.kubeconfig_context_name
    users = [
      {
        name = module.eks.cluster_name
        user = {
          exec = {
            apiVersion = "client.authentication.k8s.io/v1beta1"
            command    = "aws"
            args       = local.kubeconfig_exec_args
          }
        }
      }
    ]
  })
}

data "aws_vpc" "selected" {
  count = var.create_vpc ? 0 : 1

  filter {
    name   = "tag:owner"
    values = [var.owner]
  }

  filter {
    name   = "tag:product"
    values = [var.product]
  }

  filter {
    name   = "tag:environment"
    values = [var.environment]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

data "aws_subnets" "selected" {
  count = var.create_vpc ? 0 : 1

  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.selected[0].id]
  }

  dynamic "filter" {
    for_each = var.subnet_selector
    content {
      name   = "tag:${filter.key}"
      values = [filter.value]
    }
  }
}

module "vpc" {
  source = "./modules/vpc"
  count  = var.create_vpc ? 1 : 0

  cluster_name         = var.cluster_name
  vpc_cidr             = var.new_vpc_cidr
  az_count             = var.new_vpc_az_count
  private_subnet_cidrs = var.new_vpc_private_subnet_cidrs
  public_subnet_cidrs  = var.new_vpc_public_subnet_cidrs
  enable_nat_gateway   = var.new_vpc_enable_nat_gateway
  nat_ha               = var.new_vpc_nat_ha
  tags                 = local.common_tags
}

module "eks" {
  source = "./modules/eks"

  cluster_name              = var.cluster_name
  cluster_version           = var.cluster_version
  subnet_ids                = local.selected_subnet_ids
  endpoint_private_access   = var.endpoint_private_access
  endpoint_public_access    = var.endpoint_public_access
  public_access_cidrs       = var.public_access_cidrs
  cluster_enabled_log_types = var.cluster_enabled_log_types
  eks_managed_node_groups   = var.eks_managed_node_groups
  cluster_addons            = var.cluster_addons
  tags                      = local.common_tags
}

resource "local_sensitive_file" "kubeconfig" {
  count = var.create_kubeconfig ? 1 : 0

  filename        = var.kubeconfig_path
  content         = local.kubeconfig_content
  file_permission = "0600"
}
