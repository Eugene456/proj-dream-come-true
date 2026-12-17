resource "aws_iam_openid_connect_provider" "git_open_id" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

resource "aws_iam_role" "dct_git_role" {
  name = "dct-git-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRoleWithWebIdentity"
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.git_open_id.arn
        }
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:Eugene456@52257839/proj-dream-come-true@1500717425:ref:refs/heads/main"
          }
        }
      },
    ]
  })
}

resource "aws_iam_role_policy" "git_policy" {
  name = "dct-github-deploy"
  role = aws_iam_role.dct_git_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "ssm:SendCommand",
        ]
        Effect   = "Allow"
        Resource = [aws_instance.vm_dct.arn, "arn:aws:ssm:eu-north-1::document/AWS-RunShellScript"]
      },
      {
        Action = [
          "ssm:GetCommandInvocation",
        ]
        Effect   = "Allow"
        Resource = "*"
      },
    ]
  })
}