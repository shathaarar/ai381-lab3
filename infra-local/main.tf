# Lab 4 local path: describe the Lab 3 API container with Terraform.

locals {
  labels = {
    owner  = var.owner
    course = "AI381"
    lab    = "lab4"
  }
}

resource "docker_network" "lab" {
  name = "net-${var.prefix}"

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }
}

resource "docker_image" "api" {
  name         = "${var.image}:${var.image_tag}"
  keep_locally = true
}

resource "docker_container" "api" {
  name        = "api-${var.prefix}"
  image       = docker_image.api.image_id
  restart     = "unless-stopped"
  memory      = var.memory_mb
  memory_swap = var.memory_mb

  ports {
    internal = var.container_port
    external = var.host_port
  }

  networks_advanced {
    name = docker_network.lab.name
  }

  healthcheck {
    interval     = "15s"
    timeout      = "3s"
    start_period = "10s"
    retries      = 3

    test = [
      "CMD",
      "python",
      "-c",
      "import urllib.request; urllib.request.urlopen('http://localhost:${var.container_port}${var.health_path}')",
    ]
  }

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }
}
