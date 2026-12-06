output "monitor_id" {
  value = oci_health_checks_http_monitor.endpoints.id
}

output "test_surface" {
  value = {
    protocol     = oci_health_checks_http_monitor.endpoints.protocol
    interval     = oci_health_checks_http_monitor.endpoints.interval_in_seconds
    is_enabled   = oci_health_checks_http_monitor.endpoints.is_enabled
    target_count = length(oci_health_checks_http_monitor.endpoints.targets)
  }
}
