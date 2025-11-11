# EC2 Deployment Outputs

output "puppet_master_public_ip" {
  description = "Public IP of Puppet Master & Nagios Server"
  value       = aws_instance.puppet_master.public_ip
}

output "puppet_master_private_ip" {
  description = "Private IP of Puppet Master"
  value       = aws_instance.puppet_master.private_ip
}

output "web_server_1_public_ip" {
  description = "Public IP of Web Server 1"
  value       = aws_instance.web_server_1.public_ip
}

output "web_server_2_public_ip" {
  description = "Public IP of Web Server 2"
  value       = aws_instance.web_server_2.public_ip
}

output "load_balancer_dns" {
  description = "DNS name of Application Load Balancer"
  value       = aws_lb.web.dns_name
}

output "nagios_url" {
  description = "Nagios monitoring dashboard URL"
  value       = "http://${aws_instance.puppet_master.public_ip}/nagios"
}

output "website_url" {
  description = "Public website URL (via Load Balancer)"
  value       = "http://${aws_lb.web.dns_name}"
}

output "backend_api_url" {
  description = "Backend API URL (via Load Balancer)"
  value       = "http://${aws_lb.web.dns_name}:5000"
}

output "ssh_commands" {
  description = "SSH commands to connect to instances"
  value = {
    puppet_master = "ssh -i ~/.ssh/test.pem ubuntu@${aws_instance.puppet_master.public_ip}"
    web_server_1  = "ssh -i ~/.ssh/test.pem ubuntu@${aws_instance.web_server_1.public_ip}"
    web_server_2  = "ssh -i ~/.ssh/test.pem ubuntu@${aws_instance.web_server_2.public_ip}"
  }
}

output "vpc_id_ec2" {
  description = "VPC ID for EC2 deployment"
  value       = module.vpc_ec2.vpc_id
}
