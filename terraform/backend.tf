terraform {
  backend "s3" {
    bucket         = "terraform-state-eks-cluster"
    key            = "eks-cluster/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locking"
    encrypt        = true
  }
}
