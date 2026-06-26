variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Name of the AWS key pair for SSH access"
  type        = string
  default     = "devops-key"
}

variable "app_port" {
  description = "Port the Node.js app runs on"
  type        = number
  default     = 80
}

variable "project_name" {
  description = "Project name used for tagging resources"
  type        = string
  default     = "devops-assessment"
}
