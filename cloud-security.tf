locals {
    alb_block_ip_ranges = []
    custom_rule_base_priority = 11
    managed_rule_base_priority = 101

    cc_via_block_proxy_rules = [
        "http/1.1 sophos.http.proxy:3128",
        "forward.http.proxy:3128",
        "mikrotik httpproxy"
    ]
    cc_via_block_squid_rules = [
        "1.1 proxy.server (squid",
        "1.1 scaleway001 (squid",
        "1.1 ngwebfilter (squid"
    ]
}

resource "google_compute_security_policy" "gcp_cdn" {
  count = try(var.infra_config.common.gcp_cdn, null) == null ? 1 : 0
  project = var.infra_config["project_id"]
  name = try(var.infra_config.common.gcp_cdn, "common-acl")
  type = "CLOUD_ARMOR"

  adaptive_protection_config {
    layer_7_ddos_defense_config {
      enable = true
    }
  }
  dynamic rule {
    for_each = chunklist(local.alb_block_ip_ranges, 10)
    content {
      priority = rule.key
      action   = "deny(403)"
      match {
        versioned_expr = "SRC_IPS_V1"
        config {
          src_ip_ranges = rule.value
        }
      }
      description = "ip-block-origin-v2rule-${rule.key}"
    }
  }

  #Throttling Rule Potential
  rule {
    action      = "throttle"
    description = "rate limiting rule"
    preview     = "false"
    priority    = local.custom_rule_base_priority + 1
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = [
          "*",
        ]
      }
    }
    rate_limit_options {
      conform_action = "allow"
      enforce_on_key = "IP"
      exceed_action  = "deny(429)"
      rate_limit_threshold {
        count        = 1000
        interval_sec = 60
      }
    }
  }

  #Banning Rule Potential
  rule {
    action      = "rate_based_ban"
    description = "rate based banning rule"
    match {
      config {
        src_ip_ranges = ["*"]
      }
      versioned_expr = "SRC_IPS_V1"
    }
    preview  = false
    priority = local.custom_rule_base_priority + 2
    rate_limit_options {
      ban_duration_sec = 3600
      conform_action   = "allow"
      enforce_on_key   = "ALL"
      exceed_action    = "deny(429)"
      rate_limit_threshold {
        count        = 1200
        interval_sec = 60
      }
    }
  }


  rule {
    priority = local.managed_rule_base_priority
    action   = "deny(403)"
    match {
      expr {
        expression = join(" || ", formatlist("request.headers['via'].lower().contains('%s')", local.cc_via_block_proxy_rules))
      }
    }
    description = "cc-via-block-proxy-rule"
  }

  rule {
    priority = local.managed_rule_base_priority + 1
    action   = "deny(403)"
    match {
      expr {
        expression = join(" || ", formatlist("request.headers['via'].lower().contains('%s')", local.cc_via_block_squid_rules))
      }
    }
    description = "cc-via-block-sqid-rule"
  }

  rule {
    priority = local.managed_rule_base_priority + 2
    action   = "deny(403)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('java-v33-stable', {'sensitivity': 3})"
      }
    }
    description = "java-rule"
  }

  rule {
    priority = local.managed_rule_base_priority + 3
    action   = "deny(403)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('xss-v33-stable', {'sensitivity': 1})"
      }
    }
    description = "xss-rule"
  }

  rule {
    priority = local.managed_rule_base_priority + 4
    action   = "deny(403)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('sqli-v33-stable', {'sensitivity': 1})"
      }
    }
    description = "sql-rule"
  }

  rule {
    priority = local.managed_rule_base_priority + 5
    action   = "deny(403)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('lfi-v33-stable', {'sensitivity': 1})"
      }
    }
    description = "defends against local file inclusion attacks"
  }

  rule {
    priority = local.managed_rule_base_priority + 6
    action   = "deny(403)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('rfi-v33-stable', {'sensitivity': 2})"
      }
    }
    description = "defends against remote file inclusion attacks"
  }

  rule {
    priority = local.managed_rule_base_priority + 7
    action   = "deny(403)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('rce-v33-stable', {'sensitivity': 1})"
      }
    }
    description = "defends against remote code execution attacks"
  }

  rule {
    priority = local.managed_rule_base_priority + 8
    action   = "deny(403)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('methodenforcement-v33-stable', {'sensitivity': 1})"
      }
    }
    description = "method enforcement"
  }

  rule {
    priority = local.managed_rule_base_priority + 9
    action   = "deny(403)"
    match {
      expr {
        expression = " 	evaluatePreconfiguredWaf('scannerdetection-v33-stable', {'sensitivity': 2})"
      }
    }
    description = "scanner detection"
  }

  rule {
    priority = local.managed_rule_base_priority + 10
    action   = "deny(403)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('protocolattack-v33-stable', {'sensitivity': 3})"
      }
    }
    description = "protocol attack"
  }

  rule {
    priority = local.managed_rule_base_priority + 11
    action   = "deny(403)"
    match {
      expr {
        expression = "evaluatePreconfiguredWaf('sessionfixation-v33-stable', {'sensitivity': 1})"
      }
    }
    description = "session fixation"
  }

  rule {
    action   = "allow"
    priority = "2147483647"
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
    description = "default rule"
  }
}