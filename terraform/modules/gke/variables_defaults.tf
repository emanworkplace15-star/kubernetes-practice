# Default node pool configuration values
locals {
  # Default node pool settings - merged with each pool's configuration
  node_pool_defaults = {
    machine_type                = "e2-standard-4"
    min_count                   = 1
    max_count                   = 3
    initial_node_count          = 1
    node_count                  = null
    local_ssd_count             = 0
    spot                        = false
    preemptible                 = false
    disk_size_gb                = 100
    disk_type                   = "pd-standard"
    image_type                  = "COS_CONTAINERD"
    enable_gcfs                 = false
    enable_gvnic                = false
    auto_repair                 = true
    auto_upgrade                = true
    service_account             = null
    node_locations              = null
    max_pods_per_node           = null
    max_surge                   = 1
    max_unavailable             = 0
    node_pool_soak_duration     = null
    batch_soak_duration         = null
    batch_percentage            = null
    batch_node_count            = null
    enable_secure_boot          = true
    enable_integrity_monitoring = true
    accelerator_count           = 0
    accelerator_type            = null
    gpu_partition_size          = null
    gpu_driver_version          = null
    gpu_sharing_strategy        = null
    max_shared_clients_per_gpu  = null
  }

  # Windows node pool defaults
  windows_node_pool_defaults = {
    machine_type       = "n1-standard-4"
    min_count          = 1
    max_count          = 3
    initial_node_count = 1
    disk_size_gb       = 100
    disk_type          = "pd-ssd"
    image_type         = "WINDOWS_LTSC_CONTAINERD"
    auto_repair        = true
    auto_upgrade       = true
  }

  # Default OAuth scopes if not specified per pool
  default_oauth_scopes = [
    "https://www.googleapis.com/auth/cloud-platform"
  ]

  # Convert node_pools list to list of maps with all keys
  node_pools_expanded = [
    for pool in var.node_pools : {
      name                        = pool.name
      machine_type                = lookup(pool, "machine_type", local.node_pool_defaults.machine_type)
      min_count                   = lookup(pool, "min_count", local.node_pool_defaults.min_count)
      max_count                   = lookup(pool, "max_count", local.node_pool_defaults.max_count)
      initial_node_count          = lookup(pool, "initial_node_count", local.node_pool_defaults.initial_node_count)
      node_count                  = lookup(pool, "node_count", local.node_pool_defaults.node_count)
      local_ssd_count             = lookup(pool, "local_ssd_count", local.node_pool_defaults.local_ssd_count)
      spot                        = lookup(pool, "spot", local.node_pool_defaults.spot)
      preemptible                 = lookup(pool, "preemptible", local.node_pool_defaults.preemptible)
      disk_size_gb                = lookup(pool, "disk_size_gb", local.node_pool_defaults.disk_size_gb)
      disk_type                   = lookup(pool, "disk_type", local.node_pool_defaults.disk_type)
      image_type                  = lookup(pool, "image_type", local.node_pool_defaults.image_type)
      enable_gcfs                 = lookup(pool, "enable_gcfs", local.node_pool_defaults.enable_gcfs)
      enable_gvnic                = lookup(pool, "enable_gvnic", local.node_pool_defaults.enable_gvnic)
      auto_repair                 = lookup(pool, "auto_repair", local.node_pool_defaults.auto_repair)
      auto_upgrade                = lookup(pool, "auto_upgrade", local.node_pool_defaults.auto_upgrade)
      service_account             = lookup(pool, "service_account", local.node_pool_defaults.service_account)
      node_locations              = lookup(pool, "node_locations", local.node_pool_defaults.node_locations)
      max_pods_per_node           = lookup(pool, "max_pods_per_node", local.node_pool_defaults.max_pods_per_node)
      max_surge                   = lookup(pool, "max_surge", local.node_pool_defaults.max_surge)
      max_unavailable             = lookup(pool, "max_unavailable", local.node_pool_defaults.max_unavailable)
      node_pool_soak_duration     = lookup(pool, "node_pool_soak_duration", local.node_pool_defaults.node_pool_soak_duration)
      batch_soak_duration         = lookup(pool, "batch_soak_duration", local.node_pool_defaults.batch_soak_duration)
      batch_percentage            = lookup(pool, "batch_percentage", local.node_pool_defaults.batch_percentage)
      batch_node_count            = lookup(pool, "batch_node_count", local.node_pool_defaults.batch_node_count)
      enable_secure_boot          = lookup(pool, "enable_secure_boot", local.node_pool_defaults.enable_secure_boot)
      enable_integrity_monitoring = lookup(pool, "enable_integrity_monitoring", local.node_pool_defaults.enable_integrity_monitoring)
      accelerator_count           = lookup(pool, "accelerator_count", local.node_pool_defaults.accelerator_count)
      accelerator_type            = lookup(pool, "accelerator_type", local.node_pool_defaults.accelerator_type)
      gpu_partition_size          = lookup(pool, "gpu_partition_size", local.node_pool_defaults.gpu_partition_size)
      gpu_driver_version          = lookup(pool, "gpu_driver_version", local.node_pool_defaults.gpu_driver_version)
      gpu_sharing_strategy        = lookup(pool, "gpu_sharing_strategy", local.node_pool_defaults.gpu_sharing_strategy)
      max_shared_clients_per_gpu  = lookup(pool, "max_shared_clients_per_gpu", local.node_pool_defaults.max_shared_clients_per_gpu)
    }
  ]

  # Create a map for easier lookup
  node_pools_map = {
    for pool in local.node_pools_expanded : pool.name => pool
  }

  # Windows node pools expanded
  windows_node_pools_expanded = [
    for pool in var.windows_node_pools : {
      name               = pool.name
      machine_type       = lookup(pool, "machine_type", local.windows_node_pool_defaults.machine_type)
      min_count          = lookup(pool, "min_count", local.windows_node_pool_defaults.min_count)
      max_count          = lookup(pool, "max_count", local.windows_node_pool_defaults.max_count)
      initial_node_count = lookup(pool, "initial_node_count", local.windows_node_pool_defaults.initial_node_count)
      disk_size_gb       = lookup(pool, "disk_size_gb", local.windows_node_pool_defaults.disk_size_gb)
      disk_type          = lookup(pool, "disk_type", local.windows_node_pool_defaults.disk_type)
      image_type         = lookup(pool, "image_type", local.windows_node_pool_defaults.image_type)
      auto_repair        = lookup(pool, "auto_repair", local.windows_node_pool_defaults.auto_repair)
      auto_upgrade       = lookup(pool, "auto_upgrade", local.windows_node_pool_defaults.auto_upgrade)
    }
  ]

  windows_node_pools_map = {
    for pool in local.windows_node_pools_expanded : pool.name => pool
  }

  # Get service account for each pool
  node_pool_service_accounts = {
    for name, pool in local.node_pools_map : name => (
      pool.service_account != null ? pool.service_account : local.service_account_email
    )
  }

  # Get labels for each pool (merge with "all" key if exists)
  node_pools_labels_merged = {
    for name, pool in local.node_pools_map : name => merge(
      lookup(var.node_pools_labels, "all", {}),
      lookup(var.node_pools_labels, name, {})
    )
  }

  # Get metadata for each pool
  node_pools_metadata_merged = {
    for name, pool in local.node_pools_map : name => merge(
      { "disable-legacy-endpoints" = "true" },
      lookup(var.node_pools_metadata, "all", {}),
      lookup(var.node_pools_metadata, name, {})
    )
  }

  # Get tags for each pool
  node_pools_tags_merged = {
    for name, pool in local.node_pools_map : name => distinct(concat(
      lookup(var.node_pools_tags, "all", []),
      lookup(var.node_pools_tags, name, []),
      ["gke-${var.name}", "gke-${var.name}-${name}"]
    ))
  }

  # Get taints for each pool
  node_pools_taints_merged = {
    for name, pool in local.node_pools_map : name => concat(
      lookup(var.node_pools_taints, "all", []),
      lookup(var.node_pools_taints, name, [])
    )
  }

  # Get OAuth scopes for each pool
  node_pools_oauth_scopes_merged = {
    for name, pool in local.node_pools_map : name => distinct(concat(
      lookup(var.node_pools_oauth_scopes, "all", local.default_oauth_scopes),
      lookup(var.node_pools_oauth_scopes, name, [])
    ))
  }
}
