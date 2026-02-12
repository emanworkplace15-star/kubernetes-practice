#------------------------------------------------------------------------------
# CLUSTER OUTPUTS
#------------------------------------------------------------------------------
output "cluster_id" {
  description = "The unique identifier of the cluster"
  value       = google_container_cluster.primary.id
}

output "cluster_name" {
  description = "The name of the cluster"
  value       = google_container_cluster.primary.name
}

output "cluster_location" {
  description = "The location of the cluster"
  value       = google_container_cluster.primary.location
}

output "cluster_self_link" {
  description = "The self_link of the cluster"
  value       = google_container_cluster.primary.self_link
}

output "cluster_endpoint" {
  description = "The IP address of the cluster master endpoint"
  value       = google_container_cluster.primary.endpoint
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "The public certificate of the cluster (base64 encoded)"
  value       = google_container_cluster.primary.master_auth[0].cluster_ca_certificate
  sensitive   = true
}

output "cluster_master_version" {
  description = "The current version of the master in the cluster"
  value       = google_container_cluster.primary.master_version
}

output "region" {
  description = "The region of the cluster"
  value       = local.region
}

output "zones" {
  description = "The zones of the cluster"
  value       = local.node_locations
}

output "type" {
  description = "The type of cluster (regional or zonal)"
  value       = local.cluster_type
}

#------------------------------------------------------------------------------
# NODE POOL OUTPUTS
#------------------------------------------------------------------------------
output "node_pools_names" {
  description = "List of node pool names"
  value       = [for pool in google_container_node_pool.pools : pool.name]
}

output "node_pools_versions" {
  description = "Map of node pool names to their versions"
  value       = { for k, pool in google_container_node_pool.pools : k => pool.version }
}

#------------------------------------------------------------------------------
# SERVICE ACCOUNT OUTPUTS
#------------------------------------------------------------------------------
output "service_account_email" {
  description = "The email of the GKE nodes service account"
  value       = local.service_account_email
}

output "external_dns_sa_email" {
  description = "The email of the External DNS service account"
  value       = var.create_external_dns_sa ? google_service_account.external_dns[0].email : null
}

#------------------------------------------------------------------------------
# WORKLOAD IDENTITY OUTPUTS
#------------------------------------------------------------------------------
output "workload_identity_pool" {
  description = "The Workload Identity pool for the cluster"
  value       = local.workload_identity_pool
}

#------------------------------------------------------------------------------
# NETWORK OUTPUTS
#------------------------------------------------------------------------------
output "network_name" {
  description = "The name of the VPC network"
  value       = var.network
}

output "subnetwork_name" {
  description = "The name of the subnetwork"
  value       = var.subnetwork
}

output "master_ipv4_cidr_block" {
  description = "The IP range for the master network"
  value       = var.enable_private_nodes ? var.master_ipv4_cidr_block : null
}

#------------------------------------------------------------------------------
# CONNECTION OUTPUTS
#------------------------------------------------------------------------------
output "get_credentials_command" {
  description = "gcloud command to get cluster credentials"
  value       = "gcloud container clusters get-credentials ${google_container_cluster.primary.name} --${var.regional ? "region" : "zone"} ${local.location} --project ${var.project_id}"
}

output "kubernetes_provider_config" {
  description = "Configuration for kubernetes provider"
  value = {
    host                   = "https://${google_container_cluster.primary.endpoint}"
    cluster_ca_certificate = base64decode(google_container_cluster.primary.master_auth[0].cluster_ca_certificate)
  }
  sensitive = true
}
