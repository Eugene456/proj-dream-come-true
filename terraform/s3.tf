resource "aws_s3_bucket" "dct_db_backups" {
  bucket = "dct-db-backups-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_public_access_block" "dct_db_public_access" {
  bucket = aws_s3_bucket.dct_db_backups.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "dct_db_lifecycle_config" {
  bucket = aws_s3_bucket.dct_db_backups.bucket

  rule {
    id     = "expire-old-backups"
    status = "Enabled"
    filter {}
    expiration {
      days = 14
    }
  }

}