# 1cB


#Build an ALB that points to your ec2 instances 
#Build a route 53 domain that maps the the alb dns and call it jewjesus22.com
#Attach a WAF to the ALB
#Cloudwatch log targeting the ALB for spikes that are 5xx and a sns alarm to an email
#The DNS will point to CLoudfront later on but as of now it will be the ALB

# A VPC must exist for the endpoint
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
}

# A security group must exist for the endpoint ENIs
resource "aws_security_group" "sg1" {
  name        = "vpc-endpoint-sg"
  description = "Allow TLS inbound traffic"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    # Assuming instances in this CIDR block need access
    cidr_blocks = [aws_vpc.main.cidr_block]
  }
}

# Subnets must exist in the VPC for the endpoint ENIs
resource "aws_subnet" "private_a" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.1.0/24"
  availability_zone = "us-west-2a"
}

resource "aws_subnet" "private_b" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.2.0/24"
  availability_zone = "us-west-2b"
}

# The actual interface VPC endpoint resource
resource "aws_vpc_endpoint" "ec2" {
  vpc_id            = aws_vpc.main.id
  # The service name format is specific to the region and service
  service_name      = "com.amazonaws.us-west-2.ec2"
  vpc_endpoint_type = "Interface"

  # Associate with subnets where access is needed
  subnet_ids = [
    aws_subnet.private_a.id,
    aws_subnet.private_b.id
  ]

  # Associate the security group created above
  security_group_ids = [
    aws_security_group.sg1.id
  ]

  # Allows using private DNS names for the service
  private_dns_enabled = true
}
