module "network" {
  source   = "./modules/network"
  name     = var.name
  vpc_cidr = var.vpc_cidr
}

module "database" {
  source           = "./modules/database"
  name             = var.name
  db_subnet_ids    = module.network.db_subnet_ids
  db_sg_id         = module.network.db_sg_id
  instance_class   = var.db_instance_class
  multi_az         = var.db_multi_az
  backup_retention = var.db_backup_retention
}

module "compute" {
  source            = "./modules/compute"
  name              = var.name
  region            = var.region
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  app_subnet_ids    = module.network.app_subnet_ids
  alb_sg_id         = module.network.alb_sg_id
  app_sg_id         = module.network.app_sg_id
  instance_type     = var.instance_type
  asg_min           = var.asg_min
  asg_max           = var.asg_max
  asg_desired       = var.asg_desired
  db_address        = module.database.address
  db_secret_arn     = module.database.secret_arn
  hosted_zone_name  = var.hosted_zone_name
  domain_name       = var.domain_name
}

module "monitoring" {
  source        = "./modules/monitoring"
  name          = var.name
  alert_email   = var.alert_email
  alb_suffix    = module.compute.alb_arn_suffix
  tg_suffix     = module.compute.tg_arn_suffix
  db_identifier = module.database.identifier
}
