/*#Parameter Store as a second storage for Secrets Manager
resource "aws_ssm_parameter" "username" {
  name        = "username"
  description = "Username for the RDS server"
  type        = "SecureString"
  value       = var.db_username
  tags = {
    environment = "production"
  }
}
resource "aws_ssm_parameter" "password" {
  name        = "password"
  description = "password for the RDS"
  type        = "SecureString"
  value       = random_password.master.result
  tags = {
    environment = "production"
  }
}
*/
#It is best practice to store username and passwords in Secrets Manager and host,port,dbname in Parameter Store
resource "aws_ssm_parameter" "port" {
  name        = "port"
  description = "This is the RDS port"
  type        = "SecureString"
  value       = 3306
  tags = {
    environment = "production"
  }
}
resource "aws_ssm_parameter" "host" {
  name        = "host"
  description = "This is the endpoint to the RDS instance"
  type        = "SecureString"
  value       = aws_db_instance.below_the_valley.address
  tags = {
    environment = "production"
  }
}
resource "aws_ssm_parameter" "db_name" {
  name        = "db_name"
  description = "This is the name of the database within the RDS instance"
  type        = "SecureString"
  value       = aws_db_instance.below_the_valley.db_name
  tags = {
    environment = "production"
  }
}


#Cloudwatch Logs to watch database and EC2 for any failures and Alert me
resource "aws_sns_topic" "health_check_topic" {
  name = "ServiceHealthCheckTopic"
}
resource "aws_sns_topic_subscription" "email_subscription" {
  topic_arn = aws_sns_topic.health_check_topic.arn
  protocol  = "email"
  # Replace with your email address
  endpoint = var.sns_email
  #Remember you have to confirm your subscription for this to work
}
resource "aws_cloudwatch_metric_alarm" "rds-CPUUtilization" {
  alarm_name          = "rds-CPUUtilization"
  comparison_operator = "LessThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 30
  statistic           = "Minimum"
  threshold           = 1
  treat_missing_data = "breaching"
  
  dimensions = {
    DBInstanceIdentifier = aws_db_instance.below_the_valley.identifier
  }
  alarm_description = "The following ${local.terradbname} RDS is not running because a running server CPU utilization  doesn't go lower than one. Check to see what the problem is and if you cannont remedy it, replace it. Replace it in terraform by running -terraform apply -replace ${locals.terradbname} (If you have access to the terraform this is the remedy) "
  alarm_actions     = [aws_sns_topic.health_check_topic.arn]
}

#Use RDS Snapshots to restore RDS in case of failure

