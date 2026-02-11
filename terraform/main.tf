terraform {
  required_providers {
    incus = {
      source  = "lxc/incus"
      version = "1.0.2"
    }
  }
}

provider "incus" {
  remote {
    name  = var.incus_remote_name
    token = var.incus_token
  }
}

resource "incus_instance" "bastion" {
  name    = "bastion"
  image   = var.node_image
  type    = "virtual-machine"
  project = var.incus_project
  config = {
    "limits.cpu"    = 2
    "limits.memory" = "2GB"
  }
  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = var.storage_pool
      size = var.infra_disk_size
    }
  }
}

resource "incus_instance" "rke2-proxy" {
  name    = "rke2-proxy"
  image   = var.node_image
  type    = "virtual-machine"
  project = var.incus_project
  config = {
    "limits.cpu"    = 1
    "limits.memory" = "2GB"
  }
  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = var.storage_pool
      size = var.infra_disk_size
    }
  }
}

resource "incus_instance" "rke2-cpa" {
  name    = "rke2-cpa"
  image   = var.node_image
  target  = "inc1"
  type    = "virtual-machine"
  project = var.incus_project
  config = {
    "limits.cpu"    = 2
    "limits.memory" = "4GB"
  }
  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = var.storage_pool
      size = var.control_plane_disk_size
    }
  }
}

resource "incus_instance" "rke2-cpb" {
  name    = "rke2-cpb"
  image   = var.node_image
  target  = "inc2"
  type    = "virtual-machine"
  project = var.incus_project
  config = {
    "limits.cpu"    = 2
    "limits.memory" = "4GB"
  }
  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = var.storage_pool
      size = var.control_plane_disk_size
    }
  }
}

resource "incus_instance" "rke2-cpc" {
  name    = "rke2-cpc"
  image   = var.node_image
  target  = "inc3"
  type    = "virtual-machine"
  project = var.incus_project
  config = {
    "limits.cpu"    = 2
    "limits.memory" = "4GB"
  }
  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = var.storage_pool
      size = var.control_plane_disk_size
    }
  }
}

resource "incus_storage_volume" "longhorn-worker-a" {
  count   = var.pool_a_replica_count
  name    = "longhorn-worker-a-${count.index}"
  pool    = var.storage_pool
  project = var.incus_project
  target  = "inc1"
  content_type = "block"
  config = {
    size = var.longhorn_disk_size
  }
}

resource "incus_instance" "rke2-worker-a-pool" {
  name    = "rke2-worker-a-${count.index}"
  count   = var.pool_a_replica_count
  image   = var.node_image
  target  = "inc1"
  type    = "virtual-machine"
  project = var.incus_project
  config = {
    "limits.cpu"    = 2
    "limits.memory" = "4GB"
  }
  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = var.storage_pool
      size = var.worker_disk_size
    }
  }
  device {
    name = "longhorn"
    type = "disk"
    properties = {
      source = incus_storage_volume.longhorn-worker-a[count.index].name
      pool   = var.storage_pool
    }
  }
}

resource "incus_storage_volume" "longhorn-worker-b" {
  count   = var.pool_b_replica_count
  name    = "longhorn-worker-b-${count.index}"
  pool    = var.storage_pool
  project = var.incus_project
  target  = "inc2"
  content_type = "block"
  config = {
    size = var.longhorn_disk_size
  }
}

resource "incus_instance" "rke2-worker-b-pool" {
  name    = "rke2-worker-b-${count.index}"
  count   = var.pool_b_replica_count
  image   = var.node_image
  target  = "inc2"
  type    = "virtual-machine"
  project = var.incus_project
  config = {
    "limits.cpu"    = 2
    "limits.memory" = "4GB"
  }
  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = var.storage_pool
      size = var.worker_disk_size
    }
  }
  device {
    name = "longhorn"
    type = "disk"
    properties = {
      source = incus_storage_volume.longhorn-worker-b[count.index].name
      pool   = var.storage_pool
    }
  }
}

resource "incus_storage_volume" "longhorn-worker-c" {
  count   = var.pool_c_replica_count
  name    = "longhorn-worker-c-${count.index}"
  pool    = var.storage_pool
  project = var.incus_project
  target  = "inc3"
  content_type = "block"
  config = {
    size = var.longhorn_disk_size
  }
}

resource "incus_instance" "rke2-worker-c-pool" {
  name    = "rke2-worker-c-${count.index}"
  count   = var.pool_c_replica_count
  image   = var.node_image
  target  = "inc3"
  type    = "virtual-machine"
  project = var.incus_project
  config = {
    "limits.cpu"    = 2
    "limits.memory" = "4GB"
  }
  device {
    name = "root"
    type = "disk"
    properties = {
      path = "/"
      pool = var.storage_pool
      size = var.worker_disk_size
    }
  }
  device {
    name = "longhorn"
    type = "disk"
    properties = {
      source = incus_storage_volume.longhorn-worker-c[count.index].name
      pool   = var.storage_pool
    }
  }
}
resource "incus_network_lb" "rke2-cluster-lb" {
  network        = var.incus_public_network
  listen_address = var.incus_lb_address

  backend {
    name           = "cpa-6443"
    target_address = incus_instance.rke2-cpa.ipv4_address
    target_port    = 6443
  }
  backend {
    name           = "cpb-6443"
    target_address = incus_instance.rke2-cpb.ipv4_address
    target_port    = 6443
  }
  backend {
    name           = "cpc-6443"
    target_address = incus_instance.rke2-cpc.ipv4_address
    target_port    = 6443
  }

  port {
    protocol       = "tcp"
    listen_port    = 6443
    target_backend = ["cpa-6443", "cpb-6443", "cpc-6443"]
  }

  backend {
    name           = "worker-a-80"
    target_address = incus_instance.rke2-worker-a-pool[0].ipv4_address
    target_port    = 80
  }
  backend {
    name           = "worker-b-80"
    target_address = incus_instance.rke2-worker-b-pool[0].ipv4_address
    target_port    = 80
  }
  backend {
    name           = "worker-c-80"
    target_address = incus_instance.rke2-worker-c-pool[0].ipv4_address
    target_port    = 80
  }

  port {
    protocol       = "tcp"
    listen_port    = 80
    target_backend = ["worker-a-80", "worker-b-80", "worker-c-80"]
  }

  backend {
    name           = "worker-a-443"
    target_address = incus_instance.rke2-worker-a-pool[0].ipv4_address
    target_port    = 443
  }
  backend {
    name           = "worker-b-443"
    target_address = incus_instance.rke2-worker-b-pool[0].ipv4_address
    target_port    = 443
  }
  backend {
    name           = "worker-c-443"
    target_address = incus_instance.rke2-worker-c-pool[0].ipv4_address
    target_port    = 443
  }

  port {
    protocol       = "tcp"
    listen_port    = 443
    target_backend = ["worker-a-443", "worker-b-443", "worker-c-443"]
  }
}