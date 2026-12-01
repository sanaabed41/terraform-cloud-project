# Les modules sont communs à dev, test et prod : seules les variables changent.

module "network" {
  source = "../../modules/network"

  name_prefix         = local.name_prefix
  vpc_cidr            = var.vpc_cidr
  azs                 = local.azs
  public_subnet_cidrs = local.public_subnet_cidrs
  app_subnet_cidrs    = local.app_subnet_cidrs
  db_subnet_cidrs     = local.db_subnet_cidrs
  nat_gateway_mode    = var.nat_gateway_mode
}

module "storage" {
  source = "../../modules/storage"

  name_prefix             = local.name_prefix
  force_destroy           = var.storage_force_destroy
  enable_alb_log_delivery = var.enable_alb_access_logs
  log_retention_days      = var.log_retention_days
}

module "security" {
  source = "../../modules/security"

  name_prefix                    = local.name_prefix
  vpc_id                         = module.network.vpc_id
  alb_ingress_ports              = var.certificate_arn == null ? [80] : [80, 443]
  create_instance_role           = var.create_instance_role
  existing_instance_profile_name = var.instance_profile_name
  assets_bucket_arn              = module.storage.bucket_arn
}

module "load_balancer" {
  source = "../../modules/load-balancer"

  name_prefix                = local.name_prefix
  vpc_id                     = module.network.vpc_id
  public_subnet_ids          = module.network.public_subnet_ids
  alb_sg_id                  = module.security.alb_sg_id
  certificate_arn            = var.certificate_arn
  access_logs_bucket         = var.enable_alb_access_logs ? module.storage.bucket_id : null
  access_logs_prefix         = module.storage.alb_log_prefix
  enable_deletion_protection = var.alb_deletion_protection
}

module "compute" {
  source = "../../modules/compute"

  name_prefix           = local.name_prefix
  project_name          = var.project_name
  environment           = var.environment
  instance_type         = var.instance_type
  app_subnet_ids        = module.network.app_subnet_ids
  app_sg_id             = module.security.app_sg_id
  instance_profile_name = module.security.instance_profile_name
  target_group_arns     = [module.load_balancer.target_group_arn]
  min_size              = var.min_size
  max_size              = var.max_size
  desired_capacity      = var.desired_capacity
  tags                  = local.common_tags # default_tags ne se propage pas aux instances lancées par l'ASG
}

module "database" {
  source = "../../modules/database"

  name_prefix           = local.name_prefix
  db_subnet_ids         = module.network.db_subnet_ids
  db_sg_id              = module.security.db_sg_id
  instance_class        = var.db_instance_class
  multi_az              = var.db_multi_az
  backup_retention_days = var.db_backup_retention_days
  deletion_protection   = var.db_deletion_protection
  skip_final_snapshot   = var.db_skip_final_snapshot
}
