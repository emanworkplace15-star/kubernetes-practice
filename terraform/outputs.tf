#------------------------------------------------------------------------------
# CLUSTER OUTPUTS
#------------------------------------------------------------------------------
output "cluster_name" {
  description = "The name of the GKE cluster"
  value       = module.gke.cluster_name
}

output "cluster_endpoint" {
  description = "The endpoint for the GKE cluster"
  value       = module.gke.cluster_endpoint
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "The CA certificate for the GKE cluster"
  value       = module.gke.cluster_ca_certificate
  sensitive   = true
}

output "cluster_location" {
  description = "The location of the GKE cluster"
  value       = module.gke.cluster_location
}

output "cluster_self_link" {
  description = "The self link of the GKE cluster"
  value       = module.gke.cluster_self_link
}

output "node_pools_names" {
  description = "List of node pool names"
  value       = module.gke.node_pools_names
}

output "service_account_email" {
  description = "The email of the GKE nodes service account"
  value       = module.gke.service_account_email
}

output "get_credentials_command" {
  description = "Command to get cluster credentials"
  value       = module.gke.get_credentials_command
}

#------------------------------------------------------------------------------
# NETWORK OUTPUTS
#------------------------------------------------------------------------------
output "network_name" {
  description = "The name of the VPC network"
  value       = google_compute_network.vpc.name
}

output "subnet_name" {
  description = "The name of the subnet"
  value       = google_compute_subnetwork.subnet.name
}

# #------------------------------------------------------------------------------
# # APPLICATION OUTPUTS
# #------------------------------------------------------------------------------
# output "backend_service_ip" {
#   description = "The external IP of the backend LoadBalancer service"
#   value       = kubernetes_service.backend.status[0].load_balancer[0].ingress[0].ip
# }

# output "backend_url" {
#   description = "The URL to access the backend service"
#   value       = "http://${kubernetes_service.backend.status[0].load_balancer[0].ingress[0].ip}:3000"
# }

# output "namespace" {
#   description = "The Kubernetes namespace for the application"
#   value       = kubernetes_namespace.product_backend.metadata[0].name
# }
