variable "project_name" {
  type    = string
  default = "hotel-booking"
}

variable "environment" {
  type    = string
  default = "prod"
}

variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.0.0/24", "10.20.1.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.10.0/24", "10.20.11.0/24"]
}

variable "azs" {
  type    = list(string)
  default = ["ap-south-1a", "ap-south-1b"]
}

variable "container_image" {
  type    = string
  default = "nginx:latest"
}

variable "container_port" {
  type    = number
  default = 80
}

variable "ecs_cpu" {
  type    = number
  default = 512
}

variable "ecs_memory" {
  type    = number
  default = 1024
}

variable "ecs_desired_count" {
  type    = number
  default = 2
}

# ---- Database sizing: prod = bigger instance, longer retention, protected ----
variable "db_engine" {
  type    = string
  default = "postgres"
}

variable "db_engine_version" {
  type    = string
  default = "16.3"
}

variable "db_instance_class" {
  type    = string
  default = "db.r6g.large"
}

variable "db_allocated_storage" {
  type    = number
  default = 100
}

variable "db_name" {
  type    = string
  default = "hotel_bookings_db"
}

variable "db_username" {
  type    = string
  default = "app_admin"
}

variable "db_port" {
  type    = number
  default = 5432
}

variable "db_backup_retention_period" {
  description = "Prod: longer retention for real recovery scenarios"
  type        = number
  default     = 30
}

variable "db_deletion_protection" {
  description = "Prod: true, prevents accidental destroy"
  type        = bool
  default     = true
}

variable "db_multi_az" {
  description = "Prod: Multi-AZ for high availability"
  type        = bool
  default     = true
}
