project_name = "hotel-booking"
environment  = "dev"
aws_region   = "ap-south-1"

vpc_cidr             = "10.10.0.0/16"
public_subnet_cidrs  = ["10.10.0.0/24", "10.10.1.0/24"]
private_subnet_cidrs = ["10.10.10.0/24", "10.10.11.0/24"]
azs                  = ["ap-south-1a", "ap-south-1b"]

container_image = "nginx:latest"
container_port  = 80

ecs_cpu           = 256
ecs_memory        = 512
ecs_desired_count = 1

db_engine                  = "postgres"
db_engine_version          = "16.3"
db_instance_class          = "db.t4g.micro"
db_allocated_storage       = 20
db_name                    = "hotel_bookings_db"
db_username                = "app_admin"
db_port                    = 5432
db_backup_retention_period = 1
db_deletion_protection     = false
db_multi_az                = false
