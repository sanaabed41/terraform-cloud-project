# Valeurs NON sensibles de l'environnement dev (aucun secret ici).
aws_region   = "us-east-1"
project_name = "cloud5"
environment  = "dev"
owner        = "equipe-cloud5"

vpc_cidr         = "10.20.0.0/16"
az_count         = 2
nat_gateway_mode = "single"

instance_type    = "t3.micro"
min_size         = 2
max_size         = 4
desired_capacity = 2

db_instance_class        = "db.t3.micro"
db_multi_az              = false
db_backup_retention_days = 1
db_deletion_protection   = false
db_skip_final_snapshot   = true

storage_force_destroy   = true
alb_deletion_protection = false
