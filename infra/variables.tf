variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 实例类型。t3.medium = 2 vCPU / 4 GiB，学习足够；编译内核时可临时调大"
  type        = string
  default     = "t3.medium"
}

variable "my_ip" {
  description = "允许 SSH 的本机公网 IPv4（不带 /32）。由 Makefile 自动获取"
  type        = string

  validation {
    condition     = can(regex("^\\d{1,3}(\\.\\d{1,3}){3}$", var.my_ip))
    error_message = "my_ip 必须是一个 IPv4 地址，例如 203.0.113.10"
  }
}

variable "ssh_public_key_path" {
  description = "SSH 公钥路径"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "root_volume_size" {
  description = "根盘大小 (GiB)"
  type        = number
  default     = 20
}

variable "extra_volume_count" {
  description = "额外 EBS 数据盘数量（用于分区 / LVM / RAID 实验）"
  type        = number
  default     = 3

  validation {
    condition     = var.extra_volume_count >= 0 && var.extra_volume_count <= 5
    error_message = "extra_volume_count 取值 0-5"
  }
}

variable "extra_volume_size" {
  description = "每块额外数据盘的大小 (GiB)"
  type        = number
  default     = 5
}
