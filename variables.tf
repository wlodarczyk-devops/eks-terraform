variable "aws_region" {
  description = "AWS region to deploy EKS into."
  type        = string
}

variable "owner" {
  description = "Owner tag used to discover the existing VPC and applied to all resources."
  type        = string
}

variable "product" {
  description = "Product tag used to discover the existing VPC and applied to all resources."
  type        = string
}

variable "environment" {
  description = "Environment tag used to discover the existing VPC and applied to all resources."
  type        = string
}

variable "create_vpc" {
  description = "If true, create a new VPC and subnets for EKS. If false, use an existing VPC discovered by tags."
  type        = bool
  default     = false
}

variable "new_vpc_cidr" {
  description = "CIDR block for the new VPC when create_vpc is true."
  type        = string
  default     = "10.30.0.0/16"
}

variable "new_vpc_az_count" {
  description = "How many AZs to use for new VPC subnet creation."
  type        = number
  default     = 2

  validation {
    condition     = var.new_vpc_az_count > 0
    error_message = "new_vpc_az_count must be greater than 0."
  }
}

variable "new_vpc_private_subnet_cidrs" {
  description = "Optional explicit private subnet CIDRs for the new VPC. Leave empty to auto-calculate."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.new_vpc_private_subnet_cidrs) == 0 || length(var.new_vpc_private_subnet_cidrs) == var.new_vpc_az_count
    error_message = "new_vpc_private_subnet_cidrs must be empty or have exactly new_vpc_az_count entries."
  }
}

variable "new_vpc_public_subnet_cidrs" {
  description = "Optional explicit public subnet CIDRs for the new VPC. Leave empty to auto-calculate."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.new_vpc_public_subnet_cidrs) == 0 || length(var.new_vpc_public_subnet_cidrs) == var.new_vpc_az_count
    error_message = "new_vpc_public_subnet_cidrs must be empty or have exactly new_vpc_az_count entries."
  }
}

variable "new_vpc_enable_nat_gateway" {
  description = "Create NAT gateway resources for private subnet egress when create_vpc is true."
  type        = bool
  default     = true
}

variable "new_vpc_nat_ha" {
  description = "If true, create one NAT gateway per AZ. If false, create a single NAT gateway."
  type        = bool
  default     = false
}

variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "create_kubeconfig" {
  description = "If true, create a local kubeconfig file for this EKS cluster."
  type        = bool
  default     = true
}

variable "kubeconfig_path" {
  description = "Filesystem path where kubeconfig will be written."
  type        = string
  default     = "./kubeconfig"
}

variable "kubeconfig_context_name" {
  description = "Optional kubeconfig context name. Defaults to cluster name when null."
  type        = string
  default     = null
}

variable "kubeconfig_role_arn" {
  description = "Optional IAM role ARN to use in kubeconfig exec auth (aws eks get-token --role-arn)."
  type        = string
  default     = null
}

variable "cluster_version" {
  description = "EKS control plane version."
  type        = string
  default     = "1.31"
}

variable "endpoint_private_access" {
  description = "Enable private API endpoint access."
  type        = bool
  default     = true
}

variable "endpoint_public_access" {
  description = "Enable public API endpoint access."
  type        = bool
  default     = true
}

variable "public_access_cidrs" {
  description = "Allowed CIDR blocks for public endpoint access."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = var.endpoint_public_access ? length(var.public_access_cidrs) > 0 : true
    error_message = "When endpoint_public_access is true, at least one public_access_cidrs entry is required."
  }
}

variable "cluster_enabled_log_types" {
  description = "EKS control plane logs to enable."
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "subnet_selector" {
  description = "Subnet tags used to discover worker/control-plane subnets inside the selected VPC."
  type        = map(string)
  default = {
    tier = "private"
  }
}

variable "eks_managed_node_groups" {
  description = "Managed node groups to create."
  type = map(object({
    instance_types = list(string)
    capacity_type  = optional(string, "ON_DEMAND")
    min_size       = number
    max_size       = number
    desired_size   = number
    disk_size      = optional(number, 50)
    labels         = optional(map(string), {})
  }))
  default = {
    general = {
      instance_types = ["t3.large"]
      capacity_type  = "ON_DEMAND"
      min_size       = 2
      max_size       = 5
      desired_size   = 2
      disk_size      = 80
      labels = {
        role = "general"
      }
    }
  }
}

variable "cluster_addons" {
  description = "EKS managed addons to install. Pin addon_version values for predictable upgrades."
  type = map(object({
    addon_version     = optional(string)
    resolve_conflicts = optional(string, "OVERWRITE")
  }))
  default = {
    coredns    = {}
    kube-proxy = {}
    vpc-cni    = {}
  }
}

variable "tags" {
  description = "Additional tags to apply to all resources."
  type        = map(string)
  default     = {}
}
