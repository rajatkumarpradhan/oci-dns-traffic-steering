resource "oci_dns_zone" "app" {
  compartment_id = var.compartment_ocid
  name           = var.zone_name
  zone_type      = "PRIMARY"

  freeform_tags = {
    project = "oci-dns-traffic-steering"
  }
}

resource "oci_dns_steering_policy" "failover" {
  compartment_id          = var.compartment_ocid
  display_name            = "app-failover"
  template                = "FAILOVER"
  ttl                     = 30
  health_check_monitor_id = var.health_monitor_id

  answers {
    name  = "primary"
    rdata = var.primary_ip
    rtype = "A"
  }

  answers {
    name  = "secondary"
    rdata = var.secondary_ip
    rtype = "A"
  }

  rules {
    rule_type   = "FILTER"
    description = "drop answers explicitly disabled"

    cases {
      case_condition = "answer.isDisabled != true"

      answer_data {
        answer_condition = "answer.isDisabled != true"
        should_keep      = true
      }
    }
  }

  rules {
    rule_type   = "HEALTH"
    description = "drop answers the health check monitor reports unhealthy"
  }

  rules {
    rule_type   = "PRIORITY"
    description = "serve lowest-priority-value answer first"

    default_answer_data {
      answer_condition = "answer.name == 'primary'"
      should_keep      = true
      value            = 1
    }

    cases {
      case_condition = "answer.name == 'secondary'"

      answer_data {
        answer_condition = "answer.name == 'secondary'"
        should_keep      = true
        value            = 2
      }
    }
  }

  rules {
    rule_type     = "LIMIT"
    default_count = 1
  }

  freeform_tags = {
    project = "oci-dns-traffic-steering"
  }
}

resource "oci_dns_steering_policy_attachment" "app" {
  domain_name        = oci_dns_zone.app.name
  steering_policy_id = oci_dns_steering_policy.failover.id
  zone_id            = oci_dns_zone.app.id
}
