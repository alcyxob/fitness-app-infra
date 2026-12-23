# Outgoing email (password reset codes, account notices) through Amazon SES.
# Nothing here exists unless ses_domain is set. Sending also needs mail_provider = "ses".

locals {
  ses_enabled     = var.ses_domain != ""
  ses_dns_enabled = local.ses_enabled && var.ses_route53_zone_id != ""

  mail_from_address = "no-reply@${var.ses_domain}"
  mail_from         = "FitnGo <${local.mail_from_address}>"
}

resource "aws_sesv2_email_identity" "mail" {
  count          = local.ses_enabled ? 1 : 0
  email_identity = var.ses_domain

  dkim_signing_attributes {
    next_signing_key_length = "RSA_2048_BIT"
  }

  tags = { Name = "${var.app_name}-mail-${var.environment}" }
}

# Easy DKIM always returns three tokens. eu-west-1 uses the global DKIM domain;
# some newer regions have their own (see "DKIM domains" in the SES endpoint list).
resource "aws_route53_record" "ses_dkim" {
  count   = local.ses_dns_enabled ? 3 : 0
  zone_id = var.ses_route53_zone_id
  name    = "${aws_sesv2_email_identity.mail[0].dkim_signing_attributes[0].tokens[count.index]}._domainkey.${var.ses_domain}"
  type    = "CNAME"
  ttl     = 1800
  records = ["${aws_sesv2_email_identity.mail[0].dkim_signing_attributes[0].tokens[count.index]}.dkim.amazonses.com"]
}

resource "aws_route53_record" "ses_spf" {
  count   = local.ses_dns_enabled ? 1 : 0
  zone_id = var.ses_route53_zone_id
  name    = var.ses_domain
  type    = "TXT"
  ttl     = 1800
  records = ["v=spf1 include:amazonses.com ~all"]
}

# Monitoring only. DMARC passes through DKIM: without a custom MAIL FROM domain,
# SPF is checked against amazonses.com and does not align with this domain.
resource "aws_route53_record" "ses_dmarc" {
  count   = local.ses_dns_enabled ? 1 : 0
  zone_id = var.ses_route53_zone_id
  name    = "_dmarc.${var.ses_domain}"
  type    = "TXT"
  ttl     = 1800
  records = ["v=DMARC1; p=none;"]
}

resource "aws_iam_policy" "app_ses_send_policy" {
  count       = local.ses_enabled ? 1 : 0
  name        = "${var.app_name}-ses-send-policy-${var.environment}"
  description = "Allow the API to send email from its own address only"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "ses:SendEmail"
      Resource  = aws_sesv2_email_identity.mail[0].arn
      Condition = { StringEquals = { "ses:FromAddress" = local.mail_from_address } }
    }]
  })

  tags = { Name = "${var.app_name}-ses-send-policy-${var.environment}" }
}

resource "aws_iam_role_policy_attachment" "lambda_ses_attachment" {
  count      = local.ses_enabled ? 1 : 0
  role       = aws_iam_role.lambda_execution_role.name
  policy_arn = aws_iam_policy.app_ses_send_policy[0].arn
}
