# SNS Topic for Pipeline Notifications
resource "aws_sns_topic" "pipeline_notifications" {
  name = "${var.project_name}-pipeline-notifications"

  tags = {
    Name = "${var.project_name}-pipeline-notifications"
  }
}

# Email subscriptions (if provided)
resource "aws_sns_topic_subscription" "email_subscriptions" {
  count     = length(var.sns_notification_emails)
  topic_arn = aws_sns_topic.pipeline_notifications.arn
  protocol  = "email"
  endpoint  = var.sns_notification_emails[count.index]
}

