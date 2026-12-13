output "public_ip" {
  description = "实验机公网 IP"
  value       = aws_instance.lab.public_ip
}

output "instance_id" {
  value = aws_instance.lab.id
}

output "availability_zone" {
  value = aws_instance.lab.availability_zone
}

output "ami" {
  value = "${data.aws_ami.ubuntu.id} (${data.aws_ami.ubuntu.name})"
}
