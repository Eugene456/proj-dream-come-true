terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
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