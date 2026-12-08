terraform {
  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }
}

provider "yandex" {
  zone                     = "ru-central1-a"
  folder_id                = "b1gpmnoop3lh2ako2s7b"
  service_account_key_file = "authorized_key.json"

}

data "yandex_compute_image" "ubuntu_2404_lts" {
  family = "ubuntu-2404-lts"
}

data "yandex_compute_image" "fedora_43" {
  family = "fedora-43"
}

variable "ingress_ports_tcp" {
  type    = list(number)
  default = [22, 3260, 2224, 3121, 21064, 860, 3205]
}

variable "ingress_ports_udp" {
  type    = list(number)
  default = [5404, 5405, 3205]
}

resource "yandex_vpc_network" "lab_net" {
  name = "lab-network"
}

resource "yandex_vpc_subnet" "storage_subnet" {
  name           = "lab-subnet-d"
  zone           = "ru-central1-a"
  network_id     = yandex_vpc_network.lab_net.id
  v4_cidr_blocks = ["10.0.1.0/24"]
}

resource "yandex_vpc_security_group" "lab_sg" {
  name       = "lab-security-group-vm"
  network_id = yandex_vpc_network.lab_net.id

  dynamic "ingress" {
    for_each = var.ingress_ports_tcp
    content {
      from_port      = ingress.value
      to_port        = ingress.value
      protocol       = "tcp"
      v4_cidr_blocks = ["0.0.0.0/0"]
    }
  }

  dynamic "ingress" {
    for_each = var.ingress_ports_udp
    content {
      from_port      = ingress.value
      to_port        = ingress.value
      protocol       = "udp"
      v4_cidr_blocks = ["0.0.0.0/0"]
    }
  }


  ingress {
    protocol       = "any"
    v4_cidr_blocks = ["10.0.1.0/24"]
  }


  egress {
    protocol       = "any"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_compute_disk" "data_disk" {
  name = "extra-data-disk"
  zone = "ru-central1-a"
  size = 10
}

resource "yandex_compute_instance" "vm_0" {
  name                      = "target-0"
  hostname                  = "target-0"
  zone                      = "ru-central1-a"
  platform_id               = "standard-v3"
  allow_stopping_for_update = true

  resources {
    cores  = 2
    memory = 2
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.fedora_43.id
    }
  }

  secondary_disk {
    disk_id = yandex_compute_disk.data_disk.id
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.storage_subnet.id
    ip_address         = "10.0.1.10"
    security_group_ids = [yandex_vpc_security_group.lab_sg.id]
    nat                = true
  }

  metadata = {
    serial-port-enable = "1"
    user-data          = templatefile("./cloud-init.yaml", {})
  }
}



resource "yandex_compute_instance" "vm_1" {
  name        = "initiator-1"
  hostname    = "initiator-1"
  zone        = "ru-central1-a"
  platform_id = "standard-v3"

  resources {
    cores  = 2
    memory = 2
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.fedora_43.id
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.storage_subnet.id
    ip_address         = "10.0.1.11"
    security_group_ids = [yandex_vpc_security_group.lab_sg.id]
    nat                = true
  }
  metadata = {
    serial-port-enable = "1"
    user-data          = templatefile("./cloud-init.yaml", {})
  }
}

resource "yandex_compute_instance" "vm_2" {
  name        = "initiator-2"
  hostname    = "initiator-2"
  zone        = "ru-central1-a"
  platform_id = "standard-v3"

  resources {
    cores  = 2
    memory = 2
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.fedora_43.id
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.storage_subnet.id
    ip_address         = "10.0.1.12"
    security_group_ids = [yandex_vpc_security_group.lab_sg.id]
    nat                = true
  }
  metadata = {
    serial-port-enable = "1"
    user-data          = templatefile("./cloud-init.yaml", {})
  }
}

resource "yandex_compute_instance" "vm_3" {
  name        = "initiator-3"
  hostname    = "initiator-3"
  zone        = "ru-central1-a"
  platform_id = "standard-v3"

  resources {
    cores  = 2
    memory = 2
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.fedora_43.id
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.storage_subnet.id
    ip_address         = "10.0.1.13"
    security_group_ids = [yandex_vpc_security_group.lab_sg.id]
    nat                = true
  }
  metadata = {
    serial-port-enable = "1"
    user-data          = templatefile("./cloud-init.yaml", {})
  }
}


output "target-0" {
  value = yandex_compute_instance.vm_0.network_interface[0].nat_ip_address
}

output "initiator-1" {
  value = yandex_compute_instance.vm_1.network_interface[0].nat_ip_address
}

output "initiator-2" {
  value = yandex_compute_instance.vm_2.network_interface[0].nat_ip_address
}

output "initiator-3" {
  value = yandex_compute_instance.vm_3.network_interface[0].nat_ip_address
}

resource "local_file" "ansible_inventory" {
  content = templatefile("${path.module}/inventory.yml.tpl", {
    target_0    = yandex_compute_instance.vm_0.network_interface[0].nat_ip_address
    initiator_1 = yandex_compute_instance.vm_1.network_interface[0].nat_ip_address
    initiator_2 = yandex_compute_instance.vm_2.network_interface[0].nat_ip_address
    initiator_3 = yandex_compute_instance.vm_3.network_interface[0].nat_ip_address
  })
  filename = "/home/fse/Sandbox/030-configuration/inventory.yml"
}




#resource "yandex_compute_instance" "vm_5" {
#  name        = "initiator-5"
#  hostname    = "initiator-5"
#  zone        = "ru-central1-a"
#  platform_id = "standard-v3"
#
#  resources {
#    cores  = 2
#    memory = 2
#  }
#
#  boot_disk {
#    initialize_params {
#      image_id = data.yandex_compute_image.fedora_43.id
#    }
#  }
#
#  network_interface {
#    subnet_id          = yandex_vpc_subnet.lab_subnet.id
#    ip_address         = "10.0.1.15"
#    security_group_ids = [yandex_vpc_security_group.lab_sg.id]
#    nat                = true
#  }
#  metadata = {
#    serial-port-enable = "1"
#    user-data          = templatefile("./cloud-init.yaml", {})
#  }
#}
#

