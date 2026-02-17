variable "cluster_name" {
  description = "EKS cluster name used for subnet discovery tags."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
}

variable "az_count" {
  description = "Number of AZs/subnet pairs to create."
  type        = number
}

variable "private_subnet_cidrs" {
  description = "Optional explicit private subnet CIDRs. Leave empty to auto-calculate."
  type        = list(string)
  default     = []
}

variable "public_subnet_cidrs" {
  description = "Optional explicit public subnet CIDRs. Leave empty to auto-calculate."
  type        = list(string)
  default     = []
}

variable "enable_nat_gateway" {
  description = "Create NAT gateway resources for private subnet egress."
  type        = bool
  default     = true
}

variable "nat_ha" {
  description = "If true, create one NAT gateway per AZ. If false, create a single NAT gateway."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to all VPC resources."
  type        = map(string)
  default     = {}
}
