variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-2"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "domain_name" {
  description = "Domain name"
  type        = string
  default     = "gptini.org"
}

# EC2
variable "ec2_instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "ec2_key_name" {
  description = "EC2 key pair name for SSH access"
  type        = string
}

# RDS
variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "db_name" {
  description = "Database name"
  type        = string
  default     = "gptini"
}

variable "db_username" {
  description = "Database master username"
  type        = string
  default     = "gptini_admin"
}

variable "db_password" {
  description = "Database master password"
  type        = string
  sensitive   = true
}

# Local development
variable "my_ip" {
  description = "Your IP address for local DB access (CIDR format, e.g., 1.2.3.4/32)"
  type        = string
  default     = "0.0.0.0/0" # 개발 편의상 전체 허용, 보안 필요시 특정 IP로 변경
}
