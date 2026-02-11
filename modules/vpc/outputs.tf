output "vpc_id" {
  description = "Created VPC ID."
  value       = aws_vpc.this.id
}

output "private_subnet_ids" {
  description = "Created private subnet IDs for EKS."
  value       = [for subnet in aws_subnet.private : subnet.id]
}

output "public_subnet_ids" {
  description = "Created public subnet IDs."
  value       = [for subnet in aws_subnet.public : subnet.id]
}
