provider "aws" {
  region = "us-east-1"
}

// crear el SG de EC2"
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-security-group-terraform-ec2"
  description = "Security Group para mi instancia de terraform"
  vpc_id      = "vpc-0122b2d4ff694cb1f"
}

// crear el SG de ELB"
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-security-group-terraform-elb"
  description = "Security Group para mi instancia de terraform"
  vpc_id      = "vpc-0122b2d4ff694cb1f"
}