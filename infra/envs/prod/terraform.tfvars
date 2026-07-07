project_name = "hotel-booking"
environment  = "prod"
aws_region   = "ap-south-1"

vpc_cidr             = "10.20.0.0/16"
public_subnet_cidrs  = ["10.20.0.0/24", "10.20.1.0/24"]
private_subnet_cidrs = ["10.20.10.0/24", "10.20.11.0/24"]
azs                  = ["ap-south-1a", "ap-south-1b"]

container_image = "nginx:latest"
container_port  = 80

ecs_cpu           = 512
ecs_memory        = 1024
ecs_desired_count = 2

db_engine                  = "postgres"
db_engine_version          = "16.3"
db_instance_class          = "db.r6g.large"
db_allocated_storage       = 100
db_name                    = "hotel_bookings_db"
db_username                = "app_admin"
db_port                    = 5432
db_backup_retention_period = 30
db_deletion_protection     = true
db_multi_az                = true
