packer {
  required_plugins {
    qemu = {
      source  = "github.com/hashicorp/qemu"
      version = "~> 1.1.8"
    }
    ansible = {
      source  = "github.com/hashicorp/ansible"
      version = "~> 1.1.6"
    }
  }
}

variable "base_image" {
  type    = string
  default = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}

variable "base_checksum" {
  type    = string
  default = "file:https://cloud-images.ubuntu.com/noble/current/SHA256SUMS"
}

variable "build_key" {
  type    = string
  default = ".runtime/build-key"
}

source "qemu" "flask" {
  iso_url              = var.base_image
  iso_checksum         = var.base_checksum
  disk_image           = true
  format               = "qcow2"
  output_directory     = "output"
  vm_name              = "pr13-pmi-deruzh.qcow2"
  accelerator          = "kvm"
  machine_type         = "pc"
  cpu_model            = "host"
  cpus                 = 2
  memory               = 2048
  disk_size            = "8G"
  disk_interface       = "virtio"
  net_device           = "virtio-net"
  headless             = true
  ssh_username         = "ubuntu"
  ssh_private_key_file = var.build_key
  ssh_timeout          = "10m"
  cd_label             = "cidata"
  cd_content = {
    "meta-data" = "instance-id: pr13-image-build\nlocal-hostname: pr13-image-build\n"
    "user-data" = "#cloud-config\nssh_pwauth: false\nssh_authorized_keys:\n  - ${trimspace(file("${var.build_key}.pub"))}\n"
  }
  shutdown_command = "sudo sh -c 'rm -f /home/ubuntu/.ssh/authorized_keys /root/.ssh/authorized_keys /etc/ssh/ssh_host_*; cloud-init clean --logs --seed --machine-id; sync; systemctl poweroff'"
}

build {
  sources = ["source.qemu.flask"]
  provisioner "ansible" {
    playbook_file   = "prepare-image.yml"
    user            = "ubuntu"
    use_proxy       = false
    extra_arguments = ["--extra-vars", "ansible_python_interpreter=/usr/bin/python3"]
  }
}
