provider "aws" {
  region = var.region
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

// regla ssh de entrada del EC2 (opcional)
resource "aws_vpc_security_group_ingress_rule" "entrada_ssh_instancias" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

// regla de entrada HTTP
resource "aws_vpc_security_group_ingress_rule" "http_ingress_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  # Defino el destino
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}

// reglas de salida del EC2
// Salida a internet All traffic
resource "aws_vpc_security_group_egress_rule" "salida_internet_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

// reglas de entrada del ELB
// regla de entrada HTTP
resource "aws_vpc_security_group_ingress_rule" "http_ingress_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

// reglas de salida del ELB
// regla de salida a HTTP
resource "aws_vpc_security_group_egress_rule" "http_egress_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  # Defino el destino
  referenced_security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80

}

// Declaracion de los recursos de AWS
resource "aws_instance" "mi-instancia-ec2" {
  ami                    = var.ami_id              # ID de la imagen
  instance_type          = var.tipo_instancia      # Tipo de instancia
  key_name               = var.nombre_llave        # Nombre del par de claves
  count                  = var.cantidad_instancias # número de instancias           
  vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id]
  user_data              = <<-USERDATA
  #!/bin/bash
 
  # Actualizar el sistema
  dnf update -y
 
  # Instalar Apache
  dnf install -y httpd
 
  # Habilitar e iniciar Apache
  systemctl enable --now httpd
 
  # Declarar las variables
  IP=$(hostname -I)
  USUARIO=$(whoami)
  HOSTNAME=$(hostname)
  FECHA=$(date)
 
  # Crear página HTML
  cat > /var/www/html/index.html <<HTML
  <!DOCTYPE html>
  <html lang="es">
  <head>
      <meta charset="UTF-8">
      <title>Mi primera instancia EC2 John Andino y Cristian Lechon</title>
  </head>
  <body>
      <h1>Bienvenidos a AWS</h1>
      <h2>IP: $IP</h2>
      <h2>Usuario: $USUARIO</h2>
      <h2>Hostname: $HOSTNAME</h2>
      <h2>Fecha: $FECHA</h2>
  </body>
  </html>
  HTML
USERDATA

  tags = {
    Name = "mi-instancia-ec2-${count.index + 1}" # Etiqueta para identificar la instancia
  }
}

// Crear el ALB
resource "aws_lb" "mi-alb" {
  name = "mi-alb-terraform"
  // False: balanceador publico, true: balanceador interno/privado
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.mi-sg-elb.id]
  subnets = ["subnet-06ce8074f1e72fe67", "subnet-02e5e719acc014655",
    "subnet-074e563e357ccf469", "subnet-00006be4327e15eb3"
  , "subnet-077c4e9a5b8544510", "subnet-0e47ce82f4787607d"] # subnet publicas del VPC
  tags = {
    Name = "mi-alb-terraform"
  }

}

resource "aws_lb_target_group" "mi-target-group" {
  name             = "mi-target-group-terraform"
  port             = 80
  protocol         = "HTTP"
  protocol_version = "HTTP1"
  target_type      = "instance"
  // VPC donde se encuentran las instancias EC2
  vpc_id                        = "vpc-0122b2d4ff694cb1f"
  load_balancing_algorithm_type = "round_robin"
  // Health_checks
  health_check {
    // habilito health check
    enabled = true
    // protocolo de health check
    protocol            = "HTTP"
    port                = 80
    path                = "/"
    interval            = 30
    timeout             = 5 // Tiempo maximo de espera para la respuesta del health check
    healthy_threshold   = 2 // numero de respuesta exitosa para considerar una instancia saludable
    unhealthy_threshold = 2 // numero de respuesta exitosa para considerar una instancia no saludable
    matcher             = "200"
  }

  tags = {
    Name = "mi-target-group-terraform"
  }
}

// Asciar las intancias EC" al target group
resource "aws_lb_target_group_attachment" "mi-target-group-attachment" {
  count = 3
  // Identificador del arn del target group
  target_group_arn = aws_lb_target_group.mi-target-group.arn

  // Identificador de la instancia EC2 que se asociara al target group 
  target_id = aws_instance.mi-instancia-ec2[count.index].id
  // Puerto donde estan escuchando las instancias que debe ser el mismo del target group  
  port = 80
}

// creacion del listener del ALB
resource "aws_lb_listener" "mi-listener" {
  // identificador ARN del ALB que se asocia con el listener
  load_balancer_arn = aws_lb.mi-alb.arn
  // Puerto donde esta escuchando el listener
  port     = 80
  protocol = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.mi-target-group.arn
  }
}
