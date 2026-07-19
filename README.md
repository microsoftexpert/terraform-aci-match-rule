# 💙 Cisco ACI **Match Rule** Terraform Module

> Manage a Cisco ACI **match rule** — a reusable route-map subject profile (class `rtctrlSubjP`, DN `uni/tn-{name}/subj-{name}`) bundling BGP community, regex-community, and route-destination match criteria — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-4-2E7D32)

## 🧩 Overview

This module manages a match rule and its match-criteria children as one coherent, secure-by-default unit:

- 🧭 **The match rule** (`aci_match_rule.this`) — the route-map subject profile, addressed by the Distinguished Name `uni/tn-{name}/subj-{name}`, under a tenant.
- 🏘️ **BGP community terms** (`aci_match_community_terms.this`) — named sets of BGP community values (and their match scope) the rule matches on, each a `for_each` child keyed by term name.
- 🔤 **BGP regex community terms** (`aci_match_regex_community_terms.this`) — a regular expression matched against BGP community strings, one per `community_type` (`regular` or `extended`).
- 🎯 **Route-destination rules** (`aci_match_route_destination_rule.this`) — prefix-based match criteria keyed by destination `ip`, with optional aggregate/mask-range matching.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform`), `name_alias`, and `description` on the keystone and every child.

> 💡 **Why it matters:** match rules are the reusable building blocks route-control profiles and BGP peer contexts reference to select, filter, or tag routes. Authoring the rule and its match criteria in one module keeps a route-map's intent auditable as a single, atomic unit instead of scattered across separate applies.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  tenant["terraform-aci-tenant"]:::sib
  mr["terraform-aci-match-rule (this module)"]:::this
  cls["aci_match_rule - class rtctrlSubjP - DN uni/tn-{name}/subj-{name}"]:::keystone
  rcp["terraform-aci-route-control-profile"]:::sib
  bgp["BGP peer-connectivity-profile context"]:::sib

  apic -->|"provider configured by caller"| mr
  tenant -->|"tenant_dn"| mr
  mr -->|"manages"| cls
  mr -->|"match_rule_dn"| rcp
  mr -->|"match_rule_dn"| bgp

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

The match rule sits under a tenant and is referenced, by DN, from route-control profiles and BGP contexts
that need to select or tag routes using its match criteria. It takes the tenant's DN as `tenant_dn` and
emits its own `id` (DN) for downstream consumers.

## 🧬 What this module builds

```mermaid
graph TD
  tdn["tenant_dn (parent tenant DN)"]:::in
  mr["match_rule.name / metadata tail"]:::in
  cts["match_community_terms (map, for_each)"]:::in
  rct["match_regex_community_terms (map, for_each)"]:::in
  rdr["match_route_destination_rules (map, for_each)"]:::in

  this["aci_match_rule.this (keystone, rtctrlSubjP)"]:::this
  ct["aci_match_community_terms.this[*] (rtctrlMatchCommTerm)"]:::child
  rc["aci_match_regex_community_terms.this[*] (rtctrlMatchCommRegexTerm)"]:::child
  rd["aci_match_route_destination_rule.this[*] (rtctrlMatchRtDest)"]:::child

  oid["output: id (DN uni/tn-{name}/subj-{name})"]:::out
  octdns["output: match_community_term_dns"]:::out
  orcdns["output: match_regex_community_term_dns"]:::out
  orddns["output: match_route_destination_rule_dns"]:::out

  tdn --> this
  mr --> this
  this --> cts
  this --> rct
  this --> rdr
  cts --> ct
  rct --> rc
  rdr --> rd
  this --> oid
  ct --> octdns
  rc --> orcdns
  rd --> orddns

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef child fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_match_rule` | `this` | 1 (keystone) | The match rule / route-map subject profile (`rtctrlSubjP`). |
| `aci_match_community_terms` | `this` | `for_each` (0..n) | BGP community match terms (`rtctrlMatchCommTerm`). |
| `aci_match_regex_community_terms` | `this` | `for_each` (0..n) | BGP regex community match terms (`rtctrlMatchCommRegexTerm`). |
| `aci_match_route_destination_rule` | `this` | `for_each` (0..n) | Route-destination match rules (`rtctrlMatchRtDest`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | Tenant-scoped — requires a `tenant_dn` (parent tenant DN). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`match_rule.name` is immutable.** Changing it forces replacement — a new match rule, and every match-criteria child under it goes with it.
- ℹ️ **All four resources are classic (SDKv2) shapes** in this provider line — there are no typed `relation_to_*` attributes here, and the parent is wired through the resource's own `tenant_dn` / `match_rule_dn` attribute rather than a migrated `parent_dn`.
- ⚠️ **`aci_match_rule` uses `tenant_dn`, not `parent_dn`.** Unlike migrated resources (e.g. `aci_bridge_domain`), this resource's current schema exposes no `parent_dn` attribute at all — `tenant_dn` is the correct, non-deprecated way to set the parent tenant.
- ℹ️ **`match_community_factors` is a repeatable nested block** (SDKv2 "set" nesting), not a typed list attribute — this module renders it with a `dynamic` block.
- ⚠️ **`aci_match_regex_community_terms` is keyed by `community_type`, not `name`.** Its DN is `commrxtrm-{community_type}`, so at most one term per `community_type` (`regular` or `extended`) can exist under a given match rule.
- ⚠️ **`aci_match_route_destination_rule.aggregate` is a `"yes"`/`"no"` string** (confirmed against the live provider schema) — this module surfaces it as `bool` and renders it in `main.tf`.
- ℹ️ **`greater_than_mask` / `less_than_mask` carry no client-side enum check.** This module adds its own plan-time numeric-range (0-128) validation matching the documented prefix-length semantics.

## 🔑 Required APIC Roles & Privileges

- Role `tenant-admin` (or a custom role with tenant-networking / tenant-l3-protocol **write** privilege) scoped to the tenant's security domain, to create/modify the match rule and its match criteria.
- **Read** on any route-control profile or BGP context that consumes this match rule's DN.

## Cisco ACI Prerequisites

- A reachable APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, configured and authenticated by the caller (never in this module).
- In production, the provider set with `insecure = false` and proper CA trust.
- The parent tenant exists so `tenant_dn` resolves.

## 📁 Module Structure

```
terraform-aci-match-rule/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # tenant_dn + match_rule + the three child maps — deeply typed, secure defaults
├── main.tf          # aci_match_rule.this (keystone) + three for_each match-criteria child resources
├── outputs.tf       # id (the DN) first, then name and child DN maps
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }
}

