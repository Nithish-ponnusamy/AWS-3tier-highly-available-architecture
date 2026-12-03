variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "name" {
  description = "Name prefix for all resources"
  type        = string
  default     = "three-tier"
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "instance_type" {
  description = "EC2 instance type for the app servers"
  type        = string
  default     = "t3.micro"
}

variable "asg_min" {
  type    = number
  default = 2
}

variable "asg_max" {
  type    = number
  default = 4
}

variable "asg_desired" {
  type    = number
  default = 2
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "db_multi_az" {
  description = "Turn on for a standby database in the second AZ (costs about double)"
  type        = bool
  default     = false
}

variable "db_backup_retention" {
  description = "Days to keep automated backups"
  type        = number
  default     = 7
}

variable "hosted_zone_name" {
  description = "Existing Route 53 hosted zone, e.g. technithi.me. Leave empty for HTTP only."
  type        = string
  default     = ""
}

variable "domain_name" {
  description = "Full app domain, e.g. app.technithi.me. Leave empty for HTTP only."
  type        = string
  default     = ""
}

variable "alert_email" {
  description = "Email address that receives CloudWatch alarm notifications"
  type        = string
}
