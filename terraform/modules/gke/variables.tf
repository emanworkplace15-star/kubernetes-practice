#------------------------------------------------------------------------------
# PROJECT AND LOCATION
#------------------------------------------------------------------------------
variable "project_id" {
  description = "The GCP project ID where the cluster will be created"
  type        = string
}

variable "name" {
  description = "The name of the GKE cluster"
  type        = string
}

variable "region" {
  description = "The region for the cluster (used if regional = true)"
  type        = string
  default     = "us-central1"
}

variable "zones" {
  description = "Zones for the cluster nodes (first zone is master for zonal clusters)"
  type        = list(string)
  default     = []
}

variable "regional" {
  description = "Whether to create a regional cluster (true) or zonal cluster (false)"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# NETWORK CONFIGURATION
#------------------------------------------------------------------------------
variable "network" {
  description = "The VPC network name or self_link"
  type        = string
}

variable "subnetwork" {
  description = "The subnetwork name or self_link"
  type        = string
}

variable "network_project_id" {
  description = "The project ID of the shared VPC host (leave empty if not using shared VPC)"
  type        = string
  default     = ""
}

variable "ip_range_pods" {
  description = "The secondary IP range name for pods"
  type        = string
}

variable "ip_range_services" {
  description = "The secondary IP range name for services"
  type        = string
  default     = ""
}

variable "master_ipv4_cidr_block" {
  description = "The IP range in CIDR notation for the master network (required for private clusters)"
  type        = string
  default     = "172.16.0.0/28"
}

#------------------------------------------------------------------------------
# PRIVATE CLUSTER CONFIGURATION
#------------------------------------------------------------------------------
variable "enable_private_nodes" {
  description = "Whether nodes have internal IP addresses only"
  type        = bool
  default     = false
}

variable "enable_private_endpoint" {
  description = "Whether the master's internal IP is used as the cluster endpoint"
  type        = bool
  default     = false
}

variable "master_global_access_enabled" {
  description = "Whether the cluster master is accessible globally"
  type        = bool
  default     = true
}

variable "master_authorized_networks" {
  description = "List of master authorized networks with display_name and cidr_block"
  type = list(object({
    cidr_block   = string
    display_name = string
  }))
  default = null
}

#------------------------------------------------------------------------------
# CLUSTER FEATURES
#------------------------------------------------------------------------------
variable "kubernetes_version" {
  description = "The Kubernetes version for the master (null = latest)"
  type        = string
  default     = null
}

variable "release_channel" {
  description = "Release channel for GKE upgrades: RAPID, REGULAR, STABLE, or UNSPECIFIED"
  type        = string
  default     = "REGULAR"
  validation {
    condition     = var.release_channel == null || contains(["RAPID", "REGULAR", "STABLE", "UNSPECIFIED"], var.release_channel)
    error_message = "release_channel must be one of: RAPID, REGULAR, STABLE, UNSPECIFIED"
  }
}

variable "deletion_protection" {
  description = "Whether to enable deletion protection on the cluster"
  type        = bool
  default     = true
}

variable "remove_default_node_pool" {
  description = "Whether to remove the default node pool"
  type        = bool
  default     = true
}

variable "initial_node_count" {
  description = "Initial node count for the default node pool (before removal)"
  type        = number
  default     = 1
}

#------------------------------------------------------------------------------
# WORKLOAD IDENTITY
#------------------------------------------------------------------------------
variable "workload_identity" {
  description = "Enable Workload Identity for the cluster"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# CLUSTER AUTOSCALING (NODE AUTO-PROVISIONING)
#------------------------------------------------------------------------------
variable "cluster_autoscaling" {
  description = "Cluster autoscaling configuration for node auto-provisioning"
  type = object({
    enabled             = bool
    autoscaling_profile = optional(string, "BALANCED")
    min_cpu_cores       = optional(number, 0)
    max_cpu_cores       = optional(number, 0)
    min_memory_gb       = optional(number, 0)
    max_memory_gb       = optional(number, 0)
    gpu_resources = optional(list(object({
      resource_type = string
      minimum       = number
      maximum       = number
    })), [])
    auto_repair  = optional(bool, true)
    auto_upgrade = optional(bool, true)
    disk_size    = optional(number, 100)
    disk_type    = optional(string, "pd-standard")
    image_type   = optional(string, "COS_CONTAINERD")
  })
  default = {
    enabled = false
  }
}

#------------------------------------------------------------------------------
# CLUSTER ADDONS
#------------------------------------------------------------------------------
variable "http_load_balancing" {
  description = "Enable HTTP (L7) load balancing controller"
  type        = bool
  default     = true
}

variable "horizontal_pod_autoscaling" {
  description = "Enable Horizontal Pod Autoscaling"
  type        = bool
  default     = true
}

variable "network_policy" {
  description = "Enable network policy enforcement"
  type        = bool
  default     = true
}

variable "network_policy_provider" {
  description = "Network policy provider (CALICO or PROVIDER_UNSPECIFIED)"
  type        = string
  default     = "CALICO"
}

variable "dns_cache" {
  description = "Enable NodeLocal DNSCache"
  type        = bool
  default     = false
}

variable "gce_pd_csi_driver" {
  description = "Enable the GCE Persistent Disk CSI Driver"
  type        = bool
  default     = true
}

variable "gcs_fuse_csi_driver" {
  description = "Enable the GCS FUSE CSI Driver"
  type        = bool
  default     = false
}


variable "enable_vertical_pod_autoscaling" {
  description = "Enable Vertical Pod Autoscaling"
  type        = bool
  default     = false
}

variable "config_connector" {
  description = "Enable Config Connector addon"
  type        = bool
  default     = false
}

variable "gke_backup_agent_config" {
  description = "Enable GKE Backup agent"
  type        = bool
  default     = false
}

variable "enable_secret_manager_addon" {
  description = "Enable Secret Manager addon"
  type        = bool
  default     = false
}

#------------------------------------------------------------------------------
# NODE POOLS
#------------------------------------------------------------------------------
variable "node_pools" {
  description = "List of node pool configurations"
  type        = list(any)
  default     = []
}

variable "windows_node_pools" {
  description = "List of Windows-based node pool configurations"
  type        = list(any)
  default     = []
}

variable "node_pools_labels" {
  description = "Map of labels to apply to each node pool by name"
  type        = map(map(string))
  default     = {}
}

variable "node_pools_metadata" {
  description = "Map of metadata to apply to each node pool by name"
  type        = map(map(string))
  default     = {}
}

variable "node_pools_taints" {
  description = "Map of taints to apply to each node pool by name"
  type = map(list(object({
    key    = string
    value  = string
    effect = string
  })))
  default = {}
}

variable "node_pools_tags" {
  description = "Map of network tags to apply to each node pool by name"
  type        = map(list(string))
  default     = {}
}

variable "node_pools_oauth_scopes" {
  description = "Map of OAuth scopes for each node pool by name"
  type        = map(list(string))
  default     = {}
}

#------------------------------------------------------------------------------
# LOGGING AND MONITORING
#------------------------------------------------------------------------------
variable "logging_enabled_components" {
  description = "List of logging components to enable"
  type        = list(string)
  default     = ["SYSTEM_COMPONENTS", "WORKLOADS"]
}

variable "monitoring_enabled_components" {
  description = "List of monitoring components to enable"
  type        = list(string)
  default     = ["SYSTEM_COMPONENTS"]
}

variable "enable_managed_prometheus" {
  description = "Enable Google Cloud Managed Prometheus"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# MAINTENANCE WINDOW
#------------------------------------------------------------------------------
variable "maintenance_start_time" {
  description = "Start time for maintenance window in RFC3339 format"
  type        = string
  default     = "2024-01-01T02:00:00Z"
}

variable "maintenance_end_time" {
  description = "End time for maintenance window in RFC3339 format"
  type        = string
  default     = "2024-01-01T06:00:00Z"
}

variable "maintenance_recurrence" {
  description = "Recurrence rule for maintenance window (RRULE format)"
  type        = string
  default     = "FREQ=DAILY"
}

variable "maintenance_exclusions" {
  description = "List of maintenance exclusions"
  type = list(object({
    name            = string
    start_time      = string
    end_time        = string
    exclusion_scope = optional(string, "NO_UPGRADES")
  }))
  default = []
}

#------------------------------------------------------------------------------
# SERVICE ACCOUNT
#------------------------------------------------------------------------------
variable "create_service_account" {
  description = "Whether to create a new service account for nodes"
  type        = bool
  default     = true
}

variable "service_account" {
  description = "Existing service account email (if create_service_account = false)"
  type        = string
  default     = ""
}

variable "service_account_name" {
  description = "Name for the created service account"
  type        = string
  default     = ""
}

variable "grant_registry_access" {
  description = "Grant service account access to Container Registry and Artifact Registry"
  type        = bool
  default     = true
}

#------------------------------------------------------------------------------
# FIREWALL
#------------------------------------------------------------------------------
variable "add_cluster_firewall_rules" {
  description = "Create additional firewall rules for the cluster"
  type        = bool
  default     = false
}

variable "add_master_webhook_firewall_rules" {
  description = "Create firewall rules for webhooks (443, 8443, 9443)"
  type        = bool
  default     = false
}

variable "firewall_priority" {
  description = "Priority for firewall rules"
  type        = number
  default     = 1000
}

variable "firewall_inbound_ports" {
  description = "List of TCP ports for inbound firewall rules"
  type        = list(string)
  default     = ["8443", "9443", "15017"]
}

#------------------------------------------------------------------------------
# EXTERNAL DNS / WORKLOAD IDENTITY SERVICE ACCOUNTS
#------------------------------------------------------------------------------
variable "create_external_dns_sa" {
  description = "Create a service account for External DNS with Workload Identity"
  type        = bool
  default     = false
}

variable "external_dns_sa_name" {
  description = "Name for the External DNS GCP service account"
  type        = string
  default     = "external-dns"
}

variable "external_dns_k8s_namespace" {
  description = "Kubernetes namespace for External DNS"
  type        = string
  default     = "external-dns"
}

variable "external_dns_k8s_sa_name" {
  description = "Kubernetes service account name for External DNS"
  type        = string
  default     = "external-dns"
}

#------------------------------------------------------------------------------
# DNS AND IP MASQ CONFIGURATION
#------------------------------------------------------------------------------
variable "stub_domains" {
  description = "Map of stub domains to upstream DNS servers for kube-dns"
  type        = map(list(string))
  default     = {}
}

variable "upstream_nameservers" {
  description = "List of upstream DNS servers for kube-dns"
  type        = list(string)
  default     = []
}

variable "non_masquerade_cidrs" {
  description = "List of CIDRs to exclude from IP masquerading"
  type        = list(string)
  default     = []
}

variable "ip_masq_resync_interval" {
  description = "Resync interval for IP masq agent"
  type        = string
  default     = "60s"
}

variable "ip_masq_link_local" {
  description = "Whether to masquerade traffic to link-local addresses"
  type        = bool
  default     = false
}

#------------------------------------------------------------------------------
# LABELS AND TAGS
#------------------------------------------------------------------------------
variable "cluster_resource_labels" {
  description = "Labels to apply to GKE cluster resource"
  type        = map(string)
  default     = {}
}
