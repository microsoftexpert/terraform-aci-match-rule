variable "tenant_dn" {
  type        = string
  description = <<-EOT
    Distinguished Name (DN) of the parent tenant this match rule is created under
    (e.g. module.tenant.id, DN format uni/tn-{name}). Wired to the match rule's
    tenant_dn. Required — a match rule cannot exist outside a tenant.
  EOT

  validation {
    condition     = can(regex("^uni/tn-", var.tenant_dn))
    error_message = "tenant_dn must be a tenant DN of the form uni/tn-{name}."
  }
}

variable "match_rule" {
  description = <<-EOT
    The match rule to manage (resource aci_match_rule, class rtctrlSubjP,
    DN uni/tn-{name}/subj-{name}).

    A match rule is a route-map "subject profile" in the ACI policy model — a
    reusable set of BGP community, regex-community, and route-destination match
    criteria that route-control profiles and contexts reference to select or
    tag routes. The minimal call (only `name`) produces the safe object: the
    Terraform orchestrator annotation is preserved and no match criteria exist
    until child entries are added.

    object({
      name        = string                                     # REQUIRED. Match rule name; immutable — a change forces replacement. 1-64 chars.
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      description = optional(string, null)                     # Free-form description.
    })
  EOT

  type = object({
    name        = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  })

  validation {
    condition     = length(var.match_rule.name) >= 1 && length(var.match_rule.name) <= 64
    error_message = "match_rule.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.match_rule.name))
    error_message = "match_rule.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }
}

variable "match_community_terms" {
  description = <<-EOT
    BGP community match terms under this match rule (resource
    aci_match_community_terms, class rtctrlMatchCommTerm, DN
    uni/tn-{name}/subj-{name}/commtrm-{name}), as a map keyed by a stable natural
    key — the term name. Empty (the default) creates no community terms.

    Each term carries a set of `match_community_factors` — the individual BGP
    community values (and their match scope) the term matches on.

    map(object({
      name        = string                                     # REQUIRED (also the ACI object name). Use the map key.
      annotation  = optional(string, "orchestrator:terraform")
      name_alias  = optional(string, null)
      description = optional(string, null)
      match_community_factors = optional(list(object({
        community   = string                     # REQUIRED. BGP community value, e.g. "regular:as2-nn2:4:15".
        scope       = optional(string, "transitive") # transitive | non-transitive.
        description = optional(string, null)
      })), [])
    }))
  EOT

  type = map(object({
    name        = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    match_community_factors = optional(list(object({
      community   = string
      scope       = optional(string, "transitive")
      description = optional(string, null)
    })), [])
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, t in var.match_community_terms :
      length(t.name) >= 1 && length(t.name) <= 64 && can(regex("^[a-zA-Z0-9_.:-]+$", t.name))
    ])
    error_message = "Every match_community_terms[*].name must be 1-64 characters, matching ^[a-zA-Z0-9_.:-]+$ (ACI naming rules)."
  }

  validation {
    condition = alltrue([
      for k, t in var.match_community_terms : alltrue([
        for f in t.match_community_factors : contains(["transitive", "non-transitive"], f.scope)
      ])
    ])
    error_message = "Every match_community_terms[*].match_community_factors[*].scope must be one of: transitive, non-transitive."
  }

  validation {
    condition = alltrue([
      for k, t in var.match_community_terms : alltrue([
        for f in t.match_community_factors : length(f.community) > 0
      ])
    ])
    error_message = "Every match_community_terms[*].match_community_factors[*].community must be a non-empty BGP community value."
  }
}

variable "match_regex_community_terms" {
  description = <<-EOT
    BGP regex community match terms under this match rule (resource
    aci_match_regex_community_terms, class rtctrlMatchCommRegexTerm, DN
    uni/tn-{name}/subj-{name}/commrxtrm-{community_type}), as a map keyed by a
    stable natural key — conventionally the `community_type` value itself
    ("regular" or "extended"), since the DN is keyed by community_type rather
    than name. Empty (the default) creates no regex community terms.

    map(object({
      community_type = string                     # REQUIRED. extended | regular.
      regex           = optional(string, null)      # Regular expression matched against BGP community strings.
      name            = optional(string, null)      # Optional object name (the DN key is community_type, not name).
      annotation      = optional(string, "orchestrator:terraform")
      name_alias      = optional(string, null)
      description     = optional(string, null)
    }))
  EOT

  type = map(object({
    community_type = string
    regex          = optional(string, null)
    name           = optional(string, null)
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, t in var.match_regex_community_terms : contains(["extended", "regular"], t.community_type)
    ])
    error_message = "Every match_regex_community_terms[*].community_type must be one of: extended, regular."
  }
}

variable "match_route_destination_rules" {
  description = <<-EOT
    Route-destination match rules under this match rule (resource
    aci_match_route_destination_rule, class rtctrlMatchRtDest, DN
    uni/tn-{name}/subj-{name}/dest-[{ip}]), as a map keyed by a stable natural
    key — the destination `ip` (address/CIDR). Empty (the default) creates no
    route-destination rules.

    map(object({
      ip                = string                     # REQUIRED (also the map key). Destination prefix, e.g. "10.1.1.0/24".
      name              = optional(string, null)      # Optional object name.
      aggregate         = optional(bool, false)       # Match the aggregate (summary) route in addition to the exact prefix.
      greater_than_mask = optional(string, null)       # Minimum prefix length to match (0-128). null leaves the provider default.
      less_than_mask    = optional(string, null)       # Maximum prefix length to match (0-128). null leaves the provider default.
      annotation        = optional(string, "orchestrator:terraform")
      name_alias        = optional(string, null)
      description       = optional(string, null)
    }))
  EOT

  type = map(object({
    ip                = string
    name              = optional(string, null)
    aggregate         = optional(bool, false)
    greater_than_mask = optional(string, null)
    less_than_mask    = optional(string, null)
    annotation        = optional(string, "orchestrator:terraform")
    name_alias        = optional(string, null)
    description       = optional(string, null)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, r in var.match_route_destination_rules : length(r.ip) > 0
    ])
    error_message = "Every match_route_destination_rules[*].ip must be a non-empty destination prefix."
  }

  validation {
    condition = alltrue([
      for k, r in var.match_route_destination_rules :
      r.greater_than_mask == null || (can(tonumber(r.greater_than_mask)) && tonumber(r.greater_than_mask) >= 0 && tonumber(r.greater_than_mask) <= 128)
    ])
    error_message = "Every match_route_destination_rules[*].greater_than_mask must be null or a numeric string 0-128."
  }

  validation {
    condition = alltrue([
      for k, r in var.match_route_destination_rules :
      r.less_than_mask == null || (can(tonumber(r.less_than_mask)) && tonumber(r.less_than_mask) >= 0 && tonumber(r.less_than_mask) <= 128)
    ])
    error_message = "Every match_route_destination_rules[*].less_than_mask must be null or a numeric string 0-128."
  }
}
