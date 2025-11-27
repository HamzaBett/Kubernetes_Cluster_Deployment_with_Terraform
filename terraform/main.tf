module "vpc" {
  source = "./modules/vpc"

  name                 = "${var.cluster_name}-vpc"
  cidr                 = var.vpc_cidr
  azs                  = var.availability_zones
  private_subnets      = var.private_subnets
  public_subnets       = var.public_subnets
  enable_dns_hostnames = var.enable_dns_hostnames
  create_igw           = var.create_igw
}

module "eks" {
  source    = "./modules/eks"
  cluster_name    = var.cluster_name
  vpc_id    = module.vpc.vpc_id
  subnet_ids      = module.vpc.private_subnets
}
