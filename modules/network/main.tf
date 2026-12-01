locals {
  # Une entrée par zone de disponibilité : facilite for_each et garde des clés stables.
  zones = {
    for idx, az in var.azs : az => {
      index       = idx
      public_cidr = var.public_subnet_cidrs[idx]
      app_cidr    = var.app_subnet_cidrs[idx]
      db_cidr     = var.db_subnet_cidrs[idx]
    }
  }

  # Zones qui reçoivent une NAT Gateway selon la stratégie retenue.
  nat_azs = var.nat_gateway_mode == "per_az" ? var.azs : (var.nat_gateway_mode == "single" ? [var.azs[0]] : [])
}

# ---------------------------------------------------------------- VPC + IGW
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.tags, { Name = "${var.name_prefix}-vpc" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-igw" })
}

# ---------------------------------------------------------------- Subnets
resource "aws_subnet" "public" {
  for_each = local.zones

  vpc_id                  = aws_vpc.this.id
  availability_zone       = each.key
  cidr_block              = each.value.public_cidr
  map_public_ip_on_launch = false # aucune IP publique automatique : seuls l'ALB et la NAT sont exposés

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-public-${each.key}"
    Tier = "public"
  })
}

resource "aws_subnet" "app" {
  for_each = local.zones

  vpc_id            = aws_vpc.this.id
  availability_zone = each.key
  cidr_block        = each.value.app_cidr

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-app-${each.key}"
    Tier = "private-app"
  })
}

resource "aws_subnet" "db" {
  for_each = local.zones

  vpc_id            = aws_vpc.this.id
  availability_zone = each.key
  cidr_block        = each.value.db_cidr

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-db-${each.key}"
    Tier = "private-db"
  })
}

# ---------------------------------------------------------------- Routage public
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-rt-public" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# ---------------------------------------------------------------- Sortie contrôlée (NAT)
resource "aws_eip" "nat" {
  for_each = toset(local.nat_azs)

  domain = "vpc"
  tags   = merge(var.tags, { Name = "${var.name_prefix}-eip-nat-${each.key}" })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_nat_gateway" "this" {
  for_each = toset(local.nat_azs)

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.public[each.key].id

  tags = merge(var.tags, { Name = "${var.name_prefix}-nat-${each.key}" })

  depends_on = [aws_internet_gateway.this]
}

# ---------------------------------------------------------------- Routage privé applicatif
# Une table par AZ : en mode per_az chaque AZ sort par sa propre NAT (pas de dépendance inter-AZ).
resource "aws_route_table" "app" {
  for_each = local.zones

  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-rt-app-${each.key}" })
}

resource "aws_route" "app_nat" {
  for_each = var.nat_gateway_mode == "none" ? {} : local.zones

  route_table_id         = aws_route_table.app[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = var.nat_gateway_mode == "per_az" ? aws_nat_gateway.this[each.key].id : aws_nat_gateway.this[var.azs[0]].id
}

resource "aws_route_table_association" "app" {
  for_each = aws_subnet.app

  subnet_id      = each.value.id
  route_table_id = aws_route_table.app[each.key].id
}

# ---------------------------------------------------------------- Routage base de données
# Aucune route vers Internet : les sous-réseaux DB sont totalement isolés.
resource "aws_route_table" "db" {
  vpc_id = aws_vpc.this.id
  tags   = merge(var.tags, { Name = "${var.name_prefix}-rt-db" })
}

resource "aws_route_table_association" "db" {
  for_each = aws_subnet.db

  subnet_id      = each.value.id
  route_table_id = aws_route_table.db.id
}

# ---------------------------------------------------------------- VPC endpoint S3 (gratuit)
# Le trafic vers S3 ne passe pas par la NAT : moins de coûts, pas de sortie Internet.
data "aws_region" "current" {}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${data.aws_region.current.name}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = concat([for rt in aws_route_table.app : rt.id], [aws_route_table.db.id])

  tags = merge(var.tags, { Name = "${var.name_prefix}-vpce-s3" })
}
