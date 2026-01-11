locals {
  EC2_SG_Traffic = aws_security_group.EC2_SG.id
  db_instance_id = aws_db_instance.below_the_valley.id
  terradbname = aws_db_instance.below_the_valley.tags["terraname"]

}

variable "aws_region" {
  description = "The AWS region to deploy resources in"
  type        = string
  default     = "us-east-2"
}

variable "vpc_cidr" {
  description = "The CIDR block for the VPC"
  type        = string
  default     = "10.200.0.0/16"
}
variable "public_subnet_cidr1" {
  description = "The CIDR block for the public subnet"
  type        = string
  default     = "10.200.1.0/24"
}
variable "public_subnet_cidr2" {
  description = "The CIDR block for the public subnet"
  type        = string
  default     = "10.200.2.0/24"
}
variable "private_subnet_cidr1" {
  description = "The CIDR block for the private subnet"
  type        = string
  default     = "10.200.11.0/24"
}
variable "private_subnet_cidr2" {
  description = "The CIDR block for the private subnet"
  type        = string
  default     = "10.200.12.0/24"
}
variable "ec2_ami" {
  description = "The EC2 instance type"
  type        = string
  default     = "ami-06f1fc9ae5ae7f31e"
  #Pro tip, AMI id's are region specific!
}
variable "public_access_cidr" {
  description = "The CIDR block for public access"
  type        = string
  default     = "0.0.0.0/0"
}
variable "db_username" {
  description = "The username for the RDS database"
  type        = string
  default     = "admin"
}
variable "sns_email" {
  description = ""
  type        = string
  default     = "email@example.com"
  #Remember you have to confirm your subscription for this to work
}