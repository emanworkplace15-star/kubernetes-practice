#------------------------------------------------------------------------------
# GKE CLUSTER
#------------------------------------------------------------------------------
resource "google_container_cluster" "primary" {
  provider = google-beta

  name     = local.cluster_name_computed
  location = local.location
  project  = var.project_id

  # Deletion protection
  deletion_protection = var.deletion_protection

  # Network configuration
  network    = var.network
  subnetwork = var.subnetwork

  # Regional clusters can specify node_locations
  node_locations = var.regional && length(local.node_locations) > 0 ? local.node_locations : null

  # VPC-native cluster with secondary ranges
  ip_allocation_policy {
    cluster_secondary_range_name  = var.ip_range_pods
    services_secondary_range_name = var.ip_range_services != "" ? var.ip_range_services : null
  }

  # Remove default node pool - we manage pools separately
  remove_default_node_pool = var.remove_default_node_pool
  initial_node_count       = var.initial_node_count

  # Kubernetes version
  min_master_version = var.kubernetes_version

  # Release channel
  dynamic "release_channel" {
    for_each = local.release_channel != null ? [local.release_channel] : []
    content {
      channel = release_channel.value.channel
    }
  }

  # Workload Identity
  dynamic "workload_identity_config" {
    for_each = var.workload_identity ? [1] : []
    content {
      workload_pool = local.workload_identity_pool
    }
  }

  # Private cluster configuration
  dynamic "private_cluster_config" {
    for_each = var.enable_private_nodes ? [1] : []
    content {
      enable_private_nodes    = var.enable_private_nodes
      enable_private_endpoint = var.enable_private_endpoint
      master_ipv4_cidr_block  = var.master_ipv4_cidr_block

      master_global_access_config {
        enabled = var.master_global_access_enabled
      }
    }
  }

  # Master authorized networks
  dynamic "master_authorized_networks_config" {
    for_each = local.master_authorized_networks_config != null ? [local.master_authorized_networks_config] : []
    content {
      dynamic "cidr_blocks" {
        for_each = master_authorized_networks_config.value.cidr_blocks
        content {
          cidr_block   = cidr_blocks.value.cidr_block
          display_name = cidr_blocks.value.display_name
        }
      }
    }
  }

  # Cluster addons
  addons_config {
    http_load_balancing {
      disabled = !var.http_load_balancing
    }

    horizontal_pod_autoscaling {
      disabled = !var.horizontal_pod_autoscaling
    }

    network_policy_config {
      disabled = !var.network_policy
    }

    dns_cache_config {
      enabled = var.dns_cache
    }

    gce_persistent_disk_csi_driver_config {
      enabled = var.gce_pd_csi_driver
    }

    gcs_fuse_csi_driver_config {
      enabled = var.gcs_fuse_csi_driver
    }

    config_connector_config {
      enabled = var.config_connector
    }

    gke_backup_agent_config {
      enabled = var.gke_backup_agent_config
    }
  }

  # Network policy
  dynamic "network_policy" {
    for_each = var.network_policy ? [1] : []
    content {
      enabled  = true
      provider = var.network_policy_provider
    }
  }

  # Vertical Pod Autoscaling
  dynamic "vertical_pod_autoscaling" {
    for_each = var.enable_vertical_pod_autoscaling ? [1] : []
    content {
      enabled = true
    }
  }

  # Cluster autoscaling (node auto-provisioning)
  dynamic "cluster_autoscaling" {
    for_each = var.cluster_autoscaling.enabled ? [var.cluster_autoscaling] : []
    content {
      enabled = true

      autoscaling_profile = cluster_autoscaling.value.autoscaling_profile

      resource_limits {
        resource_type = "cpu"
        minimum       = cluster_autoscaling.value.min_cpu_cores
        maximum       = cluster_autoscaling.value.max_cpu_cores
      }

      resource_limits {
        resource_type = "memory"
        minimum       = cluster_autoscaling.value.min_memory_gb
        maximum       = cluster_autoscaling.value.max_memory_gb
      }

      dynamic "resource_limits" {
        for_each = cluster_autoscaling.value.gpu_resources
        content {
          resource_type = resource_limits.value.resource_type
          minimum       = resource_limits.value.minimum
          maximum       = resource_limits.value.maximum
        }
      }

      auto_provisioning_defaults {
        service_account = local.service_account_email
        oauth_scopes    = local.default_oauth_scopes

        management {
          auto_repair  = cluster_autoscaling.value.auto_repair
          auto_upgrade = cluster_autoscaling.value.auto_upgrade
        }

        disk_size = cluster_autoscaling.value.disk_size
        disk_type = cluster_autoscaling.value.disk_type
        image_type = cluster_autoscaling.value.image_type

        shielded_instance_config {
          enable_secure_boot          = true
          enable_integrity_monitoring = true
        }
      }
    }
  }

  # Maintenance window
  maintenance_policy {
    recurring_window {
      start_time = var.maintenance_start_time
      end_time   = var.maintenance_end_time
      recurrence = var.maintenance_recurrence
    }

    dynamic "maintenance_exclusion" {
      for_each = var.maintenance_exclusions
      content {
        exclusion_name = maintenance_exclusion.value.name
        start_time     = maintenance_exclusion.value.start_time
        end_time       = maintenance_exclusion.value.end_time

        exclusion_options {
          scope = maintenance_exclusion.value.exclusion_scope
        }
      }
    }
  }

  # Logging configuration
  logging_config {
    enable_components = local.logging_components
  }

  # Monitoring configuration
  monitoring_config {
    enable_components = local.monitoring_components

    managed_prometheus {
      enabled = var.enable_managed_prometheus
    }
  }

  # Resource labels
  resource_labels = var.cluster_resource_labels

  lifecycle {
    ignore_changes = [
      # Ignore node pool changes as we manage them separately
      node_pool,
      initial_node_count,
    ]
  }

  depends_on = [
    google_project_iam_member.cluster_service_account_roles
  ]
}

