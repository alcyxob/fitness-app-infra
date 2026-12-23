# Hourly task that finishes account deletions (second pass, failed steps).
# Enable only after the backend version that understands this event is live.

resource "aws_cloudwatch_event_rule" "account_deletion" {
  count               = var.enable_account_deletion_task ? 1 : 0
  name                = "${var.app_name}-account-deletion-${var.environment}"
  description         = "Finish pending account deletions"
  schedule_expression = "rate(1 hour)"

  tags = { Name = "${var.app_name}-account-deletion-${var.environment}" }
}

resource "aws_cloudwatch_event_target" "account_deletion" {
  count = var.enable_account_deletion_task ? 1 : 0
  rule  = aws_cloudwatch_event_rule.account_deletion[0].name
  arn   = aws_lambda_function.api.arn
  input = jsonencode({ task = "finish-account-deletions" })

  depends_on = [aws_lambda_permission.account_deletion]
}

resource "aws_lambda_permission" "account_deletion" {
  count         = var.enable_account_deletion_task ? 1 : 0
  statement_id  = "AllowEventBridgeAccountDeletion"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.api.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.account_deletion[0].arn
}
