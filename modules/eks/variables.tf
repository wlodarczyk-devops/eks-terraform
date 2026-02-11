variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "cluster_version" {
  description = "EKS cluster version."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs for EKS and node groups."
  type        = list(string)
}

variable "endpoint_private_access" {
  description = "Enable private API endpoint access."
  type        = bool
}

variable "endpoint_public_access" {
  description = "Enable public API endpoint access."
  type        = bool
}

variable "public_access_cidrs" {
  description = "Allowed CIDRs for public API endpoint."
  type        = list(string)
}

variable "cluster_enabled_log_types" {
  description = "Control plane log types."
  type        = list(string)
}

variable "eks_managed_node_groups" {
  description = "Managed node group definitions."
  type = map(object({
    instance_types = list(string)
    capacity_type  = optional(string, "ON_DEMAND")
    min_size       = number
    max_size       = number
    desired_size   = number
    disk_size      = optional(number, 50)
    labels         = optional(map(string), {})
  }))
}

variable "cluster_addons" {
  description = "EKS managed addons."
  type = map(object({
    addon_version     = optional(string)
    resolve_conflicts = optional(string, "OVERWRITE")
  }))
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default     = {}
}
