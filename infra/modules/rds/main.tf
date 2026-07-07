locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

# Auto-generate a strong password when one isn't supplied, so no secret
# ever needs to live in tfvars or version control.
resource "random_password" "master" {
  count            = var.db_password == null ? 1 : 0
  length           = 20
  special          = true
  override_special = "!#$%^&*()-_=+"
}

locals {
  db_password = var.db_password != null ? var.db_password : random_password.master[0].result
}

resource "aws_db_subnet_group" "this" {
  name       = "${local.name_prefix}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name        = "${local.name_prefix}-db-subnet-group"
    Environment = var.environment
  }
}

resource "aws_db_instance" "this" {
  identifier     = "${local.name_prefix}-db"
  engine         = var.engine
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.allocated_storage * 2
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = var.db_name
  username = var.db_username
  password = local.db_password
  port     = var.port

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.rds_sg_id]

  # Private only - never publicly reachable. Only ECS security group
  # (via the security group rule) can reach this on var.port.
  publicly_accessible = false

  multi_az                = var.multi_az
  backup_retention_period = var.backup_retention_period
  deletion_protection     = var.deletion_protection
  skip_final_snapshot     = !var.deletion_protection
  final_snapshot_identifier = var.deletion_protection ? "${local.name_prefix}-final-snapshot" : null

  tags = {
    Name        = "${local.name_prefix}-rds"
    Environment = var.environment
  }
}

# Store the generated credentials in Secrets Manager so the ECS task can
# read them at runtime instead of hardcoding them in the task definition.
resource "aws_secretsmanager_secret" "db_credentials" {
  name = "${local.name_prefix}-db-credentials"

  tags = {
    Environment = var.environment
  }
}

resource "aws_secretsmanager_secret_version" "db_credentials" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = var.db_username
    password = local.db_password
    host     = aws_db_instance.this.address
    port     = var.port
    dbname   = var.db_name
  })
}
