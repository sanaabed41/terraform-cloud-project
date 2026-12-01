data "aws_caller_identity" "current" {}
data "aws_elb_service_account" "current" {}
data "aws_region" "current" {}
data "aws_default_tags" "current" {}

locals {
  # Le nom d'un bucket est global : on suffixe par l'ID de compte pour garantir l'unicité.
  bucket_name = "${var.name_prefix}-assets-${data.aws_caller_identity.current.account_id}"
  bucket_id   = terraform_data.this.output.name
  bucket_arn  = "arn:aws:s3:::${terraform_data.this.output.name}"
  alb_log_arn = "${local.bucket_arn}/${var.alb_log_prefix}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"
  bucket_tags = merge(data.aws_default_tags.current.tags, var.tags, { Name = local.bucket_name })
}

# Learner Lab : une SCP interdit s3:GetBucketObjectLockConfiguration, que la ressource
# aws_s3_bucket lit à chaque refresh (AccessDenied). Le bucket est donc créé/supprimé
# par l'AWS CLI (scripts/s3-bucket.sh) ; tous ses réglages restent gérés ci-dessous.
resource "terraform_data" "this" {
  triggers_replace = [local.bucket_name, data.aws_region.current.name]

  input = {
    name          = local.bucket_name
    region        = data.aws_region.current.name
    force_destroy = var.force_destroy # true en dev/test pour que terraform destroy vide le bucket
    script        = "${path.module}/scripts/s3-bucket.sh"
  }

  provisioner "local-exec" {
    interpreter = ["bash", "-c"]
    command     = "bash \"${self.input.script}\" create \"${self.input.name}\" \"${self.input.region}\""
    environment = {
      TAGS_JSON = jsonencode({ TagSet = [for k, v in local.bucket_tags : { Key = k, Value = v }] })
    }
  }

  provisioner "local-exec" {
    when        = destroy
    interpreter = ["bash", "-c"]
    command     = "bash \"${self.input.script}\" delete \"${self.input.name}\" \"${self.input.region}\" \"${self.input.force_destroy}\""
  }
}

resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = local.bucket_id
  rule {
    object_ownership = "BucketOwnerEnforced" # ACL désactivées
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = local.bucket_id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = local.bucket_id
  versioning_configuration {
    status = "Enabled"
  }
}

# SSE-S3 (AES256) : seul chiffrement accepté par la livraison des logs ALB.
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = local.bucket_id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  bucket = local.bucket_id

  rule {
    id     = "expire-logs"
    status = "Enabled"
    filter {
      prefix = "${var.alb_log_prefix}/"
    }
    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
    expiration {
      days = var.log_retention_days
    }
  }

  rule {
    id     = "cleanup-old-versions"
    status = "Enabled"
    filter {}
    noncurrent_version_expiration {
      noncurrent_days = var.noncurrent_version_days
    }
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}

data "aws_iam_policy_document" "bucket" {
  # Refuse toute requête non chiffrée en transit.
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]
    resources = [
      local.bucket_arn,
      "${local.bucket_arn}/*",
    ]
    principals {
      type        = "*"
      identifiers = ["*"]
    }
    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }

  # Livraison des journaux d'accès de l'ALB (régions historiques : compte ELB régional).
  dynamic "statement" {
    for_each = var.enable_alb_log_delivery ? [1] : []
    content {
      sid       = "AllowALBLogDeliveryLegacy"
      actions   = ["s3:PutObject"]
      resources = [local.alb_log_arn]
      principals {
        type        = "AWS"
        identifiers = [data.aws_elb_service_account.current.arn]
      }
    }
  }

  # Livraison des journaux (régions récentes : principal de service).
  dynamic "statement" {
    for_each = var.enable_alb_log_delivery ? [1] : []
    content {
      sid       = "AllowALBLogDeliveryService"
      actions   = ["s3:PutObject"]
      resources = [local.alb_log_arn]
      principals {
        type        = "Service"
        identifiers = ["logdelivery.elasticloadbalancing.amazonaws.com"]
      }
    }
  }
}

resource "aws_s3_bucket_policy" "this" {
  bucket = local.bucket_id
  policy = data.aws_iam_policy_document.bucket.json

  depends_on = [aws_s3_bucket_public_access_block.this]
}

# Ressource de démonstration : un fichier statique dans le préfixe assets/.
resource "aws_s3_object" "readme" {
  bucket       = local.bucket_id
  key          = "assets/README.txt"
  content      = "Bucket de ressources du projet ${var.name_prefix} - géré par Terraform.\n"
  content_type = "text/plain"
}