output "match_rule_dn" {
  value = module.match_rule.id # pass this as match_rule_dn to a route-control-profile module
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `tenant_dn` | `string` (DN) | `terraform-aci-tenant` |
| `match_rule` | `object({...})` | caller (name + metadata tail) |
| `match_community_terms` | `map(object({...}))` | caller |
| `match_regex_community_terms` | `map(object({...}))` | caller |
| `match_route_destination_rules` | `map(object({...}))` | caller |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Match rule DN (`uni/tn-{name}/subj-{name}`) — primary reference | route-control-profile / BGP context modules (as `match_rule_dn`) |
| `name` | Match rule name | composition / audit |
| `match_community_term_dns` | Map of community-term key → DN | audits / downstream reference |
| `match_regex_community_term_dns` | Map of regex-community-term key → DN | audits / downstream reference |
| `match_route_destination_rule_dns` | Map of route-destination-rule key → DN | audits / downstream reference |

## 📚 Example Library

<details><summary><strong>1 · Minimal — an empty match rule with secure defaults</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }
}
```

> 💡 The minimal call creates only the match rule — no match criteria. `annotation` is preserved as `orchestrator:terraform`, so the object is identifiable as Terraform-managed in APIC.
</details>

<details><summary><strong>2 · Description and GUI alias</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  match_rule = {
    name        = "prod-routes"
    name_alias  = "Production Route Match"
    description = "Match criteria for production route redistribution"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>3 · A single BGP community term (default scope)</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }

  match_community_terms = {
    "customer-routes" = {
      name = "customer-routes"
      match_community_factors = [
        { community = "regular:as2-nn2:4:15" }
      ]
    }
  }
}
```

> 💡 `scope` defaults to `transitive` when omitted — the Cisco-recommended default for community propagation across AS boundaries.
</details>

