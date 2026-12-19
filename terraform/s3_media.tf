resource "aws_s3_bucket" "dct_media" {
  bucket = "dream-come-true-media"
}

resource "aws_s3_bucket_versioning" "dct_media" {
  bucket = aws_s3_bucket.dct_media.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "dct_media" {
  bucket = aws_s3_bucket.dct_media.id

  rule {
    id     = "expire-old-versions"
    status = "Enabled"
    filter {}

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

resource "aws_s3_bucket_public_access_block" "dct_media" {
  bucket = aws_s3_bucket.dct_media.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "dct_media_public_read" {
  bucket = aws_s3_bucket.dct_media.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadObjects"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.dct_media.arn}/*"
      },
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.dct_media]
}