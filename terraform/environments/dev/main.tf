module "health" {
  source           = "../../modules/health"
  compartment_ocid = var.compartment_ocid
  targets          = [var.primary_ip, var.secondary_ip]
}

module "dns" {
  source            = "../../modules/dns"
  compartment_ocid  = var.compartment_ocid
  zone_name         = var.zone_name
  primary_ip        = var.primary_ip
  secondary_ip      = var.secondary_ip
  health_monitor_id = module.health.monitor_id
}

module "monitoring" {
  source            = "../../modules/monitoring"
  compartment_ocid  = var.compartment_ocid
  alarm_email       = var.alarm_email
  health_monitor_id = module.health.monitor_id
}
