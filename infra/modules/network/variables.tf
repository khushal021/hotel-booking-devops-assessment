variable "project_name" {
  description = "Project name used for tagging and naming resources"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, prod)"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}

variable "azs" {
  description = "Availability zones to spread subnets across"
  type        = list(string)
}

variable "container_port" {
  description = "Port the application container listens on (used for ECS SG ingress from ALB)"
  type        = number
  default     = 80
}

variable "db_port" {
  description = "Port the database listens on (used for RDS SG ingress from ECS)"
  type        = number
  default     = 5432
}
