# Security Group for RDS
resource "aws_security_group" "rds" {
  name        = "gptini-rds-sg"
  description = "Security group for RDS MySQL"
  vpc_id      = aws_vpc.main.id

  # EC2에서 접속
  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2.id]
    description     = "EC2 access"
  }

  # 로컬 개발용 (필요시 IP 변경)
  ingress {
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
    description = "Local development"
  }

  tags = {
    Name = "gptini-rds-sg"
  }
}

# DB Subnet Group (public for local access)
resource "aws_db_subnet_group" "main" {
  name       = "gptini-db-subnet-group"
  subnet_ids = [aws_subnet.public_a.id, aws_subnet.public_c.id]

  tags = {
    Name = "gptini-db-subnet-group"
  }
}

# RDS MySQL Instance
resource "aws_db_instance" "mysql" {
  identifier = "gptini-mysql"

  engine               = "mysql"
  engine_version       = "8.0"
  instance_class       = var.db_instance_class
  allocated_storage    = 20
  max_allocated_storage = 100 # Enable storage autoscaling

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]

  # Backup
  backup_retention_period = 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "Mon:04:00-Mon:05:00"

  # Settings
  multi_az               = false # Set to true for production HA
  publicly_accessible    = true  # Allow local development access
  skip_final_snapshot    = true  # Skip snapshot for faster destroy/recreate
  final_snapshot_identifier = "gptini-mysql-final-snapshot"

  # Performance Insights (not supported on t3.micro)
  performance_insights_enabled = false

  tags = {
    Name = "gptini-mysql"
  }
}
