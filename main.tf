# Configuracion del proveedor.
provider "aws" {
    region ="us-east-1"
    access_key = var.aws_access_key
    secret_key = var.aws_secret_key

}

#Creación de la VPC
resource "aws_vpc" "my_vpc" {
  cidr_block = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
}

#Creación del Internet Gateway y asociación a la VPC
resource "aws_internet_gateway" "my_igw" {
  vpc_id = aws_vpc.my_vpc.id
}

#Creación de la subred Pública
resource "aws_subnet" "my_public_subnet" {
  vpc_id                  = aws_vpc.my_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a" # Reemplaza con tu zona de disponibilidad preferida
  map_public_ip_on_launch = true
}

#Modificación de la tabla de enrutamiento.
resource "aws_default_route_table" "example" {
  default_route_table_id = aws_vpc.my_vpc.default_route_table_id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.my_igw.id
  }

  tags = {
    Name = "example"
  }
}

# Creación del Security Group para permitir tráfico HTTP (puerto 80) desde cualquier origen y salida del (puerto 22) SSH
resource "aws_security_group" "my_sg" {
  name        = "my-ec2-sg"
  description = "Security group for my EC2 instance"
  vpc_id      = aws_vpc.my_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }


  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "AllowHTTP"
  }
}

# Creación de la instancia EC2.
resource "aws_instance" "my_ec2" {
  for_each = var.service_names

  ami                         = var.id_imagen
  instance_type               = var.tipo_instancia
  subnet_id                   = aws_subnet.my_public_subnet.id
  key_name                    = "ansible-key"
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.my_sg.id]

  tags = {
    Name = "EC2-${each.key}"
  }
}


# Impresión de la IP pública de la instancia.
output "public_ip" {
  value = { for service, i in aws_instance.my_ec2 : service => i.public_ip }
}

output "private_ip" {
  value = { for service, i in aws_instance.my_ec2 : service => i.private_ip }
}

