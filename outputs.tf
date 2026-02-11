output "vpc_id" {
  description = "VPC ID used for EKS."
  value       = local.selected_vpc_id
}

output "subnet_ids" {
  description = "Subnet IDs used for EKS."
  value       = local.selected_subnet_ids
}

output "vpc_mode" {
  description = "Whether EKS used a new VPC or an existing discovered VPC."
  value       = var.create_vpc ? "new" : "existing"
}

output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_arn" {
  description = "EKS cluster ARN."
  value       = module.eks.cluster_arn
}

output "cluster_endpoint" {
  description = "EKS API server endpoint."
  value       = module.eks.cluster_endpoint
}

output "cluster_security_group_id" {
  description = "Cluster security group ID."
  value       = module.eks.cluster_security_group_id
}

output "node_group_arns" {
  description = "Node group ARNs by name."
  value       = module.eks.node_group_arns
}

output "kubeconfig_path" {
  description = "Path to generated kubeconfig file when create_kubeconfig is true."
  value       = var.create_kubeconfig ? local_sensitive_file.kubeconfig[0].filename : null
}
