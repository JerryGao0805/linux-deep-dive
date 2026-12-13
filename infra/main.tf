locals {
  name = "linux-deep-dive"
  # 额外数据盘的设备名。在 Nitro 实例上，内核实际看到的是 /dev/nvme1n1 ... 这本身就是模块 04 的学习点
  extra_device_names = ["/dev/sdf", "/dev/sdg", "/dev/sdh", "/dev/sdi", "/dev/sdj"]
}

# ---------- AMI：最新的 Ubuntu 24.04 LTS (Canonical 官方) ----------
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# 选一个支持该实例类型的可用区（并不是每个 AZ 都有所有实例类型）
data "aws_ec2_instance_type_offerings" "available" {
  location_type = "availability-zone"

  filter {
    name   = "instance-type"
    values = [var.instance_type]
  }
}

locals {
  az = sort(data.aws_ec2_instance_type_offerings.available.locations)[0]
}

# ---------- 网络：最小化的独立 VPC ----------
resource "aws_vpc" "this" {
  cidr_block           = "10.42.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = local.name }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = local.name }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = "10.42.1.0/24"
  availability_zone       = local.az
  map_public_ip_on_launch = true

  tags = { Name = "${local.name}-public" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = { Name = "${local.name}-public" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# ---------- 安全组：只允许本机 IP 的 SSH ----------
resource "aws_security_group" "ssh" {
  name        = "${local.name}-ssh"
  description = "SSH from my IP only"
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
  }

  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.name}-ssh" }
}

resource "aws_key_pair" "this" {
  key_name   = local.name
  public_key = file(pathexpand(var.ssh_public_key_path))
}

# ---------- 实验机 ----------
resource "aws_instance" "lab" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.ssh.id]
  key_name               = aws_key_pair.this.key_name
  user_data              = file("${path.module}/user_data.sh")

  # 强制 IMDSv2
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    delete_on_termination = true
  }

  # 额外数据盘：与实例同生共死，make down 时一并删除
  dynamic "ebs_block_device" {
    for_each = slice(local.extra_device_names, 0, var.extra_volume_count)
    content {
      device_name           = ebs_block_device.value
      volume_type           = "gp3"
      volume_size           = var.extra_volume_size
      delete_on_termination = true
    }
  }

  # Canonical 几乎每天发布新 AMI；实例运行期间（例如 make myip 更新安全组）不要因此重建实例
  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "${local.name}-lab" }
}
