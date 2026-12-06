mock_provider "oci" {}

variables {
  region           = "ap-mumbai-1"
  tenancy_ocid     = "ocid1.tenancy.oc1..tftest"
  compartment_ocid = "ocid1.compartment.oc1..tftest"
  alarm_email      = "tftest@example.com"
  zone_name        = "app.example.com"
  primary_ip       = "203.0.113.10"
  secondary_ip     = "203.0.113.20"
}

run "zone_is_primary" {
  command = plan
  assert {
    condition     = module.dns.test_surface.zone_type == "PRIMARY"
    error_message = "DNS zone must be a PRIMARY zone we control"
  }
}

run "failover_template_low_ttl" {
  command = plan
  assert {
    condition     = module.dns.test_surface.template == "FAILOVER"
    error_message = "steering policy must use the FAILOVER template"
  }
  assert {
    condition     = tonumber(module.dns.test_surface.ttl) <= 60
    error_message = "TTL must be 60 s or less so failover is felt quickly"
  }
}

run "two_a_answers" {
  command = plan
  assert {
    condition     = module.dns.test_surface.answer_names == ["primary", "secondary"]
    error_message = "policy must carry primary then secondary answers"
  }
  assert {
    condition     = module.dns.test_surface.answer_rtypes == ["A", "A"]
    error_message = "answers must be A records"
  }
}

run "policy_attached_to_zone" {
  command = plan
  assert {
    condition     = module.dns.test_surface.attached_domain == var.zone_name
    error_message = "steering policy must be attached to the zone's domain"
  }
}

run "monitor_https_fast" {
  command = plan
  assert {
    condition     = module.health.test_surface.protocol == "HTTPS" && tonumber(module.health.test_surface.interval) <= 60
    error_message = "health monitor must probe over HTTPS at least once a minute"
  }
  assert {
    condition     = module.health.test_surface.is_enabled && tonumber(module.health.test_surface.target_count) == 2
    error_message = "health monitor must be enabled against both endpoints"
  }
}

run "alarm_wired" {
  command = apply
  assert {
    condition     = module.monitoring.test_surface.severity == "CRITICAL" && module.monitoring.test_surface.namespace == "oci_healthchecks" && module.monitoring.test_surface.enabled
    error_message = "alarm must be CRITICAL on oci_healthchecks and enabled"
  }
  assert {
    condition     = module.monitoring.test_surface.dest_is_topic
    error_message = "alarm destination must be the ONS topic"
  }
}