<details><summary><strong>4 · A community term with multiple factors and a non-transitive scope</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }

  match_community_terms = {
    "partner-routes" = {
      name = "partner-routes"
      match_community_factors = [
        { community = "regular:as2-nn2:4:15", scope = "non-transitive" },
        { community = "regular:as2-nn2:4:16", description = "secondary partner AS" },
      ]
    }
  }
}
```

> ⚠️ `scope` must be exactly `transitive` or `non-transitive` (confirmed against the live provider schema) — any other value fails at plan time via the module's `validation` block.
</details>

<details><summary><strong>5 · Several independently keyed community terms</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }

  match_community_terms = {
    "customer-routes" = {
      name                     = "customer-routes"
      match_community_factors = [{ community = "regular:as2-nn2:4:15" }]
    }
    "partner-routes" = {
      name                     = "partner-routes"
      match_community_factors = [{ community = "regular:as2-nn2:4:20" }]
    }
  }
}
```

> 💡 Each map key becomes one `aci_match_community_terms` resource, addressed independently — adding or removing a term never disturbs the others.
</details>

<details><summary><strong>6 · A regex community term (regular type)</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }

  match_regex_community_terms = {
    "regular" = {
      community_type = "regular"
      regex          = "^65[0-9]{3}:[0-9]+$"
    }
  }
}
```

> ℹ️ The map key here matches `community_type` by convention — the ACI object's DN (`commrxtrm-{community_type}`) is keyed by `community_type`, not by name, so at most one term per type can exist.
</details>

<details><summary><strong>7 · Both regex community types (regular and extended)</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }

  match_regex_community_terms = {
    "regular"  = { community_type = "regular", regex = "^65[0-9]{3}:.*$" }
    "extended" = { community_type = "extended", regex = "^rt:65[0-9]{3}:.*$" }
  }
}
```

> ⚠️ `community_type` must be exactly `extended` or `regular` (confirmed against the live provider schema); any other value fails at plan time.
</details>

<details><summary><strong>8 · A single route-destination match (exact prefix)</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }

  match_route_destination_rules = {
    "10.1.1.0/24" = { ip = "10.1.1.0/24" }
  }
}
```

> 💡 The map key is the destination prefix by convention, matching the resource's own DN key.
</details>

<details><summary><strong>9 · A route-destination match with an aggregate range</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }

  match_route_destination_rules = {
    "10.0.0.0/8" = {
      ip                = "10.0.0.0/8"
      aggregate         = true
      greater_than_mask = "16"
      less_than_mask    = "24"
    }
  }
}
```

> ℹ️ `aggregate = true` matches the aggregate route in addition to the exact prefix; `greater_than_mask` / `less_than_mask` narrow the matched prefix-length range (validated 0-128 at plan time).
</details>

<details><summary><strong>10 · Multiple route-destination rules</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }

  match_route_destination_rules = {
    "10.1.1.0/24" = { ip = "10.1.1.0/24" }
    "10.2.2.0/24" = { ip = "10.2.2.0/24" }
    "172.16.0.0/16" = {
      ip        = "172.16.0.0/16"
      aggregate = true
    }
  }
}
```

</details>

<details><summary><strong>11 · A fully-populated match rule (all three criteria families)</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  match_rule = {
    name        = "prod-routes"
    description = "Combined match criteria for production route redistribution"
  }

  match_community_terms = {
    "customer-routes" = {
      name                     = "customer-routes"
      match_community_factors = [{ community = "regular:as2-nn2:4:15" }]
    }
  }

  match_regex_community_terms = {
    "regular" = { community_type = "regular", regex = "^65[0-9]{3}:.*$" }
  }

  match_route_destination_rules = {
    "10.1.1.0/24" = { ip = "10.1.1.0/24" }
  }
}
```

</details>

<details><summary><strong>12 · A custom annotation marker</strong></summary>

```hcl
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn = module.tenant.id
  match_rule = {
    name       = "prod-routes"
    annotation = "orchestrator:terraform:network-platform"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that marker.
</details>

<details><summary><strong>13 · Reading outputs for downstream wiring</strong></summary>

```hcl
module "match_rule" {
  source     = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"
  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes" }

  match_community_terms = {
    "customer-routes" = {
      name                     = "customer-routes"
      match_community_factors = [{ community = "regular:as2-nn2:4:15" }]
    }
  }
}

output "match_rule_dn"        { value = module.match_rule.id }
output "community_term_dns"   { value = module.match_rule.match_community_term_dns }
```

</details>

<details><summary><strong>14 · Many match rules from one definition (caller-side for_each)</strong></summary>

```hcl
locals {
  match_rules = {
    "prod-routes"    = { name = "prod-routes", description = "Production route match" }
    "nonprod-routes" = { name = "nonprod-routes", description = "Non-production route match" }
  }
}

