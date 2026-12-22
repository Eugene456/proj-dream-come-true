terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9.1"
    }
  }
  backend "s3" {
    bucket       = "dct-tf-state-464859023675"
    key          = "main/terraform.tfstate"
    region       = "eu-north-1"
    use_lockfile = true
    encrypt      = true
  }
  required_version = ">= 1.17"
}

provider "aws" {
  region = "eu-north-1"
  default_tags {
    tags = {
      Project = "dream-come-true"
    }
  }
}
