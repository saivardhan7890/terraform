terraform {
  backend "s3" {
    bucket = "sai-16122026"
    key    = "terraform.tfstate"
    encrypt        = true
    #use_lockfile     = true #s3 native locking supported  tf version 1.0.0 and above
    #dynamodb_table = "terraform-state-locks" # any version of terraform supports this
    region = "us-east-1"
  }
}
