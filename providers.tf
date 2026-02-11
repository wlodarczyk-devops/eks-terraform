provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      owner       = var.owner
      product     = var.product
      environment = var.environment
      managed_by  = "terraform"
    }
  }
}
