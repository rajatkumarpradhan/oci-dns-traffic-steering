output "topic_id" {
  value = oci_ons_notification_topic.alerts.id
}

output "test_surface" {
  value = {
    severity      = oci_monitoring_alarm.endpoint_unhealthy.severity
    namespace     = oci_monitoring_alarm.endpoint_unhealthy.namespace
    enabled       = oci_monitoring_alarm.endpoint_unhealthy.is_enabled
    dest_is_topic = oci_monitoring_alarm.endpoint_unhealthy.destinations[0] == oci_ons_notification_topic.alerts.id
  }
}
