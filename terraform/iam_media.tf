

resource "aws_iam_user" "frontend_dev" {
  name = "dct-frontend-dev"
}

resource "aws_iam_user_policy" "frontend_dev_media" {
  name = "dct-media-rw"
  user = aws_iam_user.frontend_dev.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "MediaBucketLevel"
        Effect   = "Allow"
        Action   = ["s3:ListBucket", "s3:GetBucketLocation"]
        Resource = aws_s3_bucket.dct_media.arn
      },
      {
        Sid      = "MediaObjects"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "${aws_s3_bucket.dct_media.arn}/*"
      },
    ]
  })
}

resource "aws_iam_access_key" "frontend_dev" {
  user = aws_iam_user.frontend_dev.name
}