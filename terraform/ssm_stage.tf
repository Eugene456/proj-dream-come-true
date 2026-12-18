# The ONLY thing developers' workflows may run on the VM:
# "deploy <component> with <tag> to stage". Nothing else.

resource "aws_ssm_document" "deploy_stage" {
  name            = "dct-deploy-stage"
  document_type   = "Command"
  document_format = "JSON"

  content = jsonencode({
    schemaVersion = "2.2"
    description   = "Deploy one component of Dream Come True to STAGE"
    parameters = {
      component = {
        type          = "String"
        description   = "Which part to deploy"
        allowedValues = ["backend", "frontend"]
      }
      tag = {
        type           = "String"
        description    = "Image tag (git commit SHA of the app repo)"
        allowedPattern = "^[0-9a-f]{7,40}$"
      }
    }
    mainSteps = [
      {
        action = "aws:runShellScript"
        name   = "deployStage"
        inputs = {
          timeoutSeconds = "600"
          runCommand = [
            "set -eu",
            "mkdir -p /opt/dct-stage && cd /opt/dct-stage",
            "RAW=https://raw.githubusercontent.com/Eugene456/proj-dream-come-true/main/deploy/stage",
            "curl -fsSL $RAW/compose.yaml -o compose.yaml",
            "curl -fsSL $RAW/deploy-stage.sh -o deploy-stage.sh",
            "bash deploy-stage.sh {{ component }} {{ tag }}",
          ]
        }
      },
    ]
  })
}