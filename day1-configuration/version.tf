## AWS Provder Version ##
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">4.0.0, <5.0.0" #required verson of aws provider
    }
  }
}

### terrafrom version ###
terraform {
  required_version = ">= 1.3.0"
}