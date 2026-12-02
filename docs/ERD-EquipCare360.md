# EquipCare 360 — Entity Relationship Diagram

> Drawn from the deployed metadata in `force-app/main/default/objects/`, so it matches the org exactly.
> Schema Builder capture: `docs/screenshots/part2/step-2.15b-schema-builder-erd-1.jpg`
>
> **Reading the diagram:** `||--o{` is a one-to-many relationship. The label on each line says whether it is a **Master-Detail (MD)** or a **Lookup**, which is the distinction the viva will ask about.

```mermaid
erDiagram
    Account                 ||--o{ Installed_Machine__c      : "Lookup Customer__c (Restrict delete)"
    Machine_Model__c        ||--o{ Installed_Machine__c      : "Lookup Machine_Model__c (required)"
    Installed_Machine__c    ||--o{ Service_Visit__c          : "MD Installed_Machine__c"
    Installed_Machine__c    ||--o{ Machine_Reading__c        : "MD Installed_Machine__c"
    Installed_Machine__c    ||--o{ AMC_Contract__c           : "Lookup (deliberate)"
    Installed_Machine__c    ||--o{ Maintenance_Plan__c       : "Lookup"
    Installed_Machine__c    ||--o{ Machine_Health__c         : "Lookup"
    Installed_Machine__c    ||--o{ Case                      : "Lookup Installed_Machine__c"
    Machine_Model__c        ||--o{ Case                      : "Lookup Machine_Model__c"
    Service_Visit__c        ||--o{ Service_Part_Usage__c     : "MD (primary master)"
    Spare_Part__c           ||--o{ Service_Part_Usage__c     : "MD (second master)"
    Spare_Part__c           ||--o{ Inventory_Transaction__c  : "MD Spare_Part__c"
    Service_Visit__c        ||--o{ Inventory_Transaction__c  : "Lookup Service_Visit__c"
    Case                    ||--o{ Service_Visit__c          : "Lookup Case__c"
    Case                    ||--o{ Engineer_Allocation__c    : "Lookup Case__c"
    User                    ||--o{ Engineer_Allocation__c    : "Lookup Engineer__c"
    User                    ||--o{ Engineer_Skill__c         : "Lookup Engineer__c"
    User                    ||--o{ Service_Visit__c          : "Lookup Engineer__c"
    Machine_Model__c        ||--o{ Opportunity               : "Lookup Machine_Model__c"
    Installed_Machine__c    ||--o{ Opportunity               : "Lookup Source_Machine__c"
    AMC_Contract__c         ||--o{ Opportunity               : "Lookup Source_AMC__c"
    AMC_Contract__c         ||--o{ Quote                     : "Lookup Source_AMC__c"
```

---

## Relationship decisions (Step 2.1) — the viva answers

| Link | Type | Why this and not the other |
|---|---|---|
| `Installed_Machine__c` → `Account` | **Lookup** | A machine can change owner on resale. Master-Detail would force sharing down from the Account and block the Private OWD planned for machines in Part 8. |
| `Installed_Machine__c` → `Machine_Model__c` | **Lookup** (required) | Models are a catalogue. Retiring a model must not delete the machines built from it. Delete constraint is **Restrict**. |
| `Service_Visit__c` → `Installed_Machine__c` | **Master-Detail** | A visit is meaningless without its machine. Enables the labour-cost roll-up on the machine, and inherits sharing so engineers see visits for machines they can see. |
| `Machine_Reading__c` → `Installed_Machine__c` | **Master-Detail** | Thousands of readings are pure child data, deleted with the machine, and sharing stays simple. |
| `AMC_Contract__c` → `Installed_Machine__c` | **Lookup — deliberately** | If this were Master-Detail, anyone who could read the machine would inherit access to the AMC **and its pricing**. Engineers must not see AMC pricing, so the AMC needs its own sharing. |
| `Service_Part_Usage__c` → Visit **and** Part | **Two Master-Details (junction)** | One visit uses many parts; one part is used in many visits. Two masters is the only way Salesforce models many-to-many. **Visit is the first (primary) master**, so the engineer sees part usage on the visit he can already see. |
| `Inventory_Transaction__c` → `Spare_Part__c` | **Master-Detail** | The stock audit trail has no meaning without the part, and roll-ups on the part become possible. |
| `Engineer_Skill__c`, `Engineer_Allocation__c` → `User` | **Lookup** | Salesforce does not allow Master-Detail to the User object. This is a platform rule, not a design choice. |
| `Engineer_Allocation__c` → `Case` | **Lookup** | Several recommendations can exist per Case and must survive if the Case changes owner. |
| `Machine_Health__c`, `Maintenance_Plan__c` → machine | **Lookup** | Lighter coupling: plans and health records can be reassigned or archived independently of the machine. |

## Where the numbers come from (the calculated fields)

```
Service_Part_Usage__c.Total_Cost__c   = Quantity_Used__c * Unit_Cost_At_Use__c   (same-object formula)
         ↓ roll-up SUM
Service_Visit__c.Parts_Cost__c
Service_Visit__c.Labour_Cost__c
         ↓ roll-up SUM (labour only)
Installed_Machine__c.Total_Labour_Cost__c
Installed_Machine__c.Total_Parts_Cost__c     ← nightly Batch (a roll-up cannot roll up a roll-up)
Installed_Machine__c.Total_AMC_Revenue__c    ← nightly Batch (AMC is a Lookup child, so no roll-up exists)
         ↓
Installed_Machine__c.Profit__c = Sale_Value__c + Total_AMC_Revenue__c
                                 - Total_Labour_Cost__c - Total_Parts_Cost__c
```

`Unit_Cost_At_Use__c` exists so the price is **frozen at the moment of use**. If the formula read `Spare_Part__r.Unit_Cost__c` instead, a later price change would silently rewrite the cost of every historical repair — and roll-up summaries cannot reliably roll up cross-object formulas anyway.
