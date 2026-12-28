# ==============================================================================
# File       : modules/rds/main.tf
# Author     : Ali Naveed
# Date       : 2026-12-28
# UseCase    : Private PostgreSQL database for the shop policy and its vectors.
#              AWS creates the password and keeps it in Secrets Manager, so it
#              never appears in the code or in the Terraform state.
# Tech Stack : Terraform, Amazon RDS for PostgreSQL, AWS Secrets Manager
# ==============================================================================

# the private subnets the database may use, one per zone
resource "aws_db_subnet_group" "this" {
  name       = "${var.name}-db-subnets"
  subnet_ids = var.subnet_ids

  tags = { Name = "${var.name}-db-subnets" }
}

resource "aws_db_instance" "this" {
  identifier     = "${var.name}-db"
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = var.storage_gb
  storage_type      = "gp3"
  storage_encrypted = true

  db_name                     = var.db_name
  username                    = var.db_user
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.security_group_id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  backup_retention_period = var.backup_days
  deletion_protection     = var.deletion_protection
  skip_final_snapshot     = !var.deletion_protection

  # only needed when a last snapshot is taken before deleting
  final_snapshot_identifier = var.deletion_protection ? "${var.name}-db-final" : null

  apply_immediately = true

  tags = { Name = "${var.name}-db" }
}
