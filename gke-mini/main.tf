terraform {
  required_providers {
    google = {
      source = "hashicorp/google"
    }

    kubernetes = {
      source = "hashicorp/kubernetes"
    }
  }
}

##################
# GOOGLE
##################

provider "google" {
  project = var.project_id
  region  = "us-central1"
}

##################
# GKE
##################

resource "google_container_cluster" "gke" {
  name     = "mini-gke"
  location = "us-central1-a"

  remove_default_node_pool = true
  initial_node_count = 1
}

resource "google_container_node_pool" "nodes" {
  cluster = google_container_cluster.gke.name
  location = "us-central1-a"

  node_count = 1

  node_config {
    machine_type = "e2-medium"
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }
}

##################
# K8S PROVIDER
##################

data "google_client_config" "default" {}

provider "kubernetes" {
  host = "https://${google_container_cluster.gke.endpoint}"
  token = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(
    google_container_cluster.gke.master_auth[0].cluster_ca_certificate
  )
}

##################
# DOCKER SECRET
##################

resource "kubernetes_secret_v1" "dockerhub" {
  metadata {
    name = "dockerhub"
  }

  type = "kubernetes.io/dockerconfigjson"

  data = {
    ".dockerconfigjson" = jsonencode({
      auths = {
        "https://index.docker.io/v1/" = {
          username = var.docker_user
          password = var.docker_pass
          email    = var.docker_email
          auth     = base64encode("${var.docker_user}:${var.docker_pass}")
        }
      }
    })
  }
}

##################
# APP
##################

resource "kubernetes_deployment_v1" "app" {
  metadata {
    name = "app"
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app = "app"
      }
    }

    template {
      metadata {
        labels = {
          app = "app"
        }
      }

      spec {

        image_pull_secrets {
          name = kubernetes_secret_v1.dockerhub.metadata[0].name
        }

        container {
          name  = "app"
          image = "emman159/product_backend:developer-latest"

          port {
            container_port = 3000
          }
        }
      }
    }
  }
}

resource "kubernetes_service_v1" "svc" {
  metadata {
    name = "svc"
  }

  spec {
    selector = {
      app = "app"
    }

    port {
      port = 80
      target_port = 3000
    }

    type = "LoadBalancer"
  }
}
