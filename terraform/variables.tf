variable "budget_alert_email" {
  type        = string
  description = "Add email address for budget alert"
  sensitive   = true
}

variable "ssh_public_key" {
  type        = string
  description = "Add public key"
}

variable "my_ip" {
  type        = string
  sensitive   = true
  description = "IP address for access to VM"
}