# Alerts channel for CloudWatch alarms (EC2, disk, memory, backups) in our region.
# Uptime is checked externally by UptimeRobot (us-east-1 is blocked by the org SCP).
resource "aws_sns_topic" "alerts" {
  name = "dct-alerts"
}

resource "aws_sns_topic_subscription" "alerts_email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.budget_alert_email
}

resource "aws_cloudwatch_metric_alarm" "vm_system_check" {
  alarm_name          = "dct-vm-system-check-failed"
  alarm_description   = "AWS host problem under the VM: auto-recover to healthy hardware"
  namespace           = "AWS/EC2"
  metric_name         = "StatusCheckFailed_System"
  dimensions          = { InstanceId = aws_instance.vm_dct.id }
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 2
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = 1

  alarm_actions = ["arn:aws:automate:eu-north-1:ec2:recover", aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

# The OS itself is unresponsive (hung kernel, out of memory...): reboot it
resource "aws_cloudwatch_metric_alarm" "vm_instance_check" {
  alarm_name          = "dct-vm-instance-check-failed"
  alarm_description   = "VM OS is unresponsive: reboot"
  namespace           = "AWS/EC2"
  metric_name         = "StatusCheckFailed_Instance"
  dimensions          = { InstanceId = aws_instance.vm_dct.id }
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 3
  comparison_operator = "GreaterThanOrEqualToThreshold"
  threshold           = 1

  alarm_actions = ["arn:aws:automate:eu-north-1:ec2:reboot", aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_metric_alarm" "vm_memory_high" {
  alarm_name          = "dct-vm-memory-high"
  alarm_description   = "VM memory > 90% for 10 min: risk of OOM kills (consider t3.small)"
  namespace           = "DCT/VM"
  metric_name         = "mem_used_percent"
  dimensions          = { InstanceId = aws_instance.vm_dct.id }
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  comparison_operator = "GreaterThanThreshold"
  threshold           = 90

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

resource "aws_cloudwatch_metric_alarm" "vm_disk_high" {
  alarm_name        = "dct-vm-disk-high"
  alarm_description = "Root disk > 85%: prune docker images / check logs"
  namespace         = "DCT/VM"
  metric_name       = "disk_used_percent"
  dimensions = {
    InstanceId = aws_instance.vm_dct.id
    path       = "/"
    fstype     = "ext4"
  }
  statistic           = "Maximum"
  period              = 300
  evaluation_periods  = 1
  comparison_operator = "GreaterThanThreshold"
  threshold           = 85

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

# No successful DB backup (daily cron or pre-migrate) in the last 26 hours.
# backup.sh publishes BackupSucceeded=1 after each S3 upload; silence means failure.
resource "aws_cloudwatch_metric_alarm" "backup_stale" {
  alarm_name          = "dct-backup-stale"
  alarm_description   = "No successful database backup in the last 26 hours"
  namespace           = "DCT/Backup"
  metric_name         = "BackupSucceeded"
  statistic           = "Sum"
  period              = 3600
  evaluation_periods  = 26
  datapoints_to_alarm = 26
  comparison_operator = "LessThanThreshold"
  threshold           = 1
  treat_missing_data  = "breaching"
  alarm_actions       = [aws_sns_topic.alerts.arn]
  ok_actions          = [aws_sns_topic.alerts.arn]
}