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

# certbot DNS-01: VM may only create/delete _acme-challenge TXT records in our zone
resource "aws_iam_role_policy" "dct_vm_acme" {
  name = "dct-vm-acme"
  role = aws_iam_role.dct_vm_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action   = ["route53:ListHostedZones", "route53:GetChange"]
        Effect   = "Allow"
        Resource = "*"
      },
      {
        Action   = "route53:ChangeResourceRecordSets"
        Effect   = "Allow"
        Resource = aws_route53_zone.main.arn
        Condition = {
          "ForAllValues:StringEquals" = {
            "route53:ChangeResourceRecordSetsRecordTypes" = ["TXT"]
          }
          "ForAllValues:StringLike" = {
            "route53:ChangeResourceRecordSetsNormalizedRecordNames" = ["_acme-challenge.*"]
          }
        }
      },
      {
        Action   = "ssm:GetParameter"
        Effect   = "Allow"
        Resource = aws_ssm_parameter.acme_email.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "dct_vm_cwagent" {
  role       = aws_iam_role.dct_vm_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}