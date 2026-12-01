# ============================================================ Security Groups
# Chaîne de confiance : Internet -> ALB -> App -> DB. Chaque niveau n'accepte
# que le Security Group du niveau précédent (pas de plage IP).

resource "aws_security_group" "alb" {
  name        = "${var.name_prefix}-sg-alb"
  description = "ALB : HTTP/HTTPS depuis Internet"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name_prefix}-sg-alb" })
}

resource "aws_security_group" "app" {
  name        = "${var.name_prefix}-sg-app"
  description = "Instances applicatives : trafic Web uniquement depuis le load balancer"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name_prefix}-sg-app" })
}

resource "aws_security_group" "db" {
  name        = "${var.name_prefix}-sg-db"
  description = "RDS : connexions uniquement depuis le SG applicatif"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.name_prefix}-sg-db" })
}

# ---------------------------------------------------------------- ALB
resource "aws_vpc_security_group_ingress_rule" "alb_web" {
  for_each = toset([for p in var.alb_ingress_ports : tostring(p)])

  security_group_id = aws_security_group.alb.id
  description       = "Web depuis Internet (port ${each.key})"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = tonumber(each.key)
  to_port           = tonumber(each.key)
}

resource "aws_vpc_security_group_egress_rule" "alb_to_app" {
  security_group_id            = aws_security_group.alb.id
  description                  = "Vers les instances applicatives"
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
}

# ---------------------------------------------------------------- App
resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  security_group_id            = aws_security_group.app.id
  description                  = "Web uniquement depuis le SG du load balancer"
  referenced_security_group_id = aws_security_group.alb.id
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
}

# Sortie HTTP/HTTPS (via NAT) : mises à jour de paquets et agent SSM.
resource "aws_vpc_security_group_egress_rule" "app_outbound" {
  for_each = toset(["80", "443"])

  security_group_id = aws_security_group.app.id
  description       = "Sortie ${each.key} (paquets, SSM) via NAT"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = tonumber(each.key)
  to_port           = tonumber(each.key)
}

resource "aws_vpc_security_group_egress_rule" "app_to_db" {
  security_group_id            = aws_security_group.app.id
  description                  = "Vers la base de donnees"
  referenced_security_group_id = aws_security_group.db.id
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
}

# ---------------------------------------------------------------- DB
resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  security_group_id            = aws_security_group.db.id
  description                  = "Base de donnees uniquement depuis le SG applicatif"
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
}
# Pas de règle egress sur le SG DB : RDS n'initie aucune connexion sortante.

# ============================================================ IAM (moindre privilège)
# Le rôle est créé seulement si le compte le permet (create_instance_role = true).
# Dans AWS Academy Learner Lab, iam:CreateRole est interdit : on réutilise alors
# le profil fourni (LabInstanceProfile). Voir docs/securite.md.

data "aws_iam_policy_document" "ec2_assume" {
  count = var.create_instance_role ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "app" {
  count = var.create_instance_role ? 1 : 0

  name               = "${var.name_prefix}-role-app"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume[0].json
  tags               = var.tags
}

# Administration sans SSH : Session Manager uniquement.
resource "aws_iam_role_policy_attachment" "ssm" {
  count = var.create_instance_role ? 1 : 0

  role       = aws_iam_role.app[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "app_s3" {
  count = var.create_instance_role ? 1 : 0

  statement {
    sid       = "ListAssets"
    actions   = ["s3:ListBucket"]
    resources = [var.assets_bucket_arn]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["assets/*"]
    }
  }

  statement {
    sid       = "ReadAssets"
    actions   = ["s3:GetObject"]
    resources = ["${var.assets_bucket_arn}/assets/*"]
  }
}

resource "aws_iam_role_policy" "app_s3" {
  count = var.create_instance_role ? 1 : 0

  name   = "read-assets-only"
  role   = aws_iam_role.app[0].id
  policy = data.aws_iam_policy_document.app_s3[0].json
}

resource "aws_iam_instance_profile" "app" {
  count = var.create_instance_role ? 1 : 0

  name = "${var.name_prefix}-profile-app"
  role = aws_iam_role.app[0].name
  tags = var.tags
}
