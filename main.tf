# ── Keystone: the match rule ─────────────────────────────────────────────────────
# The match rule (rtctrlSubjP) is a reusable route-map "subject profile" — a named
# bundle of BGP community, regex-community, and route-destination match criteria
# referenced by route-control profiles and contexts. Its id is the Distinguished
# Name uni/tn-{name}/subj-{name}. `name` is immutable — a change forces a new
# match rule. This is a classic (SDKv2) resource: the parent tenant is referenced
# through the resource's own tenant_dn attribute — there is no parent_dn on this
# resource in the current provider schema.
resource "aci_match_rule" "this" {
  tenant_dn = var.tenant_dn
  name      = var.match_rule.name

  annotation  = var.match_rule.annotation
  name_alias  = var.match_rule.name_alias
  description = var.match_rule.description
}

# ── Children: BGP community match terms ───────────────────────────────────────────
# One aci_match_community_terms (rtctrlMatchCommTerm) per entry, iterated with
# for_each over a keyed map so inserts/removals never churn the whole set. Each
# term is created under the match rule via match_rule_dn, and carries zero or more
# match_community_factors — a classic (SDKv2) repeatable nested block (nesting
# type "set"), rendered here with a dynamic block.
resource "aci_match_community_terms" "this" {
  for_each = var.match_community_terms

  match_rule_dn = aci_match_rule.this.id
  name          = each.value.name

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description

  dynamic "match_community_factors" {
    for_each = each.value.match_community_factors
    content {
      community   = match_community_factors.value.community
      scope       = match_community_factors.value.scope
      description = match_community_factors.value.description
    }
  }
}

# ── Children: BGP regex community match terms ─────────────────────────────────────
# One aci_match_regex_community_terms (rtctrlMatchCommRegexTerm) per entry. The
# object's DN is keyed by community_type (commrxtrm-{community_type}), not name,
# so the module keys the map on a stable natural key of the caller's choosing
# (conventionally the community_type value itself).
resource "aci_match_regex_community_terms" "this" {
  for_each = var.match_regex_community_terms

  match_rule_dn  = aci_match_rule.this.id
  community_type = each.value.community_type
  regex          = each.value.regex
  name           = each.value.name

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}

# ── Children: route-destination match rules ───────────────────────────────────────
# One aci_match_route_destination_rule (rtctrlMatchRtDest) per entry, keyed by the
# destination ip (the DN is dest-[{ip}]). `aggregate` is surfaced as bool for
# ergonomics and rendered to the provider's "yes"/"no" string.
resource "aci_match_route_destination_rule" "this" {
  for_each = var.match_route_destination_rules

  match_rule_dn     = aci_match_rule.this.id
  ip                = each.value.ip
  name              = each.value.name
  aggregate         = each.value.aggregate ? "yes" : "no"
  greater_than_mask = each.value.greater_than_mask
  less_than_mask    = each.value.less_than_mask

  annotation  = each.value.annotation
  name_alias  = each.value.name_alias
  description = each.value.description
}
