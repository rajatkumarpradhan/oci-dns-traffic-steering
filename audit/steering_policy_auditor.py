"""DNS steering policy auditor (dependency-free).

Checks a steering policy configuration document (JSON) against failover
guardrails: FAILOVER template, at least two answers with unique names and
valid rtypes, contiguous answer priorities starting at 1, a low TTL, and an
attached health-check monitor. Runs offline; input shape:

  {"template": "FAILOVER", "ttl": 30,
   "health_check_monitor_id": "ocid1.healthchecksmonitor.oc1..example",
   "answers": [{"name": "primary", "rtype": "A", "rdata": "203.0.113.10",
                "priority": 1},
               {"name": "secondary", "rtype": "A", "rdata": "203.0.113.20",
                "priority": 2}]}

NOTE: this tool does not call OCI. The bundled sample is simulated,
hand-written data, clearly labeled.
"""

import json
import re
import sys

IPV4_RE = re.compile(r"^(\d{1,3}\.){3}\d{1,3}$")
VALID_RTYPE = ("A", "AAAA", "CNAME")
VALID_TEMPLATE = ("FAILOVER", "LOAD_BALANCE", "GEOLOCATION", "ASN", "IP_PREFIX")
MAX_TTL = 300


def validate_top(policy):
    """Return problems with the top-level fields."""
    problems = []
    template = policy.get("template")
    if template not in VALID_TEMPLATE:
        problems.append("template must be one of %s" % (VALID_TEMPLATE,))
    if template != "FAILOVER":
        problems.append("guardrail: template must be FAILOVER for this stack")
    ttl = policy.get("ttl")
    if isinstance(ttl, bool) or not isinstance(ttl, (int, float)) or ttl < 1:
        problems.append("ttl must be a positive number of seconds")
    elif ttl > MAX_TTL:
        problems.append("ttl must be %d s or less so failover is felt quickly" % MAX_TTL)
    monitor = policy.get("health_check_monitor_id")
    if not isinstance(monitor, str) or not monitor.strip():
        problems.append("a health_check_monitor_id must be attached")
    return problems


def validate_answers(answers):
    """Return problems with the answers list."""
    if not isinstance(answers, list):
        return ["answers must be a JSON array"]
    problems = []
    if len(answers) < 2:
        problems.append("failover needs at least two answers")
        return problems
    names = []
    priorities = []
    for i, ans in enumerate(answers):
        if not isinstance(ans, dict):
            problems.append("answer %d must be a JSON object" % i)
            continue
        name = ans.get("name")
        if not isinstance(name, str) or not name.strip():
            problems.append("answer %d must have a name" % i)
        else:
            names.append(name)
        rtype = ans.get("rtype")
        if rtype not in VALID_RTYPE:
            problems.append("answer %r rtype must be one of %s" % (name, VALID_RTYPE))
        rdata = ans.get("rdata")
        if not isinstance(rdata, str) or not rdata.strip():
            problems.append("answer %r must have rdata" % (name,))
        elif rtype == "A" and not IPV4_RE.match(rdata):
            problems.append("answer %r rdata must be an IPv4 address for rtype A" % (name,))
        prio = ans.get("priority")
        if isinstance(prio, bool) or not isinstance(prio, int) or prio < 1:
            problems.append("answer %r priority must be a positive integer" % (name,))
        else:
            priorities.append(prio)
    if len(names) != len(set(names)):
        problems.append("answer names must be unique")
    if sorted(priorities) != list(range(1, len(priorities) + 1)):
        problems.append("priorities must be contiguous starting at 1 (got %s)" % sorted(priorities))
    return problems


def audit_policy(policy):
    """Audit a parsed policy document and return a list of findings."""
    findings = []
    findings.extend(validate_top(policy))
    findings.extend(validate_answers(policy.get("answers", [])))
    return findings


def handle(raw):
    """Entry point: raw JSON policy -> result dict."""
    try:
        policy = json.loads(raw)
    except (TypeError, ValueError):
        return {"ok": False, "error": "invalid JSON"}
    if not isinstance(policy, dict):
        return {"ok": False, "error": "policy must be a JSON object"}
    findings = audit_policy(policy)
    return {
        "ok": True,
        "verdict": "pass" if not findings else "fail",
        "findings": findings,
    }


if __name__ == "__main__":
    data = sys.stdin.read()
    print(json.dumps(handle(data), indent=2, sort_keys=True))
