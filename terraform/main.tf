terraform {
  required_version = ">= 1.3"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.25"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.9"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

provider "google-beta" {
  project = var.project_id
  region  = var.region
}

# Kubernetes provider - connects to GKE cluster
provider "kubernetes" {
  host                   = "https://${module.gke.cluster_endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(module.gke.cluster_ca_certificate)
}

# Get current client configuration for auth token
data "google_client_config" "default" {}

#------------------------------------------------------------------------------
# ENABLE REQUIRED APIS
#------------------------------------------------------------------------------
resource "google_project_service" "container" {
  service            = "container.googleapis.com"
  disable_on_destroy = false
}

resource "google_project_service" "compute" {
  service            = "compute.googleapis.com"
  disable_on_destroy = false
}

#------------------------------------------------------------------------------
# VPC NETWORK
#------------------------------------------------------------------------------
resource "google_compute_network" "vpc" {
  name                    = var.network_name
  auto_create_subnetworks = false

  depends_on = [google_project_service.compute]
}

resource "google_compute_subnetwork" "subnet" {
  name          = var.subnet_name
  ip_cidr_range = var.subnet_cidr
  region        = var.region
  network       = google_compute_network.vpc.id

  secondary_ip_range {
    range_name    = var.pods_range_name
    ip_cidr_range = var.pods_cidr
  }

  secondary_ip_range {
    range_name    = var.services_range_name
    ip_cidr_range = var.services_cidr
  }
}

#------------------------------------------------------------------------------
# GKE MODULE
#------------------------------------------------------------------------------
module "gke" {
  source = "./modules/gke"

  # Project and location
  project_id = var.project_id
  name       = var.cluster_name
  region     = var.region
  regional   = var.regional
  zones      = var.zones

  # Network
  network           = google_compute_network.vpc.name
  subnetwork        = google_compute_subnetwork.subnet.name
  ip_range_pods     = var.pods_range_name
  ip_range_services = var.services_range_name

  # Private cluster (optional)
  enable_private_nodes       = var.enable_private_nodes
  enable_private_endpoint    = var.enable_private_endpoint
  master_ipv4_cidr_block     = var.master_ipv4_cidr_block
  master_authorized_networks = var.master_authorized_networks

  # Cluster features
  deletion_protection = var.deletion_protection
  release_channel     = var.release_channel
  workload_identity   = var.workload_identity

  # Addons
  http_load_balancing             = var.http_load_balancing
  horizontal_pod_autoscaling      = var.horizontal_pod_autoscaling
  network_policy                  = var.network_policy
  dns_cache                       = var.dns_cache
  gce_pd_csi_driver               = var.gce_pd_csi_driver
  enable_vertical_pod_autoscaling = var.enable_vertical_pod_autoscaling

  # Node pools
  node_pools = var.node_pools

  node_pools_labels = {
    all = {
      environment = var.environment
    }
  }

  node_pools_tags = {
    all = ["gke-node", var.cluster_name]
  }

  # Cluster autoscaling
  cluster_autoscaling = var.cluster_autoscaling

  # Maintenance
  maintenance_start_time = var.maintenance_start_time
  maintenance_end_time   = var.maintenance_end_time
  maintenance_recurrence = var.maintenance_recurrence

  # Service account
  create_service_account = var.create_service_account
  grant_registry_access  = var.grant_registry_access

  # Firewall
  add_cluster_firewall_rules        = var.add_cluster_firewall_rules
  add_master_webhook_firewall_rules = var.add_master_webhook_firewall_rules

  # Monitoring
  enable_managed_prometheus = var.enable_managed_prometheus

  # Labels
  cluster_resource_labels = var.cluster_resource_labels

  depends_on = [
    google_project_service.container,
    google_compute_subnetwork.subnet
  ]
}

#------------------------------------------------------------------------------
# KUBERNETES DEPLOYMENTS
#------------------------------------------------------------------------------

# Include Kubernetes resources from kubernetes.txt
resource "time_sleep" "wait_for_cluster" {
  depends_on      = [module.gke]
  create_duration = "60s"
}
# Kubernetes Resources for product-backend
# This file deploys the application workloads to GKE

# Namespace
resource "kubernetes_namespace" "product_backend" {
  metadata {
    name = "product-backend"
  }

  depends_on = [
    time_sleep.wait_for_cluster,
    module.gke
  ]
}

# DockerHub Secret for pulling private images
resource "kubernetes_secret" "dockerhub" {
  metadata {
    name      = "dockerhub-secret"
    namespace = kubernetes_namespace.product_backend.metadata[0].name
  }

  type = "kubernetes.io/dockerconfigjson"

  data = {
    ".dockerconfigjson" = jsonencode({
      auths = {
        "https://index.docker.io/v1/" = {
          username = var.dockerhub_username
          password = var.dockerhub_token
          auth     = base64encode("${var.dockerhub_username}:${var.dockerhub_token}")
        }
      }
    })
  }
}

# Backend Secrets
resource "kubernetes_secret" "backend_secrets" {
  metadata {
    name      = "backend-secrets"
    namespace = kubernetes_namespace.product_backend.metadata[0].name
  }

  type = "Opaque"

  data = {
    MONGODB_URI = "mongodb://${var.mongodb_username}:${var.mongodb_password}@mongodb-service:27017/${var.mongodb_database}?authSource=admin"
  }
}

# Backend ConfigMap
resource "kubernetes_config_map" "backend_config" {
  metadata {
    name      = "backend-config"
    namespace = kubernetes_namespace.product_backend.metadata[0].name
  }

  data = {
    APP_ENV   = "production"
    LOG_LEVEL = "info"
    PORT      = "3000"
  }
}

# MongoDB PersistentVolumeClaim
resource "kubernetes_persistent_volume_claim" "mongodb" {
  metadata {
    name      = "mongodb-pvc"
    namespace = kubernetes_namespace.product_backend.metadata[0].name
  }

  spec {
    access_modes       = ["ReadWriteOnce"]
    storage_class_name = "standard-rwo"

    resources {
      requests = {
        storage = var.mongodb_storage_size
      }
    }
  }
}

# MongoDB Deployment
resource "kubernetes_deployment" "mongodb" {
  metadata {
    name      = "mongodb-deployment"
    namespace = kubernetes_namespace.product_backend.metadata[0].name

    labels = {
      app = "mongodb"
    }
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "mongodb"
      }
    }

    template {
      metadata {
        labels = {
          app = "mongodb"
        }
      }

      spec {
        container {
          name  = "mongodb"
          image = "mongo:7.0"

          port {
            container_port = 27017
          }

          env {
            name  = "MONGO_INITDB_ROOT_USERNAME"
            value = var.mongodb_username
          }

          env {
            name  = "MONGO_INITDB_ROOT_PASSWORD"
            value = var.mongodb_password
          }

          env {
            name  = "MONGO_INITDB_DATABASE"
            value = var.mongodb_database
          }

          volume_mount {
            name       = "mongodb-data"
            mount_path = "/data/db"
          }

          resources {
            requests = {
              cpu    = "250m"
              memory = "512Mi"
            }
            limits = {
              cpu    = "1000m"
              memory = "1Gi"
            }
          }
        }

        volume {
          name = "mongodb-data"

          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim.mongodb.metadata[0].name
          }
        }
      }
    }
  }
}

