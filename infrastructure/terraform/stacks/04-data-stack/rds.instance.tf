resource "aws_db_instance" "marketplace" {
  identifier                  = "residencia-f07-marketplace"
  engine                      = "postgres"
  engine_version              = var.postgres_engine_version
  instance_class              = "db.t4g.micro"
  allocated_storage           = 20
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "marketplace"
  username                    = "marketplace_admin"
  manage_master_user_password = true
  port                        = 5432
  db_subnet_group_name        = aws_db_subnet_group.private.name
  vpc_security_group_ids      = [var.network.security_group_ids.database]
  publicly_accessible         = false
  multi_az                    = false
  backup_retention_period     = 7
  deletion_protection         = true
  skip_final_snapshot         = false
  final_snapshot_identifier   = var.final_snapshot_identifier
}
