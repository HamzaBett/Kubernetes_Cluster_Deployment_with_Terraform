output "node_group_name" {
  description = "Name of the EKS node group"
  value       = aws_eks_node_group.this.node_group_name
}

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = aws_eks_node_group.this.cluster_name
}