# MongoDB Service
resource "kubernetes_service" "mongodb" {
  metadata {
    name      = "mongodb-service"
    namespace = kubernetes_namespace.product_backend.metadata[0].name
  }

  spec {
    type = "ClusterIP"

    selector = {
      app = "mongodb"
    }

    port {
      protocol    = "TCP"
      port        = 27017
      target_port = 27017
    }
  }
}

# Backend Deployment
resource "kubernetes_deployment" "backend" {
  metadata {
    name      = "product-backend-deployment"
    namespace = kubernetes_namespace.product_backend.metadata[0].name

    labels = {
      app = "product-backend"
    }
  }

  spec {
    replicas = var.backend_replicas

    selector {
      match_labels = {
        app = "product-backend"
      }
    }

    template {
      metadata {
        labels = {
          app = "product-backend"
        }
      }

      spec {
        image_pull_secrets {
          name = kubernetes_secret.dockerhub.metadata[0].name
        }

        container {
          name  = "product-backend"
          image = var.backend_image

          port {
            container_port = 3000
          }

          env_from {
            config_map_ref {
              name = kubernetes_config_map.backend_config.metadata[0].name
            }
          }

          env_from {
            secret_ref {
              name = kubernetes_secret.backend_secrets.metadata[0].name
            }
          }

          resources {
            requests = {
              cpu    = "250m"
              memory = "256Mi"
            }
            limits = {
              cpu    = "500m"
              memory = "512Mi"
            }
          }

          liveness_probe {
            http_get {
              path = "/health"
              port = 3000
            }
            initial_delay_seconds = 30
            period_seconds        = 10
          }

          readiness_probe {
            http_get {
              path = "/health"
              port = 3000
            }
            initial_delay_seconds = 5
            period_seconds        = 5
          }
        }
      }
    }
  }

  depends_on = [kubernetes_deployment.mongodb]
}

# Backend Service (LoadBalancer)
resource "kubernetes_service" "backend" {
  metadata {
    name      = "product-backend-service"
    namespace = kubernetes_namespace.product_backend.metadata[0].name
  }

  spec {
    type = "LoadBalancer"

    selector = {
      app = "product-backend"
    }

    port {
      protocol    = "TCP"
      port        = 3000
      target_port = 3000
    }
  }
}
