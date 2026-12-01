data "aws_caller_identity" "current" {}
data "aws_elb_service_account" "current" {}

locals {
  # Le nom d'un bucket est global : on suffixe par l'ID de compte pour garantir l'unicité.
  bucket_name = "${var.name_prefix}-assets-${data.aws_caller_identity.current.account_id}"
  alb_log_arn = "${aws_s3_bucket.this.arn}/${var.alb_log_prefix}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"
}

resource "aws_s3_bucket" "this" {
  bucket        = local.bucket_name
  force_destroy = var.force_destroy # true en dev/test pour que terraform destroy vide le bucket

  tags = merge(var.tags, { Name = local.bucket_name })
}

resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.this.id
  rule {
    object_ownership = "BucketOwnerEnforced" # ACL désactivées
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = aws_s3_bucket.this.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id
  versioning_configuration {
    status = "Enabled"
  }
}

# SSE-S3 (AES256) : seul chiffrement accepté par la livraison des logs ALB.
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  bucket = aws_s3_bucket.this.id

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
      aws_s3_bucket.this.arn,
      "${aws_s3_bucket.this.arn}/*",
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
  bucket = aws_s3_bucket.this.id
  policy = data.aws_iam_policy_document.bucket.json

  depends_on = [aws_s3_bucket_public_access_block.this]
}

# Ressource de démonstration : un fichier statique dans le préfixe assets/.
resource "aws_s3_object" "readme" {
  bucket       = aws_s3_bucket.this.id
  key          = "assets/README.txt"
  content      = "Bucket de ressources du projet ${var.name_prefix} - géré par Terraform.\n"
  content_type = "text/plain"
}
