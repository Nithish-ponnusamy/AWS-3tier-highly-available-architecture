resource "aws_db_subnet_group" "this" {
  name       = "${var.name}-db-subnet-group"
  subnet_ids = var.db_subnet_ids

  tags = { Name = "${var.name}-db-subnet-group" }
}

resource "aws_db_instance" "this" {
  identifier = "${var.name}-db"
  engine     = "mysql"

  instance_class      = var.instance_class
  allocated_storage   = 20
  storage_type        = "gp3"
  storage_encrypted   = true
  multi_az            = var.multi_az
  publicly_accessible = false
  db_name             = "appdb"
  username            = "admin"

  # AWS creates the password in Secrets Manager. No password in code or state files.
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.db_sg_id]

  backup_retention_period = var.backup_retention
  skip_final_snapshot     = true
  deletion_protection     = false
}
