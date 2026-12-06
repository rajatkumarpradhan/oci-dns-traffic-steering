resource "oci_ons_notification_topic" "alerts" {
  compartment_id = var.compartment_ocid
  name           = "dns-steering-alerts"
}

resource "oci_ons_subscription" "email" {
  compartment_id = var.compartment_ocid
  topic_id       = oci_ons_notification_topic.alerts.id
  protocol       = "EMAIL"
  endpoint       = var.alarm_email
}

resource "oci_monitoring_alarm" "endpoint_unhealthy" {
  compartment_id        = var.compartment_ocid
  display_name          = "dns-steering-endpoint-unhealthy"
  destinations          = [oci_ons_notification_topic.alerts.id]
  is_enabled            = true
  metric_compartment_id = var.compartment_ocid
  namespace             = "oci_healthchecks"
  query                 = "isHealthy[1m]{resourceId = \"${var.health_monitor_id}\"}.groupingFunction().min() < 1"
  severity              = "CRITICAL"
  message_format        = "ONS_OPTIMIZED"

  freeform_tags = {
    project = "oci-dns-traffic-steering"
  }
}
