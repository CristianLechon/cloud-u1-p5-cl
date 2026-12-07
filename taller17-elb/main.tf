provider "aws" {
  region = var.region
}

// crear el SG de EC2"
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-security-group-terraform-ec2"
  description = "Security Group para mi instancia de terraform"
  vpc_id      = "vpc-064a64c0d4d0c1a8f"
}

// crear el SG de ELB"
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-security-group-terraform-elb"
  description = "Security Group para mi instancia de terraform"
  vpc_id      = "vpc-064a64c0d4d0c1a8f"
}

// reglas de entrada del EC2
resource "aws_vpc_security_group_ingress_rule" "entrada_ssh_instancias" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "entrada_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  # Defino el destino
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
}

// reglas de salida del EC2
# Salida a internet All traffic
resource "aws_vpc_security_group_egress_rule" "salida_internet_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

// reglas de entrada del ELB
resource "aws_vpc_security_group_ingress_rule" "entrada_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

// reglas de salida del ELB
# Salida a internet All traffic
resource "aws_vpc_security_group_egress_rule" "salida_internet_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# Declaracion de los recursos de AWS
resource "aws_instance" "mi_instancia_web" {
  ami             = var.ami_id                                    # ID de la imagen
  instance_type   = var.tipo_instancia                             # Tipo de instancia
  key_name        = var.nombre_llave                               # Nombre del par de claves
  count           = var.cantidad_instancias  # número de instancias           
  tags = {
    Name = "Mi instancia ELB - ${count.index + 1}" # Etiqueta para identificar la instancia
  }

  vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id]
}