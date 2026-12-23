resource "aws_budgets_budget" "monthly" {
  name         = "${var.app_name}-monthly-budget-${var.environment}"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_limit
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  # AWS requires at least one subscriber for a notification.
  dynamic "notification" {
    for_each = var.alert_email != "" ? [var.alert_email] : []
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = 80
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = [notification.value]
    }
  }
}
