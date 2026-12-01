# Mot de passe généré par Terraform : jamais écrit dans Git ni dans un tfvars.
# Il n'existe que dans l'état (chiffré, bucket privé) et dans SSM Parameter Store (SecureString).
resource "random_password" "master" {
  length           = 24
  special          = true
  override_special = "!#%^*()-_=+[]{}:?" # caractères acceptés par RDS (pas de / @ " ni espace)
}

resource "aws_db_subnet_group" "this" {
  name        = "${var.name_prefix}-db-subnets"
  description = "Sous-reseaux prives de la base ${var.name_prefix}"
  subnet_ids  = var.db_subnet_ids
  tags        = merge(var.tags, { Name = "${var.name_prefix}-db-subnets" })
}

# Paramètres : TLS obligatoire pour toute connexion cliente.
resource "aws_db_parameter_group" "this" {
  name        = "${var.name_prefix}-mysql80"
  family      = "mysql8.0"
  description = "Parametres MySQL ${var.name_prefix}"

  parameter {
    name  = "require_secure_transport"
    value = "1"
  }

  tags = var.tags
}

resource "aws_db_instance" "this" {
  identifier     = "${var.name_prefix}-db"
  engine         = "mysql"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true # chiffrement au repos (clé KMS aws/rds)

  db_name  = var.db_name
  username = var.master_username
  password = random_password.master.result
  port     = var.db_port

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.db_sg_id]
  parameter_group_name   = aws_db_parameter_group.this.name
  publicly_accessible    = false # aucune IP publique : inaccessible depuis Internet
  multi_az               = var.multi_az

  backup_retention_period    = var.backup_retention_days
  copy_tags_to_snapshot      = true
  auto_minor_version_upgrade = true
  apply_immediately          = true

  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${var.name_prefix}-db-final"

  tags = merge(var.tags, { Name = "${var.name_prefix}-db" })
}

resource "aws_ssm_parameter" "db_password" {
  count = var.store_password_in_ssm ? 1 : 0

  name        = "/${replace(var.name_prefix, "-", "/")}/db/master-password"
  description = "Mot de passe maître RDS ${var.name_prefix}"
  type        = "SecureString"
  value       = random_password.master.result
  tags        = var.tags
}

resource "aws_ssm_parameter" "db_endpoint" {
  count = var.store_password_in_ssm ? 1 : 0

  name  = "/${replace(var.name_prefix, "-", "/")}/db/endpoint"
  type  = "String"
  value = aws_db_instance.this.address
  tags  = var.tags
}
