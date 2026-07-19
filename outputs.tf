output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the match rule — uni/tn-{tenant}/subj-{name}. This
    is the primary cross-module reference: pass it as match_rule_dn to a
    route-control-profile module that binds this match rule via a context.
  EOT
  value       = aci_match_rule.this.id
}

output "name" {
  description = "The match rule name (rtctrlSubjP.name)."
  value       = aci_match_rule.this.name
}

output "match_community_term_dns" {
  description = "Map of match_community_terms key => community-term DN (rtctrlMatchCommTerm) for every managed term."
  value       = { for k, r in aci_match_community_terms.this : k => r.id }
}

output "match_regex_community_term_dns" {
  description = "Map of match_regex_community_terms key => regex-community-term DN (rtctrlMatchCommRegexTerm) for every managed term."
  value       = { for k, r in aci_match_regex_community_terms.this : k => r.id }
}

output "match_route_destination_rule_dns" {
  description = "Map of match_route_destination_rules key => route-destination-rule DN (rtctrlMatchRtDest) for every managed rule."
  value       = { for k, r in aci_match_route_destination_rule.this : k => r.id }
}
