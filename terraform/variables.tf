#------------------------------------------------------------------------------
# PROJECT AND LOCATION
#------------------------------------------------------------------------------
variable "project_id" {
  description = "The GCP project ID"
  type        = string
}

variable "region" {
  description = "The region to deploy resources"
  type        = string
  default     = "us-central1"
}

variable "zones" {
  description = "Zones for the cluster"
  type        = list(string)
  default     = []
}

variable "regional" {
  description = "Create a regional cluster"
  type        = bool
  default     = false
}

variable "environment" {
  description = "Environment name (e.g., production, staging)"
  type        = string
  default     = "production"
}

#------------------------------------------------------------------------------
# CLUSTER
#------------------------------------------------------------------------------
variable "cluster_name" {
  description = "The name of the GKE cluster"
  type        = string
  default     = "production-cluster"
}

variable "deletion_protection" {
  description = "Enable deletion protection"
  type        = bool
  default     = false
}

variable "release_channel" {
  description = "Release channel for GKE"
  type        = string
  default     = "REGULAR"
}

variable "workload_identity" {
  description = "Enable Workload Identity"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# NETWORK
#------------------------------------------------------------------------------
variable "network_name" {
  description = "The name of the VPC network"
  type        = string
  default     = "gke-network"
}

variable "subnet_name" {
  description = "The name of the subnet"
  type        = string
  default     = "gke-subnet"
}

variable "subnet_cidr" {
  description = "The CIDR range for the subnet"
  type        = string
  default     = "10.0.0.0/16"
}

variable "pods_range_name" {
  description = "The name of the secondary range for pods"
  type        = string
  default     = "pods-range"
}

variable "pods_cidr" {
  description = "The secondary CIDR range for pods"
  type        = string
  default     = "10.1.0.0/16"
}

variable "services_range_name" {
  description = "The name of the secondary range for services"
  type        = string
  default     = "services-range"
}

variable "services_cidr" {
  description = "The secondary CIDR range for services"
  type        = string
  default     = "10.2.0.0/16"
}

#------------------------------------------------------------------------------
# PRIVATE CLUSTER
#------------------------------------------------------------------------------
variable "enable_private_nodes" {
  description = "Enable private nodes"
  type        = bool
  default     = false
}

variable "enable_private_endpoint" {
  description = "Enable private endpoint"
  type        = bool
  default     = false
}

variable "master_ipv4_cidr_block" {
  description = "Master CIDR block"
  type        = string
  default     = "172.16.0.0/28"
}

variable "master_authorized_networks" {
  description = "Master authorized networks"
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = null
}

#------------------------------------------------------------------------------
# NODE POOLS
#------------------------------------------------------------------------------
variable "node_pools" {
  description = "List of node pool configurations"
  type        = list(any)
  default = [
    {
      name         = "primary-pool"
      machine_type = "e2-standard-4"
      min_count    = 1
      max_count    = 5
    }
  ]
}

#------------------------------------------------------------------------------
# CLUSTER AUTOSCALING
#------------------------------------------------------------------------------
variable "cluster_autoscaling" {
  description = "Cluster autoscaling configuration"
  type = object({
    enabled             = bool
    autoscaling_profile = optional(string, "BALANCED")
    min_cpu_cores       = optional(number, 0)
    max_cpu_cores       = optional(number, 0)
    min_memory_gb       = optional(number, 0)
    max_memory_gb       = optional(number, 0)
  })
  default = {
    enabled = false
  }
}

#------------------------------------------------------------------------------
# ADDONS
#------------------------------------------------------------------------------
variable "http_load_balancing" {
  description = "Enable HTTP load balancing"
  type        = bool
  default     = true
}

variable "horizontal_pod_autoscaling" {
  description = "Enable HPA"
  type        = bool
  default     = true
}

variable "network_policy" {
  description = "Enable network policy"
  type        = bool
  default     = true
}

variable "dns_cache" {
  description = "Enable DNS cache"
  type        = bool
  default     = false
}

variable "gce_pd_csi_driver" {
  description = "Enable GCE PD CSI driver"
  type        = bool
  default     = true
}

variable "enable_vertical_pod_autoscaling" {
  description = "Enable VPA"
  type        = bool
  default     = false
}

variable "enable_managed_prometheus" {
  description = "Enable managed Prometheus"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# MAINTENANCE
#------------------------------------------------------------------------------
variable "maintenance_start_time" {
  description = "Maintenance window start time"
  type        = string
  default     = "2024-01-01T02:00:00Z"
}

variable "maintenance_end_time" {
  description = "Maintenance window end time"
  type        = string
  default     = "2024-01-01T06:00:00Z"
}

variable "maintenance_recurrence" {
  description = "Maintenance recurrence"
  type        = string
  default     = "FREQ=DAILY"
}

#------------------------------------------------------------------------------
# SERVICE ACCOUNT
#------------------------------------------------------------------------------
variable "create_service_account" {
  description = "Create a service account for nodes"
  type        = bool
  default     = true
}

variable "grant_registry_access" {
  description = "Grant registry access"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# FIREWALL
#------------------------------------------------------------------------------
variable "add_cluster_firewall_rules" {
  description = "Add cluster firewall rules"
  type        = bool
  default     = true
}

variable "add_master_webhook_firewall_rules" {
  description = "Add webhook firewall rules"
  type        = bool
  default     = false
}

#------------------------------------------------------------------------------
# LABELS
#------------------------------------------------------------------------------
variable "cluster_resource_labels" {
  description = "Cluster resource labels"
  type        = map(string)
  default     = {}
}

#------------------------------------------------------------------------------
# APPLICATION VARIABLES
#------------------------------------------------------------------------------
variable "dockerhub_username" {
  description = "DockerHub username for pulling images"
  type        = string
  sensitive   = true
}

variable "dockerhub_token" {
  description = "DockerHub access token"
  type        = string
  sensitive   = true
}

variable "backend_image" {
  description = "Docker image for the backend application"
  type        = string
  default     = "emman159/product_backend:developer-latest"
}

variable "backend_replicas" {
  description = "Number of backend replicas"
  type        = number
  default     = 2
}

#------------------------------------------------------------------------------
# MONGODB VARIABLES
#------------------------------------------------------------------------------
variable "mongodb_username" {
  description = "MongoDB root username"
  type        = string
  default     = "user"
}

variable "mongodb_password" {
  description = "MongoDB root password"
  type        = string
  sensitive   = true
}

variable "mongodb_database" {
  description = "MongoDB database name"
  type        = string
  default     = "mydb"
}

variable "mongodb_storage_size" {
  description = "Storage size for MongoDB PVC"
  type        = string
  default     = "10Gi"
}
