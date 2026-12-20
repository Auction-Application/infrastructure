# commenting out rds proxy because i cannot connect to rds proxy from my pc, it is not publicly accessible, it is accessible only inside the respective vpc. If rds proxy needs to be accessible from my pc, i have to do some "https://stackoverflow.com/questions/63278572/cant-connect-to-rds-postgresql-db-instance-through-an-rds-proxy" bla bla bla to connect to it from my pc. And it costs me more money too. 
# So, commenting this out for now, use rds proxy later in deployment.

# data "aws_iam_policy_document" "rds_proxy_role_docx" {
#   version = "2012-10-17"
#   statement {
#     sid    = "roleForRDSProxy"
#     effect = "Allow"
#     principals {
#       type = "Service"

#       identifiers = ["rds.amazonaws.com"]

#     }
#     actions = ["sts:AssumeRole"]
#   }


# }

# data "aws_iam_policy_document" "secret_manager_access_rds_proxy_docx" {
#   version = "2012-10-17"
#   statement {
#     sid    = "accessToSecretManagerForRDSProxy"
#     effect = "Allow"
#     actions = [
#       "secretsmanager:GetSecretValue",
#       "secretsmanager:DescribeSecret"
#     ]
#     resources = [aws_db_instance.file_uploader_db.master_user_secret[0].secret_arn]
#   }
# }


# resource "aws_iam_policy" "secret_manager_access" {
#   name        = "access-secret-manager"
#   path        = "/"
#   description = "Gives access to secret manager secret"
#   policy      = data.aws_iam_policy_document.secret_manager_access_rds_proxy_docx.json
# }

# resource "aws_iam_role" "rds_proxy_role" {
#   name               = "rds-proxy-role"
#   assume_role_policy = data.aws_iam_policy_document.rds_proxy_role_docx.json
# }

# resource "aws_iam_role_policy_attachment" "rds_proxy_secret_policy" {
#   role       = aws_iam_role.rds_proxy_role.name
#   policy_arn = aws_iam_policy.secret_manager_access.arn
# }

# resource "aws_db_proxy" "file_uploader_rds_proxy" {
#   name = "file-uploader-rds-proxy"

#   engine_family       = "POSTGRESQL"
#   idle_client_timeout = 1800
#   require_tls         = true
#   role_arn            = aws_iam_role.rds_proxy_role.arn
#   # todo use subnet by creating vpc config in terraform, do not use default vpc
#   vpc_subnet_ids         = ["subnet-090ef1320332c5743", "subnet-09d17dfbfc9906626", "subnet-07641eb81be29246b"]
#   vpc_security_group_ids = [aws_security_group.rds_proxy_sg.id]
#   default_auth_scheme    = "NONE"
#   auth {
#     auth_scheme               = "SECRETS"
#     iam_auth                  = "DISABLED"
#     client_password_auth_type = "POSTGRES_SCRAM_SHA_256"
#     secret_arn                = aws_db_instance.file_uploader_db.master_user_secret[0].secret_arn
#   }
# }

# resource "aws_db_proxy_default_target_group" "rds_proxy_target_group" {
#   db_proxy_name = aws_db_proxy.file_uploader_rds_proxy.name


#   connection_pool_config {
#     connection_borrow_timeout    = 60
#     max_connections_percent      = 80
#     max_idle_connections_percent = 40
#   }

#   lifecycle {
#     replace_triggered_by = [aws_db_proxy.file_uploader_rds_proxy.id]
#   }

# }

# resource "aws_db_proxy_target" "file_uploader_proxy_target" {
#   db_instance_identifier = aws_db_instance.file_uploader_db.identifier
#   db_proxy_name          = aws_db_proxy.file_uploader_rds_proxy.name
#   target_group_name      = aws_db_proxy_default_target_group.rds_proxy_target_group.name

#   lifecycle {
#     replace_triggered_by = [aws_db_proxy.file_uploader_rds_proxy.id]
#   }
# }

# resource "aws_security_group" "rds_proxy_sg" {
#   name        = "rds_proxy_sg"
#   description = "Allow tcp-5432 for all inbound traffic and outbound is all protocols"
# }

# resource "aws_vpc_security_group_ingress_rule" "allow_rds_proxy_ingress" {
#   security_group_id = aws_security_group.rds_proxy_sg.id
#   from_port         = aws_db_instance.file_uploader_db.port
#   to_port           = aws_db_instance.file_uploader_db.port
#   ip_protocol       = "tcp"
#   cidr_ipv4         = "0.0.0.0/0"
# }

# resource "aws_vpc_security_group_egress_rule" "allow_rds_proxy_egress" {
#   security_group_id = aws_security_group.rds_proxy_sg.id
#   ip_protocol       = -1
#   cidr_ipv4         = "0.0.0.0/0"
# }



