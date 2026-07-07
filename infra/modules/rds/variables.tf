variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "rds_sg_id" {
  type = string
}

variable "engine" {
  description = "Database engine: postgres or mysql"
  type        = string
  default     = "postgres"
}

variable "engine_version" {
  type    = string
  default = "16.3"
}

variable "instance_class" {
  type = string
}

variable "allocated_storage" {
  description = "Storage in GB"
  type        = number
}

variable "db_name" {
  type    = string
  default = "hotel_bookings_db"
}

variable "db_username" {
  type    = string
  default = "app_admin"
}

variable "db_password" {
  description = "Master password. Leave null to auto-generate a random password stored in Secrets Manager."
  type        = string
  default     = null
  sensitive   = true
}

variable "backup_retention_period" {
  description = "Days to retain automated backups"
  type        = number
}

variable "deletion_protection" {
  type = bool
}

variable "multi_az" {
  type    = bool
  default = false
}

variable "port" {
  type    = number
  default = 5432
}
