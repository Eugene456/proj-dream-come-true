# Role for DEVELOPERS' repos: on push to main they may only deploy to stage
# (via the dct-deploy-stage document). They cannot touch prod.

resource "aws_iam_role" "dct_stage_deploy_role" {
  name = "dct-stage-deploy-role"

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
            "token.actions.githubusercontent.com:sub" = [
              "repo:Arenkton@262073943/dream-come-true@1497665564:ref:refs/heads/main",
              "repo:NickDevX@194421889/dream-come-true@1499530754:ref:refs/heads/main",
            ]
          }
        }
      },
    ]
  })
}

resource "aws_iam_role_policy" "stage_deploy_policy" {
  name = "dct-stage-deploy"
  role = aws_iam_role.dct_stage_deploy_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action   = ["ssm:SendCommand"]
        Effect   = "Allow"
        Resource = [aws_instance.vm_dct.arn, aws_ssm_document.deploy_stage.arn]
      },
      {
        Action   = ["ssm:GetCommandInvocation"]
        Effect   = "Allow"
        Resource = "*"
      },
    ]
  })
}