terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = var.aws_region
}

# ─── IAM Role for EC2 ───────────────────────────────────────────────────────

resource "aws_iam_role" "ec2_role" {
  name = "${var.project_name}-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name    = "${var.project_name}-ec2-role"
    Project = var.project_name
  }
}

resource "aws_iam_role_policy_attachment" "ssm_policy" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name = "${var.project_name}-ec2-profile"
  role = aws_iam_role.ec2_role.name
}

resource "aws_key_pair" "app_key" {
  key_name   = var.key_name
  public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDA8/EngaLonV9hajHi4PeRYzvGhqHjOEE8Lr/FYg1wuqlsFPG/Kxwpja7z5BaFkr2tRKxfJp/2/jxZW2XHCv9oefQFyiX0ccqKpgVVn7E89c1CDlQH7BFX6M3Vf2ES7Da2gSuyK7W4U4Oszr4HzeOadbti72zWut+0n9KU86H1WjbPokzXSUkNGssnCDU0xQK7V7ao96T5/bnT7sVZh+QlXUHdgD+ljiY3bIYHmmvBy7KQ4hOxkYTGDbHe692+BC/pgTOirWdEDchf6uaQrIrnghoDVaWH78iZj983eTSiGy/v+NDiElqJvQbay0HVSLjZNmguMtXkaYf6TqWHH8F3"
}

# ─── Security Group ──────────────────────────────────────────────────────────

resource "aws_security_group" "app_sg" {
  name        = "${var.project_name}-sg"
  description = "Allow HTTP and SSH traffic only"

  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-sg"
    Project = var.project_name
  }
}

# ─── EC2 Instance ────────────────────────────────────────────────────────────

data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

resource "aws_instance" "app_server" {
  ami                    = data.aws_ami.amazon_linux_2.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.app_key.key_name
  vpc_security_group_ids = [aws_security_group.app_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_profile.name

  user_data = <<-EOF
		#!/bin/bash
		yum update -y

		# Install Node.js 18
		curl -fsSL https://rpm.nodesource.com/setup_18.x | bash -
		yum install -y nodejs git

		# Install pm2 globally
		npm install -g pm2

		# Create app directory
		mkdir -p /home/ec2-user/app
		chown ec2-user:ec2-user /home/ec2-user/app

		# Set pm2 to start on reboot
		su -c "pm2 startup" ec2-user
		env PATH=$PATH:/usr/bin pm2 startup systemd -u ec2-user --hp /home/ec2-user
	EOF

  tags = {
    Name    = "${var.project_name}-server"
    Project = var.project_name
    Env     = "assessment"
  }
}
