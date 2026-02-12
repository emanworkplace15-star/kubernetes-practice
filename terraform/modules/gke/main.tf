#------------------------------------------------------------------------------
# DATA SOURCES
#------------------------------------------------------------------------------
data "google_client_config" "default" {}

data "google_project" "project" {
  project_id = var.project_id
}

data "google_compute_zones" "available" {
  project = var.project_id
  region  = local.region
  status  = "UP"
}

#------------------------------------------------------------------------------
# LOCALS
#------------------------------------------------------------------------------
locals {
  # Determine if regional or zonal cluster
  location = var.regional ? var.region : (length(var.zones) > 0 ? var.zones[0] : "${var.region}-a")
  region   = var.regional ? var.region : (length(var.zones) > 0 ? join("-", slice(split("-", var.zones[0]), 0, 2)) : var.region)

  # Zone list for node pools
  node_locations = var.regional ? (
    length(var.zones) > 0 ? var.zones : slice(data.google_compute_zones.available.names, 0, 3)
  ) : (length(var.zones) > 1 ? slice(var.zones, 1, length(var.zones)) : [])

  # Workload Identity pool
  workload_identity_pool = var.workload_identity ? "${var.project_id}.svc.id.goog" : null

  # Cluster resource name
  cluster_name_computed = var.name

  # Network references
  network_project = var.network_project_id != "" ? var.network_project_id : var.project_id

  # Master authorized networks CIDR blocks
  master_authorized_networks_config = var.master_authorized_networks != null ? {
    cidr_blocks = var.master_authorized_networks
  } : null

  # Logging and monitoring components
  logging_components    = var.logging_enabled_components
  monitoring_components = var.monitoring_enabled_components

  # Release channel mapping
  release_channel = var.release_channel != null ? { channel = var.release_channel } : null

  # Cluster type
  cluster_type = var.regional ? "regional" : "zonal"
}
