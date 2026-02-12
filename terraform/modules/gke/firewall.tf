#------------------------------------------------------------------------------
# INTRA-CLUSTER COMMUNICATION FIREWALL
#------------------------------------------------------------------------------
resource "google_compute_firewall" "intra_cluster" {
  count = var.add_cluster_firewall_rules ? 1 : 0

  name    = "${var.name}-intra-cluster"
  network = var.network
  project = local.network_project

  priority = var.firewall_priority

  allow {
    protocol = "tcp"
  }

  allow {
    protocol = "udp"
  }

  allow {
    protocol = "icmp"
  }

  # Source: nodes in the cluster
  source_tags = ["gke-${var.name}"]

  # Target: nodes in the cluster
  target_tags = ["gke-${var.name}"]

  description = "Allow intra-cluster communication for ${var.name}"
}

#------------------------------------------------------------------------------
# MASTER TO NODE WEBHOOK FIREWALL RULES
#------------------------------------------------------------------------------
resource "google_compute_firewall" "master_webhooks" {
  count = var.add_master_webhook_firewall_rules && var.enable_private_nodes ? 1 : 0

  name    = "${var.name}-webhooks"
  network = var.network
  project = local.network_project

  priority = var.firewall_priority

  allow {
    protocol = "tcp"
    ports    = var.firewall_inbound_ports
  }

  # Source: GKE master CIDR range
  source_ranges = [var.master_ipv4_cidr_block]

  # Target: nodes in the cluster
  target_tags = ["gke-${var.name}"]

  description = "Allow master to webhook communication for ${var.name}"
}

#------------------------------------------------------------------------------
# ALLOW INGRESS FROM LOAD BALANCERS
#------------------------------------------------------------------------------
resource "google_compute_firewall" "lb_health_checks" {
  count = var.add_cluster_firewall_rules ? 1 : 0

  name    = "${var.name}-lb-health-checks"
  network = var.network
  project = local.network_project

  priority = var.firewall_priority

  allow {
    protocol = "tcp"
  }

  # Google Cloud health check ranges
  source_ranges = [
    "35.191.0.0/16",
    "130.211.0.0/22",
  ]

  target_tags = ["gke-${var.name}"]

  description = "Allow health checks from GCP load balancers for ${var.name}"
}
