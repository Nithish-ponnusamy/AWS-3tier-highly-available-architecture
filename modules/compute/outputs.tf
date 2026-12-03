output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

output "alb_arn_suffix" {
  value = aws_lb.this.arn_suffix
}

output "tg_arn_suffix" {
  value = aws_lb_target_group.app.arn_suffix
}

output "app_url" {
  value = local.https ? "https://${var.domain_name}" : "http://${aws_lb.this.dns_name}"
}
