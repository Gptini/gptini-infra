terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # S3 backend for state management (uncomment after creating the bucket)
  # backend "s3" {
  #   bucket         = "gptini-terraform-state"
  #   key            = "infra/terraform.tfstate"
  #   region         = "ap-northeast-2"
  #   encrypt        = true
  #   dynamodb_table = "gptini-terraform-lock"
  # }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "gptini"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

# For ACM certificate (CloudFront requires us-east-1)
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = {
      Project     = "gptini"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
