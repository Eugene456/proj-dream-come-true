resource "aws_key_pair" "deployer" {
  key_name   = "dct-aws"
  public_key = var.ssh_public_key
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "vm_dct" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.micro"
  key_name                    = aws_key_pair.deployer.key_name
  vpc_security_group_ids      = [aws_security_group.allow_web_ports.id]
  user_data                   = file("${path.module}/user_data.sh")
  user_data_replace_on_change = true
  iam_instance_profile        = aws_iam_instance_profile.dct_vm_profile.name

  root_block_device {
    volume_size = 20
    volume_type = "gp3"

  }
  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }
  lifecycle {
    ignore_changes = [ami]
  }
  tags = {
    Name = "dct-vm"
  }
}

resource "aws_eip" "ip" {
  instance = aws_instance.vm_dct.id
  domain   = "vpc"

  tags = {
    Name = "dct-vm-ip"
  }
}