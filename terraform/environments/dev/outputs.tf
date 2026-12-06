output "zone_id" {
  value = module.dns.zone_id
}

output "steering_policy_id" {
  value = module.dns.steering_policy_id
}

output "health_monitor_id" {
  value = module.health.monitor_id
}

output "alerts_topic_id" {
  value = module.monitoring.topic_id
}
