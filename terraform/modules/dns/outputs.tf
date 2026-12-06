output "zone_id" {
  value = oci_dns_zone.app.id
}

output "steering_policy_id" {
  value = oci_dns_steering_policy.failover.id
}

output "test_surface" {
  value = {
    zone_type       = oci_dns_zone.app.zone_type
    template        = oci_dns_steering_policy.failover.template
    ttl             = oci_dns_steering_policy.failover.ttl
    answer_names    = [for a in oci_dns_steering_policy.failover.answers : a.name]
    answer_rtypes   = [for a in oci_dns_steering_policy.failover.answers : a.rtype]
    attached_domain = oci_dns_steering_policy_attachment.app.domain_name
  }
}