module "match_rules" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"
  for_each = local.match_rules

  tenant_dn  = module.tenant.id
  match_rule = each.value
}

output "match_rule_dns" {
  value = { for k, m in module.match_rules : k => m.id }
}
```

> 💡 Instantiate the module with `for_each` to manage a fleet of match rules from a single, auditable map.
</details>

<details><summary><strong>15 · 🏗️ End-to-end composition — tenant → match rule → route-control profile</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) The keystone tenant — the root everything nests under.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

# 2) A match rule in the tenant, with community and route-destination criteria.
module "match_rule" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-match-rule.git?ref=v1.0.0"

  tenant_dn  = module.tenant.id
  match_rule = { name = "prod-routes", description = "Production route redistribution match" }

  match_community_terms = {
    "customer-routes" = {
      name                     = "customer-routes"
      match_community_factors = [{ community = "regular:as2-nn2:4:15", scope = "transitive" }]
    }
  }

  match_regex_community_terms = {
    "regular" = { community_type = "regular", regex = "^65[0-9]{3}:.*$" }
  }

  match_route_destination_rules = {
    "10.0.0.0/8" = { ip = "10.0.0.0/8", aggregate = true, greater_than_mask = "16" }
  }
}

# 3) A route-control profile (owned by its own module) references this match rule by DN.
module "route_control_profile" {
  source              = "git::https://github.com/microsoftexpert/terraform-aci-route-control-profile.git?ref=v1.0.0"
  tenant_dn            = module.tenant.id
  route_control_profile = { name = "prod-redistribution" }
  match_rule_dn         = module.match_rule.id
}

output "match_rule_dn" { value = module.match_rule.id }
```

> 🏗️ One tenant and one match rule in; a fully-scoped, reusable route-map subject profile out. A route-control profile (or BGP peer-connectivity-profile context) elsewhere in the tenant wires `module.match_rule.id` in as its own `match_rule_dn`.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `tenant_dn` | `string` | ✅ | — | Parent tenant DN (`uni/tn-{name}`). |
| `match_rule` | `object({...})` | ✅ | — | The match rule: `name` (required, immutable) plus the metadata tail. |
| `match_community_terms` | `map(object({...}))` | ❌ | `{}` | BGP community match terms, keyed by term name. |
| `match_regex_community_terms` | `map(object({...}))` | ❌ | `{}` | BGP regex community match terms, keyed by `community_type`. |
| `match_route_destination_rules` | `map(object({...}))` | ❌ | `{}` | Route-destination match rules, keyed by destination `ip`. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "tenant_dn" {
  type = string
  # validation: must match ^uni/tn-
}

variable "match_rule" {
  type = object({
    name        = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
  })
}

variable "match_community_terms" {
  type = map(object({
    name        = string
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    match_community_factors = optional(list(object({
      community   = string                         # REQUIRED, e.g. "regular:as2-nn2:4:15"
      scope       = optional(string, "transitive")  # transitive | non-transitive
      description = optional(string, null)
    })), [])
  }))
  default = {}
}

variable "match_regex_community_terms" {
  type = map(object({
    community_type = string                         # REQUIRED. extended | regular
    regex          = optional(string, null)
    name           = optional(string, null)
    annotation     = optional(string, "orchestrator:terraform")
    name_alias     = optional(string, null)
    description    = optional(string, null)
  }))
  default = {}
}

