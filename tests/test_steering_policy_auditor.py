import json
import unittest

from audit import steering_policy_auditor as auditor

GOOD = {
    "template": "FAILOVER",
    "ttl": 30,
    "health_check_monitor_id": "ocid1.healthchecksmonitor.oc1..simulated",
    "answers": [
        {"name": "primary", "rtype": "A", "rdata": "203.0.113.10", "priority": 1},
        {"name": "secondary", "rtype": "A", "rdata": "203.0.113.20", "priority": 2},
    ],
}


def good():
    return json.loads(json.dumps(GOOD))


class TestHandle(unittest.TestCase):
    def test_invalid_json(self):
        self.assertEqual(auditor.handle("{nope")["error"], "invalid JSON")

    def test_non_object(self):
        self.assertEqual(auditor.handle("[1,2]")["error"], "policy must be a JSON object")

    def test_good_passes(self):
        out = auditor.handle(json.dumps(GOOD))
        self.assertTrue(out["ok"])
        self.assertEqual(out["verdict"], "pass")
        self.assertEqual(out["findings"], [])


class TestTopLevel(unittest.TestCase):
    def test_bad_template(self):
        p = good()
        p["template"] = "ROUND_ROBIN"
        self.assertTrue(any("template must be one of" in f for f in auditor.audit_policy(p)))

    def test_non_failover_guardrail(self):
        p = good()
        p["template"] = "LOAD_BALANCE"
        self.assertTrue(any("must be FAILOVER" in f for f in auditor.audit_policy(p)))

    def test_ttl_too_high(self):
        p = good()
        p["ttl"] = 3600
        self.assertTrue(any("ttl must be 300" in f for f in auditor.audit_policy(p)))

    def test_ttl_zero(self):
        p = good()
        p["ttl"] = 0
        self.assertTrue(any("positive number" in f for f in auditor.audit_policy(p)))

    def test_missing_monitor(self):
        p = good()
        del p["health_check_monitor_id"]
        self.assertTrue(any("health_check_monitor_id" in f for f in auditor.audit_policy(p)))


class TestAnswers(unittest.TestCase):
    def test_single_answer(self):
        p = good()
        p["answers"] = p["answers"][:1]
        self.assertTrue(any("at least two answers" in f for f in auditor.audit_policy(p)))

    def test_duplicate_names(self):
        p = good()
        p["answers"][1]["name"] = "primary"
        self.assertTrue(any("unique" in f for f in auditor.audit_policy(p)))

    def test_bad_rtype(self):
        p = good()
        p["answers"][0]["rtype"] = "TXT"
        self.assertTrue(any("rtype must be one of" in f for f in auditor.audit_policy(p)))

    def test_bad_ipv4(self):
        p = good()
        p["answers"][0]["rdata"] = "not-an-ip"
        self.assertTrue(any("IPv4" in f for f in auditor.audit_policy(p)))

    def test_priority_gap(self):
        p = good()
        p["answers"][1]["priority"] = 5
        self.assertTrue(any("contiguous" in f for f in auditor.audit_policy(p)))

    def test_non_dict_answer(self):
        p = good()
        p["answers"][0] = "primary"
        self.assertTrue(any("must be a JSON object" in f for f in auditor.audit_policy(p)))

    def test_answers_not_list(self):
        p = good()
        p["answers"] = {"name": "primary"}
        self.assertIn("answers must be a JSON array", auditor.audit_policy(p))


if __name__ == "__main__":
    unittest.main()
