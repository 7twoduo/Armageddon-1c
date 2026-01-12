#Provider configuration
terraform {
  required_version = "~>1.14.3"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.27.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "4.1.0"
    }
    local = {
      source = "hashicorp/local"
    }
    random = {
      source = "hashicorp/random"
    }
  }
}

provider "aws" {
  region = "us-east-2"
}

terraform {
  backend "local" {
    path = "secrets/terraform.tfstate"
  }
}

#VPC Resource
resource "aws_vpc" "Star" {
  cidr_block           = var.vpc_cidr
  instance_tenancy     = "default"
  enable_dns_hostnames = true
  enable_dns_support   = true


  tags = {
    Name = "Star_VPC"
  }
}

#Public Subnet in AZ1
resource "aws_subnet" "Star_Public_AZ1" {
  vpc_id                  = aws_vpc.Star.id
  cidr_block              = var.public_subnet_cidr1
  availability_zone       = "us-east-2a"
  map_public_ip_on_launch = true

  tags = {
    Name = "Star_Public_AZ1"
  }
}
resource "aws_subnet" "Star_Public_AZ2" {
  vpc_id                  = aws_vpc.Star.id
  cidr_block              = var.public_subnet_cidr2
  availability_zone       = "us-east-2b"
  map_public_ip_on_launch = true

  tags = {
    Name = "Star_Public_AZ2"
  }
}


#Private Subnet in AZ1
resource "aws_subnet" "Star_Private_AZ1" {
  vpc_id            = aws_vpc.Star.id
  cidr_block        = var.private_subnet_cidr1
  availability_zone = "us-east-2a"

  tags = {
    Name = "Star_Private_AZ1"
  }
}
resource "aws_subnet" "Star_Private_AZ2" {
  vpc_id            = aws_vpc.Star.id
  cidr_block        = var.private_subnet_cidr2
  availability_zone = "us-east-2b"

  tags = {
    Name = "Star_Private_AZ2"
  }
}
#Internet Gateway
resource "aws_internet_gateway" "internet" {
  vpc_id = aws_vpc.Star.id

  tags = {
    Name = "Star_IGW"
  }
}
#Elastic IP for NAT Gateway
#Not Required for section 1c
/*
resource "aws_eip" "nat" {
  tags = {
    Name = "Star_NAT_EIP"
  }
}
#NAT Gateway
resource "aws_nat_gateway" "nat_gateway" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.Star_Public_AZ1.id
  depends_on    = [aws_eip.nat]

  tags = {
    Name = "Star_NAT_GW"
  }
}
*/


#Route Tables
resource "aws_route_table" "Public" {
  vpc_id = aws_vpc.Star.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.internet.id
  }
}
#Not Required for section 1c
/*
resource "aws_route_table" "Private" {
  vpc_id = aws_vpc.Star.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_nat_gateway.nat_gateway.id
  }
}
*/
resource "aws_route_table_association" "Known" {
  for_each = {
    uno = aws_subnet.Star_Public_AZ1.id
    dos = aws_subnet.Star_Public_AZ2.id
  }
  subnet_id      = each.value
  route_table_id = aws_route_table.Public.id
}

resource "aws_route_table_association" "Secret" {
  for_each = {
    uno = aws_subnet.Star_Private_AZ1.id
    dos = aws_subnet.Star_Private_AZ2.id
  }
  subnet_id      = each.value
  route_table_id = aws_route_table.Private.id
}
#Security Group
resource "aws_security_group" "RDS_SG" {
  name        = "RDS_SG"
  description = "Allow TLS inbound traffic from EC2_SG and outbound traffic to EC2_SG"
  vpc_id      = aws_vpc.Star.id

  tags = {
    Name = "RDS_SG"
  }
}

