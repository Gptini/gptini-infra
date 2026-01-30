output "ec2_public_ip" {
  description = "EC2 Elastic IP address"
  value       = aws_eip.api.public_ip
}

output "ec2_public_dns" {
  description = "EC2 public DNS"
  value       = aws_instance.api.public_dns
}

output "rds_endpoint" {
  description = "RDS MySQL endpoint"
  value       = aws_db_instance.mysql.endpoint
}

output "rds_port" {
  description = "RDS MySQL port"
  value       = aws_db_instance.mysql.port
}

output "s3_attachments_bucket" {
  description = "S3 bucket for attachments"
  value       = aws_s3_bucket.attachments.bucket
}

output "s3_frontend_bucket" {
  description = "S3 bucket for frontend"
  value       = aws_s3_bucket.frontend.bucket
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = aws_cloudfront_distribution.frontend.id
}

output "cloudfront_domain_name" {
  description = "CloudFront domain name"
  value       = aws_cloudfront_distribution.frontend.domain_name
}

output "acm_certificate_arn" {
  description = "ACM certificate ARN"
  value       = aws_acm_certificate.main.arn
}

output "acm_validation_records" {
  description = "DNS records for ACM certificate validation"
  value = {
    for dvo in aws_acm_certificate.main.domain_validation_options : dvo.domain_name => {
      name  = dvo.resource_record_name
      type  = dvo.resource_record_type
      value = dvo.resource_record_value
    }
  }
}

# DNS Configuration Instructions
output "dns_configuration" {
  description = "DNS records to add in hosting.co.kr"
  value = <<-EOT

    ============================================
    호스팅케이알 DNS 설정 (수동으로 추가하세요)
    ============================================

    1. ACM 인증서 검증 레코드:
       - terraform output acm_validation_records 실행 후 나오는 CNAME 레코드 추가

    2. 프론트엔드 (CloudFront):
       - Type: CNAME
       - Host: www
       - Value: ${aws_cloudfront_distribution.frontend.domain_name}

       - Type: A (또는 ALIAS가 없으면 CNAME)
       - Host: @
       - Value: ${aws_cloudfront_distribution.frontend.domain_name}

    3. API 백엔드 (EC2):
       - Type: A
       - Host: api
       - Value: ${aws_eip.api.public_ip}

    ============================================
  EOT
}
