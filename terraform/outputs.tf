output "ami_name" {
  value = data.aws_ami.ubuntu.name
}

output "public_ip" {
  value = aws_eip.ip.public_ip
}

output "instance_id" {
  value = aws_instance.vm_dct.id
}

output "github_role_arn" {
  value = aws_iam_role.dct_git_role.arn
}

output "stage_deploy_role_arn" {
  value = aws_iam_role.dct_stage_deploy_role.arn
}

output "name_servers" {
  value = aws_route53_zone.main.name_servers
}