resource "aws_security_group" "EC2_SG" {
  name        = "EC2_SG"
  description = "Allow TLS inbound traffic on HTTP and RDP and all outbound traffic"
  vpc_id      = aws_vpc.Star.id

  tags = {
    Name = "EC2_SG"
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_http_ipv4" {
  security_group_id = aws_security_group.EC2_SG.id
  cidr_ipv4         = var.public_access_cidr
  from_port         = 80
  ip_protocol       = "tcp"
  to_port           = 80
}
resource "aws_vpc_security_group_ingress_rule" "RDS_EC2_SG" {
  security_group_id            = aws_security_group.RDS_SG.id
  referenced_security_group_id = local.EC2_SG_Traffic
  from_port                    = 3306
  ip_protocol                  = "tcp"
  to_port                      = 3306
}
#Not Required for section 1c
/*
resource "aws_vpc_security_group_ingress_rule" "allow_ssh" {
  security_group_id = aws_security_group.EC2_SG.id
  cidr_ipv4         = var.public_access_cidr
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
}
*/
resource "aws_vpc_security_group_ingress_rule" "allow_mysql_ipv4" {
  security_group_id = aws_security_group.EC2_SG.id
  cidr_ipv4         = var.public_access_cidr
  from_port         = 3306
  ip_protocol       = "tcp"
  to_port           = 3306
}

resource "aws_vpc_security_group_egress_rule" "allow_all_egress_ipv4" {
  security_group_id = aws_security_group.EC2_SG.id
  cidr_ipv4         = var.public_access_cidr
  ip_protocol       = "-1" # semantically equivalent to all ports
}
# 1. Generate an RSA private key
resource "tls_private_key" "ec2_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# 2. Upload the public key to AWS as an EC2 Key Pair
resource "aws_key_pair" "ec2_keypair" {
  key_name   = "my-ec2-key"
  public_key = tls_private_key.ec2_key.public_key_openssh
}

# 3. Save the private key as a .pem file locally
resource "local_file" "ssh_key_pem" {
  filename        = "${aws_key_pair.ec2_keypair.key_name}.pem"
  content         = tls_private_key.ec2_key.private_key_pem
  file_permission = "0400" # Sets secure permissions (read-only for the owner)
}
# EC2 Instance
resource "aws_instance" "lab-ec2-app" {
  ami                         = var.ec2_ami
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.Star_Private_AZ1.id
  key_name                    = aws_key_pair.ec2_keypair.key_name
  security_groups             = [aws_security_group.EC2_SG.id]
  user_data_base64            = base64encode(file("userdata.sh"))
  iam_instance_profile        = aws_iam_instance_profile.EC2_Profile.name # Associate the IAM instance profile


  tags = {
    Name = "lab-ec2-app"
  }
}

#Secret Manager to store RDS Credentials
resource "random_password" "master" {
  length           = 16
  special          = true
  override_special = "_!%^"
}

#The Big Boy, RDS MySQL Instance
resource "aws_db_subnet_group" "my_db_subnet_group" {
  name       = "my-db-subnet-group"
  subnet_ids = [aws_subnet.Star_Private_AZ1.id, aws_subnet.Star_Private_AZ2.id]

  tags = {
    Name = "My DB subnet group"
  }
}
resource "aws_db_instance" "below_the_valley" {
  allocated_storage      = 10
  db_name                = "labdb"
  engine                 = "mysql"
  engine_version         = "8.0.43"
  instance_class         = "db.t3.micro"
  username               = var.db_username
  password               = random_password.master.result
  parameter_group_name   = "default.mysql8.0"
  skip_final_snapshot    = true
  vpc_security_group_ids = [aws_security_group.RDS_SG.id]
  db_subnet_group_name   = aws_db_subnet_group.my_db_subnet_group.name

  tags = {
    Name = "My_RDS_Instance"
    terraname ="aws_db_instance.below_the_valley"
  }
}

resource "aws_secretsmanager_secret" "password" {
  name        = "lab/rds/mysqlsa"
  description = "RDS MySQL credentials for EC2 app"
}
resource "aws_secretsmanager_secret_version" "passwords" {
  secret_id = aws_secretsmanager_secret.password.id
  secret_string = jsonencode({
    username = var.db_username
    password = random_password.master.result
    port     = 3306
    host     = aws_db_instance.below_the_valley.address # Modification mistake cost me 6 hours of troubleshooting(Crazy Time Consumer)
    db_name  = aws_db_instance.below_the_valley.db_name
  })

}



#Identy and Access Management Role for EC2 to access RDS
resource "aws_iam_role" "EC2_Role" {
  name = "EC2_Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Sid    = ""
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
  })

  tags = {
    tag-key = "tag-value"
  }
}
/*
IF you want stronger Controls use this policy instead of SecretsManagerReadWrite
resource "aws_iam_policy" "policy" {
  name        = "test_policy"
  path        = "/"
  description = "My test policy"
  policy = jsonencode({
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ReadSpecificSecret",
      "Effect": "Allow",
      "Action": ["secretsmanager:GetSecretValue"],
      "Resource": "arn:aws:secretsmanager:<REGION>:<ACCOUNT_ID>:secret:lab/rds/mysql*"
    }
  ]
})
}
*/

resource "aws_iam_role_policy_attachment" "example_attachment" {
  role = aws_iam_role.EC2_Role.name
  # Example: attaching the SecretsManagerReadWrite policy to allow access to Secrets Manager
  policy_arn = "arn:aws:iam::aws:policy/SecretsManagerReadWrite"
}
resource "aws_iam_role_policy_attachment" "example_attachment2" {
  role = aws_iam_role.EC2_Role.name
  # Example: attaching the SecretsManagerReadWrite policy to allow access to Secrets Manager
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}
#Associate the EC2 Instance with the Role to access the DB
resource "aws_iam_instance_profile" "EC2_Profile" {
  name = "EC2_Profile"
  role = aws_iam_role.EC2_Role.name
}
# 1cA
#Build internal endpoints for the following resources     
#SSM, EC2Messages, SSMMessages (Session Manager)
#CloudWatch Logs  
#Secrets Manager
#KMS (optional but realistic)
#Build an s3 endpoint that routes traffic privately through privatelink which will allow
#your ec2 instance to download packages from the internet without having to use an 
#internet gateway or nat gateway
#There is a few things to work out and you can run the test but thats it for 1cA
resource "aws_db_proxy_endpoint" "example" {
  db_proxy_name          = aws_db_proxy.test.name
  db_proxy_endpoint_name = "example"
  vpc_subnet_ids         = aws_subnet.test[*].id
  target_role            = "READ_ONLY"
}