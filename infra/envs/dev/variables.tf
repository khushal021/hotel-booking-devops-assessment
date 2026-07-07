variable "project_name" {
  type    = string
  default = "hotel-booking"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.10.0.0/16"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.10.0.0/24", "10.10.1.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.10.10.0/24", "10.10.11.0/24"]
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
  default = 256
}

variable "ecs_memory" {
  type    = number
  default = 512
}

variable "ecs_desired_count" {
  type    = number
  default = 1
}

# ---- Database sizing: dev = small, cheap, disposable ----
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
  default = "db.t4g.micro"
}

variable "db_allocated_storage" {
  type    = number
  default = 20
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
  description = "Dev: short retention, backups are disposable"
  type        = number
  default     = 1
}

variable "db_deletion_protection" {
  description = "Dev: false, so environments can be torn down freely"
  type        = bool
  default     = false
}

variable "db_multi_az" {
  type    = bool
  default = false
}
