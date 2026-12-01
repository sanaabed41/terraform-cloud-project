# Valeurs NON sensibles de l'environnement prod.
aws_region   = "us-east-1"
project_name = "cloud5"
environment  = "prod"
owner        = "equipe-cloud5"

vpc_cidr         = "10.40.0.0/16"
az_count         = 2
nat_gateway_mode = "per_az" # une NAT par AZ : pas de point de défaillance unique

instance_type    = "t3.small"
min_size         = 2
max_size         = 6
desired_capacity = 2

db_instance_class        = "db.t3.small"
db_multi_az              = true
db_backup_retention_days = 7
db_deletion_protection   = true
db_skip_final_snapshot   = false

storage_force_destroy   = false
alb_deletion_protection = true

# HTTPS en prod : renseigner un certificat ACM validé pour votre domaine
# certificate_arn = "arn:aws:acm:us-east-1:<ACCOUNT_ID>:certificate/<ID>"