variable "match_route_destination_rules" {
  type = map(object({
    ip                = string                       # REQUIRED, e.g. "10.1.1.0/24"
    name              = optional(string, null)
    aggregate         = optional(bool, false)
    greater_than_mask = optional(string, null)       # numeric string 0-128
    less_than_mask    = optional(string, null)       # numeric string 0-128
    annotation        = optional(string, "orchestrator:terraform")
    name_alias        = optional(string, null)
    description       = optional(string, null)
  }))
  default = {}
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Match rule Distinguished Name (`uni/tn-{name}/subj-{name}`) | Primary cross-module reference — pass as `match_rule_dn`. |
| `name` | Match rule name | For composition / audit. |
| `match_community_term_dns` | Map of `match_community_terms` key → DN | Empty map when none managed. |
| `match_regex_community_term_dns` | Map of `match_regex_community_terms` key → DN | Empty map when none managed. |
| `match_route_destination_rule_dns` | Map of `match_route_destination_rules` key → DN | Empty map when none managed. |

## 🧠 Architecture Notes

- **One keystone, three independent child families.** `aci_match_rule.this` is the single resource everything else nests under; each of the three match-criteria families is its own `for_each` map, so adding a community term never touches the regex or route-destination children.
- **Classic (SDKv2) shape throughout.** None of the four resources have migrated to typed `relation_to_*` attributes; the parent is always wired through a flat `tenant_dn` / `match_rule_dn` string attribute, and `match_community_factors` is rendered as a `dynamic` nested block rather than a list attribute.
- **Natural keys, not synthetic ones.** `match_community_terms` is keyed by term name (the object's own name), `match_regex_community_terms` is keyed by `community_type` (mirroring the DN, which has no independent name component), and `match_route_destination_rules` is keyed by destination `ip` (also mirroring the DN). This keeps `for_each` addressing stable and self-documenting.
- **Boolean ergonomics.** `aggregate` is accepted as `bool` and rendered to the provider's `"yes"`/`"no"` string in `main.tf`, consistent with this suite's convention for classic boolean-style attributes.
- **Secure by omission.** The minimal call creates an empty match rule with the `orchestrator:terraform` annotation preserved; no match criteria exist until a caller populates one of the three maps.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `match_rule.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| Match criteria | `{}` on all three maps — no criteria managed, no spurious diffs | Populate `match_community_terms` / `match_regex_community_terms` / `match_route_destination_rules` explicitly. |
| `match_community_factors[*].scope` | `transitive` — the Cisco-recommended default for cross-AS community propagation | Set `scope = "non-transitive"` where community propagation should stop at the AS boundary. |
| `match_route_destination_rules[*].aggregate` | `false` — match only the exact prefix | Set `aggregate = true` to also match the aggregate/summary route. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — this module carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a sub-production APIC from their own pipeline, with a login scoped to the permissions above. No cloud apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `match_rule` and three child-map object types, runs every `validation` block (name format, enum values, numeric mask ranges), and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): server-side uniqueness of `match_regex_community_terms` by `community_type`, APIC-side name-collision checks, and the computed DNs returned as `id`.

## 💬 Example Output

```text
$ terraform output
id                                = "uni/tn-core-prod/subj-prod-routes"
name                              = "prod-routes"
match_community_term_dns          = {
  "customer-routes" = "uni/tn-core-prod/subj-prod-routes/commtrm-customer-routes"
}
match_regex_community_term_dns    = {
  "regular" = "uni/tn-core-prod/subj-prod-routes/commrxtrm-regular"
}
match_route_destination_rule_dns  = {
  "10.0.0.0/8" = "uni/tn-core-prod/subj-prod-routes/dest-[10.0.0.0/8]"
}
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `match_rule.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `match_rule.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `scope must be one of: transitive, non-transitive` | An unsupported `match_community_factors[*].scope` value | Use exactly `transitive` or `non-transitive`. |
| `community_type must be one of: extended, regular` | An unsupported `match_regex_community_terms[*].community_type` value | Use exactly `extended` or `regular`. |
| `greater_than_mask` / `less_than_mask` validation error | A non-numeric string or a value outside 0-128 | Pass `null` to leave the provider default, or a numeric string in range. |
| Changing `match_rule.name` wants to destroy/recreate the rule | `name` is immutable (force-new) | Treat a rename as a migration; expect the rule and its children to be replaced. |
| Apply fails creating a second `match_regex_community_terms` entry for the same `community_type` | The object's DN is keyed by `community_type`, not name — duplicates collide | Key the map so at most one entry per `community_type` exists. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_match_rule`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/match_rule)
- Cisco ACI provider — [`aci_match_community_terms`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/match_community_terms)
- Cisco ACI provider — [`aci_match_regex_community_terms`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/match_regex_community_terms)
- Cisco ACI provider — [`aci_match_route_destination_rule`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/match_route_destination_rule)
- Cisco APIC object model — class `rtctrlSubjP` (the match rule / route-map subject profile) and its children `rtctrlMatchCommTerm`, `rtctrlMatchCommRegexTerm`, `rtctrlMatchRtDest`.
- Sibling modules: `terraform-aci-tenant`, `terraform-aci-route-control-profile`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
