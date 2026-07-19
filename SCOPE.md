# SCOPE.md — terraform-aci-match-rule

## Design intent

This module manages a Cisco ACI **match rule** (`aci_match_rule`, class `rtctrlSubjP`, DN
`uni/tn-{name}/subj-{name}`) together with its three families of match criteria — BGP community terms,
BGP regex community terms, and route-destination rules — as one coherent unit. A match rule is a reusable
route-map "subject profile": on its own it is an empty named container, and its match criteria are
meaningless outside it, so this module keeps rule and criteria authored, versioned, and reviewed atomically.
The parent tenant, and any route-control profile or BGP peer-connectivity-profile context that references
this match rule, are owned by their own modules and consumed by reference.

## In scope

- `aci_match_rule.this` — the match rule (single keystone), including the metadata tail (`annotation`,
  `name_alias`, `description`).
- `aci_match_community_terms.this` — BGP community match terms under the rule, created with `for_each` over
  a typed `match_community_terms` map keyed by term name; each term carries zero or more
  `match_community_factors` (a repeatable nested block).
- `aci_match_regex_community_terms.this` — BGP regex community match terms under the rule, created with
  `for_each` over a typed `match_regex_community_terms` map keyed by a stable natural key (conventionally
  the `community_type` value, since the object's DN is keyed by `community_type`, not name).
- `aci_match_route_destination_rule.this` — route-destination match rules under the rule, created with
  `for_each` over a typed `match_route_destination_rules` map keyed by the destination `ip`.

## Out of scope / consumed by DN

- The parent tenant (`tenant_dn`) — owned by `terraform-aci-tenant`, consumed as the match rule's `tenant_dn`.
- Any route-control profile (`rtctrlProfile`) or BGP peer-connectivity-profile context that references this
  match rule — owned by its own module and consumes this module's `id` (DN) by reference.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `tenant_dn` | string (DN) | terraform-aci-tenant |
| `match_rule` | `object({...})` | caller (name + metadata tail) |
| `match_community_terms` | `map(object({...}))` | caller |
| `match_regex_community_terms` | `map(object({...}))` | caller |
| `match_route_destination_rules` | `map(object({...}))` | caller |

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with **tenant-networking** or **tenant-l3-protocol** write
  privilege, per local RBAC configuration) scoped to the tenant's security domain, to create/modify the
  match rule and its community/regex/route-destination match entries.
- **Read** on any route-control profile or BGP context that references this match rule, for callers
  composing it into a broader route-map policy.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) with the provider configured and authenticated by the caller (never in this
  module); in production, `insecure = false` with proper CA trust.
- The parent tenant exists so the match rule's `tenant_dn` resolves.
- No child match-criteria resource requires anything beyond the match rule itself to exist first — they are
  all created under this module's own keystone.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Match rule DN (`uni/tn-{name}/subj-{name}`) | route-control-profile / BGP context modules (as `match_rule_dn`) |
| `name` | Match rule name | composition / audit |
| `match_community_term_dns` | Map of `match_community_terms` key → community-term DN | audits / downstream reference |
| `match_regex_community_term_dns` | Map of `match_regex_community_terms` key → regex-community-term DN | audits / downstream reference |
| `match_route_destination_rule_dns` | Map of `match_route_destination_rules` key → route-destination-rule DN | audits / downstream reference |

## Provider gotchas

- `match_rule.name` is immutable (force-new) — a rename replaces the match rule and everything under its DN.
- `aci_match_rule` is a classic (SDKv2) resource in the current provider line: the parent tenant is wired
  through the resource's own `tenant_dn` attribute. Unlike migrated resources (e.g. `aci_bridge_domain`),
  there is **no** `parent_dn` attribute on this resource — `tenant_dn` is the current, non-deprecated way to
  set the parent.
- `aci_match_community_terms.match_community_factors` is a classic repeatable nested block (Terraform SDKv2
  "set" nesting), rendered here with a `dynamic` block rather than a typed list attribute.
- `aci_match_regex_community_terms` is keyed in ACI by `community_type` (DN suffix
  `commrxtrm-{community_type}`), not by `name` — at most one term per `community_type` value can exist under
  a given match rule. `community_type` accepts exactly `extended` or `regular` (confirmed against the live
  provider schema); any other value fails at apply.
- `aci_match_route_destination_rule.aggregate` renders as the literal strings `"yes"` / `"no"` (confirmed
  against the live provider schema) — this module surfaces it as `bool` and converts it in `main.tf`.
- `greater_than_mask` / `less_than_mask` are provider-typed as strings with no client-side enum check; this
  module additionally validates them as numeric strings in the 0-128 range at plan time, matching the
  documented prefix-length semantics.
- `validate_relation_dn` (provider default `true`) is not exercised by this module directly — none of its
  resources carry a `relation_to_*` reference — but it does apply to any downstream module that references
  this match rule's DN.

## Design decisions

- Per this module suite's composite convention, the keystone is `aci_match_rule.this` and each child
  resource family is a `for_each` map keyed by a stable natural key (term name, `community_type`, or
  destination `ip`) — never `count` — so inserting or removing one entry never churns the others.
- Per this suite's secure-by-default convention, the minimal call creates only the empty match rule with
  the `orchestrator:terraform` annotation preserved; no match criteria exist until explicitly added.
- Per this suite's type-is-the-contract convention, every closed enum (`match_community_factors[*].scope`,
  `match_regex_community_terms[*].community_type`) is validated at plan time against values captured from
  the live provider schema, and boolean-style knobs (`aggregate`) are surfaced as `bool` and rendered to the
  provider's string form.
- Per this suite's identity convention, the match rule `id` (its DN) is emitted first, followed by maps of
  each child family's DNs, for downstream wiring.
