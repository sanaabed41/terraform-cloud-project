output "asg_name" {
  description = "Nom de l'Auto Scaling Group (utilisé par les scripts de test)."
  value       = aws_autoscaling_group.app.name
}

output "launch_template_id" {
  description = "Identifiant du Launch Template."
  value       = aws_launch_template.app.id
}

output "ami_id" {
  description = "AMI utilisée."
  value       = data.aws_ami.al2023.id
}
