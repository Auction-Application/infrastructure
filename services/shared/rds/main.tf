resource "aws_security_group" "rds_sg" {
  name_prefix = "rds_sg"
  # description = "Allow access from only rds proxy"
  description = "Allow tcp-5432 for all inbound traffic and outbound is all protocols"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "allow_rds_ingress" {
  security_group_id = aws_security_group.rds_sg.id
  from_port         = aws_db_instance.file_uploader_db.port
  to_port           = aws_db_instance.file_uploader_db.port
  ip_protocol       = "tcp"
  # referenced_security_group_id = aws_security_group.rds_proxy_sg.id
  cidr_ipv4 = "0.0.0.0/0"

}

resource "aws_vpc_security_group_egress_rule" "allow_rds_egress" {
  security_group_id = aws_security_group.rds_sg.id
  # from_port                    = aws_db_instance.file_uploader_db.port
  # to_port                      = aws_db_instance.file_uploader_db.port
  # ip_protocol                  = "tcp"
  # referenced_security_group_id = aws_security_group.rds_proxy_sg.id
  ip_protocol = -1
  cidr_ipv4   = "0.0.0.0/0"
}



resource "aws_db_parameter_group" "cdc_stream" {
  name_prefix = "cdc-stream-pg"
  family      = "postgres18"

  parameter {
    name         = "rds.logical_replication"
    value        = "1"
    apply_method = "pending-reboot"
  }
  parameter {
    name         = "max_wal_senders"
    value        = "5"
    apply_method = "pending-reboot"
  }
  parameter {
    name         = "max_replication_slots"
    value        = "5"
    apply_method = "pending-reboot"
  }
  parameter {
    name         = "max_slot_wal_keep_size"
    value        = "8192"
    apply_method = "pending-reboot"
  }

  lifecycle {
    create_before_destroy = true
  }
}


resource "aws_db_instance" "file_uploader_db" {
  identifier                  = "file-uploader-db"
  allocated_storage           = 10
  max_allocated_storage       = 20
  db_name                     = "file_uploader_db"
  engine                      = "postgres"
  auto_minor_version_upgrade  = true
  skip_final_snapshot         = true
  publicly_accessible         = true
  instance_class              = "db.t4g.micro"
  network_type                = "IPV4"
  manage_master_user_password = true
  engine_version              = 18
  username                    = "file_uploader_app"
  port                        = 5432
  vpc_security_group_ids      = [aws_security_group.rds_sg.id]
  parameter_group_name        = aws_db_parameter_group.cdc_stream.name
  apply_immediately           = true
}

resource "aws_secretsmanager_secret_rotation" "password_rotation" {
  secret_id = aws_db_instance.file_uploader_db.master_user_secret[0].secret_arn

  rotation_rules {
    automatically_after_days = 90
  }
}