#------------------------------------------------------------------------------
# NODE POOLS (Linux)
#------------------------------------------------------------------------------
resource "google_container_node_pool" "pools" {
  for_each = local.node_pools_map

  provider = google-beta

  name     = each.value.name
  location = local.location
  cluster  = google_container_cluster.primary.name
  project  = var.project_id

  # Node locations for regional clusters
  node_locations = each.value.node_locations != null ? split(",", each.value.node_locations) : null

  # Initial node count (for autoscaling pools)
  initial_node_count = each.value.initial_node_count

  # Autoscaling configuration
  dynamic "autoscaling" {
    for_each = each.value.min_count != null && each.value.max_count != null ? [1] : []
    content {
      min_node_count = each.value.min_count
      max_node_count = each.value.max_count
    }
  }

  # Fixed node count (for non-autoscaling pools)
  node_count = each.value.min_count == null ? each.value.node_count : null

  # Node management
  management {
    auto_repair  = each.value.auto_repair
    auto_upgrade = each.value.auto_upgrade
  }

  # Upgrade settings
  upgrade_settings {
    max_surge       = each.value.max_surge
    max_unavailable = each.value.max_unavailable

    dynamic "blue_green_settings" {
      for_each = each.value.node_pool_soak_duration != null ? [1] : []
      content {
        node_pool_soak_duration = each.value.node_pool_soak_duration

        standard_rollout_policy {
          batch_soak_duration = each.value.batch_soak_duration
          batch_percentage    = each.value.batch_percentage
          batch_node_count    = each.value.batch_node_count
        }
      }
    }
  }

  # Node configuration
  node_config {
    machine_type = each.value.machine_type
    disk_size_gb = each.value.disk_size_gb
    disk_type    = each.value.disk_type
    image_type   = each.value.image_type

    # Spot or preemptible VMs
    spot        = each.value.spot
    preemptible = each.value.preemptible

    # Local SSDs
    local_ssd_count = each.value.local_ssd_count

    # GCFS (Image streaming)
    gcfs_config {
      enabled = each.value.enable_gcfs
    }

    # gVNIC
    gvnic {
      enabled = each.value.enable_gvnic
    }

    # GPU configuration
    dynamic "guest_accelerator" {
      for_each = each.value.accelerator_count > 0 ? [1] : []
      content {
        type               = each.value.accelerator_type
        count              = each.value.accelerator_count
        gpu_partition_size = each.value.gpu_partition_size

        dynamic "gpu_driver_installation_config" {
          for_each = each.value.gpu_driver_version != null ? [1] : []
          content {
            gpu_driver_version = each.value.gpu_driver_version
          }
        }

        dynamic "gpu_sharing_config" {
          for_each = each.value.gpu_sharing_strategy != null ? [1] : []
          content {
            gpu_sharing_strategy       = each.value.gpu_sharing_strategy
            max_shared_clients_per_gpu = each.value.max_shared_clients_per_gpu
          }
        }
      }
    }

    # Service account
    service_account = local.node_pool_service_accounts[each.key]
    oauth_scopes    = local.node_pools_oauth_scopes_merged[each.key]

    # Workload Identity on nodes
    dynamic "workload_metadata_config" {
      for_each = var.workload_identity ? [1] : []
      content {
        mode = "GKE_METADATA"
      }
    }

    # Shielded instance configuration
    shielded_instance_config {
      enable_secure_boot          = each.value.enable_secure_boot
      enable_integrity_monitoring = each.value.enable_integrity_monitoring
    }

    # Labels
    labels = local.node_pools_labels_merged[each.key]

    # Metadata
    metadata = local.node_pools_metadata_merged[each.key]

    # Network tags
    tags = local.node_pools_tags_merged[each.key]

    # Taints
    dynamic "taint" {
      for_each = local.node_pools_taints_merged[each.key]
      content {
        key    = taint.value.key
        value  = taint.value.value
        effect = taint.value.effect
      }
    }
  }

  lifecycle {
    ignore_changes = [
      initial_node_count,
    ]
  }
}

#------------------------------------------------------------------------------
# WINDOWS NODE POOLS
#------------------------------------------------------------------------------
resource "google_container_node_pool" "windows_pools" {
  for_each = local.windows_node_pools_map

  provider = google-beta

  name     = each.value.name
  location = local.location
  cluster  = google_container_cluster.primary.name
  project  = var.project_id

  initial_node_count = each.value.initial_node_count

  autoscaling {
    min_node_count = each.value.min_count
    max_node_count = each.value.max_count
  }

  management {
    auto_repair  = each.value.auto_repair
    auto_upgrade = each.value.auto_upgrade
  }

  node_config {
    machine_type = each.value.machine_type
    disk_size_gb = each.value.disk_size_gb
    disk_type    = each.value.disk_type
    image_type   = each.value.image_type

    service_account = local.service_account_email
    oauth_scopes    = local.default_oauth_scopes

    metadata = {
      "disable-legacy-endpoints" = "true"
    }

    tags = ["gke-${var.name}", "gke-${var.name}-${each.value.name}", "windows"]
  }

  lifecycle {
    ignore_changes = [
      initial_node_count,
    ]
  }

  # Windows pools depend on at least one Linux pool
  depends_on = [google_container_node_pool.pools]
}
