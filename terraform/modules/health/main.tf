resource "oci_health_checks_http_monitor" "endpoints" {
  compartment_id      = var.compartment_ocid
  display_name        = "app-endpoints"
  protocol            = "HTTPS"
  interval_in_seconds = 30
  timeout_in_seconds  = 10
  is_enabled          = true
  method              = "GET"
  path                = "/healthz"
  port                = 443
  targets             = var.targets

  freeform_tags = {
    project = "oci-dns-traffic-steering"
  }
}
