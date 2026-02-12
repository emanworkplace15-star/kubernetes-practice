#------------------------------------------------------------------------------
# SERVICE ACCOUNT FOR GKE NODES
#------------------------------------------------------------------------------
resource "google_service_account" "cluster_service_account" {
  count = var.create_service_account ? 1 : 0

  project      = var.project_id
  account_id   = var.service_account_name != "" ? var.service_account_name : "${var.name}-nodes"
  display_name = "GKE Nodes Service Account for ${var.name}"
}

locals {
  service_account_email = var.create_service_account ? (
    google_service_account.cluster_service_account[0].email
  ) : var.service_account
}

#------------------------------------------------------------------------------
# IAM ROLES FOR NODE SERVICE ACCOUNT
#------------------------------------------------------------------------------
# Required roles for GKE nodes
locals {
  node_sa_roles = var.create_service_account ? [
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/monitoring.viewer",
    "roles/stackdriver.resourceMetadata.writer",
  ] : []

  # Registry access roles
  registry_roles = var.create_service_account && var.grant_registry_access ? [
    "roles/storage.objectViewer",
    "roles/artifactregistry.reader",
  ] : []

  all_sa_roles = concat(local.node_sa_roles, local.registry_roles)
}

resource "google_project_iam_member" "cluster_service_account_roles" {
  for_each = toset(local.all_sa_roles)

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${local.service_account_email}"
}

#------------------------------------------------------------------------------
# EXTERNAL DNS SERVICE ACCOUNT (WORKLOAD IDENTITY)
#------------------------------------------------------------------------------
resource "google_service_account" "external_dns" {
  count = var.create_external_dns_sa ? 1 : 0

  project      = var.project_id
  account_id   = var.external_dns_sa_name
  display_name = "External DNS Service Account for ${var.name}"
}

resource "google_project_iam_member" "external_dns_dns_admin" {
  count = var.create_external_dns_sa ? 1 : 0

  project = var.project_id
  role    = "roles/dns.admin"
  member  = "serviceAccount:${google_service_account.external_dns[0].email}"
}

# Workload Identity binding for External DNS
resource "google_service_account_iam_member" "external_dns_workload_identity" {
  count = var.create_external_dns_sa && var.workload_identity ? 1 : 0

  service_account_id = google_service_account.external_dns[0].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[${var.external_dns_k8s_namespace}/${var.external_dns_k8s_sa_name}]"
}
