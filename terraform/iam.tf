resource "aws_iam_role" "dct_vm_role" {
  name = "dct_vm_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
  })
}

resource "aws_iam_role_policy_attachment" "dct_vm_attach" {
  role       = aws_iam_role.dct_vm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "dct_vm_profile" {
  name = "dct_vm_profile"
  role = aws_iam_role.dct_vm_role.name
}

data "aws_caller_identity" "current" {

}

resource "aws_iam_role_policy" "dct_vm_access" {
  name = "dct-vm-access"
  role = aws_iam_role.dct_vm_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "ssm:GetParametersByPath",
        ]
        Effect = "Allow"
        Resource = [
          "arn:aws:ssm:eu-north-1:${data.aws_caller_identity.current.account_id}:parameter/dct/backend",
          "arn:aws:ssm:eu-north-1:${data.aws_caller_identity.current.account_id}:parameter/dct/stage/backend",
        ]
      },
      {
        Action   = ["s3:PutObject", "s3:GetObject"]
        Effect   = "Allow"
        Resource = "${aws_s3_bucket.dct_db_backups.arn}/*"
      },
      {
        Action = [
          "s3:ListBucket",
        ]
        Effect   = "Allow"
        Resource = aws_s3_bucket.dct_db_backups.arn
      }
    ]
  })
}

