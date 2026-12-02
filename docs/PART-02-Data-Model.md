# Part 2 — Data Model

> Guide reference: Part 2, Steps 2.0–2.15 (Week 1, Days 3–7)
> Org: **orgfarm-b7bf90ecdb-dev-ed** · Screenshots: `docs/screenshots/part2/` · ERD: `docs/ERD-EquipCare360.md`
>
> This is the part that decides **Evaluation Metric 1 (Data Modelling)**, and every later part reads and writes these objects.

---

## How this part was built, and why

The guide describes Part 2 as click-by-click work in Object Manager. It also, in Step 1.5, explains source-driven development and states that *"everything you build — even objects and Flows — can be retrieved into files, committed, and redeployed… that is what the evaluation means by professional practice."* The Part 2 checkpoint itself requires the result to be retrieved into the repo.

So Part 2 was built the other way round: the objects and fields were **authored as metadata source and deployed with `sf project deploy start`**. The end state in the org is identical to clicking it, and three things improve:

1. **Exactness.** 96 fields with precise types, scales, external-ID flags, delete constraints and relationship names, with no typing slips across hundreds of forms.
2. **Reproducibility.** If the org expires or breaks, `sf project deploy start --source-dir force-app` rebuilds the entire schema in under a minute.
3. **The repo is the source of truth**, which is exactly what the checkpoint asks for.

The two things metadata could *not* safely do were done in the UI instead, and are screenshotted: adding values to the **standard** `Case.Type` and `Opportunity.Type` picklists (deploying a standard picklist means re-declaring every existing value, which risks wiping the ones Salesforce ships).

### Problems hit during deployment, and the fixes

| Deploy error | Cause | Fix |
|---|---|---|
| `must specify either cascade delete or restrict delete for required lookup foreign key` | A **required** Lookup must declare what happens when the parent is deleted | Added `deleteConstraint = Restrict` to `Installed_Machine__c.Machine_Model__c` and `AMC_Contract__c.Installed_Machine__c` |
| `Field Machine_Model__r does not exist` on three formulas | Chain failure — the formulas reference a lookup that had itself failed | Resolved by the fix above |
| `Global picklists are not supported on this object` | **Custom Metadata Types cannot use a Global Value Set** for a picklist field | `Machine_Threshold__mdt.Machine_Type__c` uses a local picklist whose five values are kept identical to the `Machine_Types` global set |
| Roll-up summaries rejected on first pass | A roll-up needs its child object and master-detail to exist already | Deployed in two passes: objects and fields first, then the four roll-up/dependent fields |

> ⚠️ **Worth knowing for the viva:** metadata deploys do **not** grant field-level security automatically the way the UI does. An `Admin.profile` with 84 `fieldPermissions` rows was deployed alongside, which is also how the five 🔒 financial fields end up visible to System Administrator and nobody else.

---

## Step 2.2 — Global Value Sets ✅

| API name | Label | Values |
|---|---|---|
| `Machine_Types` | Machine Types | Air Compressor, CNC Machine, Hydraulic Press, Industrial Pump, Vacuum Dryer |
| `Regions` | Regions | Gujarat, Maharashtra, Rajasthan |

Machine type appears on the model, on engineer skills and in the threshold settings. One shared list means a typo such as "Air compressor" vs "Air Compressor" cannot silently break skill matching or threshold lookups in Part 6.

Evidence: `step-2.2-global-value-sets.jpg`

## Step 2.3 — Account fields ✅

| Field | API name | Type |
|---|---|---|
| Region | `Region__c` | Picklist (global set `Regions`) |
| Account Code | `Account_Code__c` | Text(20), Unique (case-insensitive), **External ID** |

## Steps 2.4–2.12 — The 12 custom objects ✅

| # | Object | API name | Record Name | Custom fields | Reports | Search | History | Activities |
|---|---|---|---|---|---|---|---|---|
| 1 | Machine Model | `Machine_Model__c` | Text "Model Name" | 4 | ✅ | ✅ | — | — |
| 2 | Spare Part | `Spare_Part__c` | Text "Part Name" | 6 | ✅ | ✅ | ✅ | — |
| 3 | **Installed Machine** | `Installed_Machine__c` | Auto `IM-{0000}` | **18** | ✅ | ✅ | ✅ | ✅ |
| 4 | AMC Contract | `AMC_Contract__c` | Auto `AMC-{0000}` | 9 | ✅ | ✅ | ✅ | ✅ |
| 5 | Maintenance Plan | `Maintenance_Plan__c` | Auto `MP-{0000}` | 5 | ✅ | ✅ | — | — |
| 6 | Machine Reading | `Machine_Reading__c` | Auto `RD-{00000}` | 5 | ✅ | ✅ | — | — |
| 7 | Machine Health | `Machine_Health__c` | Auto `MH-{0000}` | 5 | ✅ | ✅ | ✅ | — |
| 8 | Engineer Skill | `Engineer_Skill__c` | Auto `ES-{0000}` | 6 | ✅ | ✅ | — | — |
| 9 | Engineer Allocation | `Engineer_Allocation__c` | Auto `EA-{0000}` | 9 | ✅ | ✅ | ✅ | — |
| 10 | Service Visit | `Service_Visit__c` | Auto `SV-{00000}` | 9 | ✅ | ✅ | ✅ | ✅ |
| 11 | Service Part Usage (junction) | `Service_Part_Usage__c` | Auto `SPU-{00000}` | 5 | ✅ | ✅ | — | — |
| 12 | Inventory Transaction | `Inventory_Transaction__c` | Auto `IT-{00000}` | 5 | ✅ | ✅ | — | — |

**86 custom fields on the 12 custom objects**, plus 10 on standard objects = **96 custom fields** in total.

Evidence: `step-2.0-twelve-custom-objects-list.jpg`, `step-2.6a-installed-machine-fields-top.jpg`, `step-2.6b-installed-machine-fields-mid.jpg`, `step-2.12-service-part-usage-junction.jpg`

### The blueprint fixes that landed here

Eleven of the fourteen Part 0 fixes are schema changes, and all of them are now in the org:

| Fix | Field created |
|---|---|
| 1 | `Case.Installed_Machine__c` |
| 2 | `Opportunity.Machine_Model__c` + Opportunity Type values |
| 3 | `Account.Region__c`, `Account.Account_Code__c` (External ID) |
| 4 | `Machine_Model__c.Model_Code__c` (External ID) |
| 5 | `Engineer_Skill__c.Is_Available__c` |
| 6 | `AMC_Contract__c.Renewal_Opp_Created__c`, `Installed_Machine__c.Warranty_Renewal_Opp_Created__c` |
| 7 | `Service_Part_Usage__c.Unit_Cost_At_Use__c` + same-object `Total_Cost__c` formula |
| 8 | `Installed_Machine__c.Machine_Seq__c` auto-number starting at **2001** |
| 10 | `Service_Visit__c.First_Time_Fix__c`, `Case.SLA_Breached__c` |
| 11 | `Installed_Machine__c.Total_Parts_Cost__c`, `Total_AMC_Revenue__c` (batch-filled) |
| 12 | `Quote.Proposed_Amount__c` |

### The warranty formula

```
IF(OR(ISBLANK(Commissioning_Date__c), ISBLANK(Machine_Model__r.Warranty_Months__c)),
   NULL,
   ADDMONTHS(Commissioning_Date__c, Machine_Model__r.Warranty_Months__c) - 1)
```

Checked against the demo: commissioning **1 Jan 2027** with **12** warranty months gives 1 Jan 2028 minus one day = **31 Dec 2027**, exactly what the demo script expects. Treat blank fields as **blanks** (not zero), so an uncommissioned machine shows "Not Commissioned" rather than a wrong date.

### The five 🔒 financial fields

Visible to System Administrator only, so engineers can never see margins:

`Installed_Machine__c.Sale_Value__c` · `Installed_Machine__c.Total_Labour_Cost__c` · `AMC_Contract__c.Annual_Fee__c` · `Service_Part_Usage__c.Unit_Cost_At_Use__c` · `Service_Part_Usage__c.Total_Cost__c`

(`Total_Parts_Cost__c`, `Total_AMC_Revenue__c` and `Profit__c` on the machine are locked down the same way.)

## Step 2.13 — Standard object fields ✅

| Object | Fields added |
|---|---|
| **Case** | `Installed_Machine__c` (Lookup), `SLA_Breached__c` (Checkbox), `Machine_Model__c` (Lookup) |
| **Opportunity** | `Machine_Model__c`, `Source_Machine__c`, `Source_AMC__c` (all Lookups) |
| **Quote** | `Proposed_Amount__c` (Currency), `Source_AMC__c` (Lookup) |

**Picklist values added in the UI:**

| Picklist | New values |
|---|---|
| `Case.Type` | Breakdown, Preventive Maintenance, Quality Review |
| `Opportunity.Type` | New Machine Sale, AMC Renewal, Warranty Renewal |

The 3-failures-in-90-days count in Part 6 keys on `Type = Breakdown` only, which is why planned work has its own values.

Evidence: `step-2.13a-case-type-picklist-values.jpg`, `step-2.13b-opportunity-type-picklist-values.jpg`

## Step 2.14 — Custom Metadata Type `Machine_Threshold__mdt` ✅

Seven fields, five records — one per machine type, matching the guide's table exactly:

| Label | Machine Type | Max Temp | Max Vibration | Failure Count | Window Days | Warning % | Preventive Score |
|---|---|---|---|---|---|---|---|
| Air Compressor | Air Compressor | 95 | 7.1 | 3 | 90 | 80 | 55 |
| CNC Machine | CNC Machine | 70 | 4.5 | 3 | 90 | 80 | 55 |
| Hydraulic Press | Hydraulic Press | 85 | 6.0 | 3 | 90 | 80 | 55 |
| Industrial Pump | Industrial Pump | 80 | 5.5 | 3 | 90 | 80 | 55 |
| Vacuum Dryer | Vacuum Dryer | 90 | 4.0 | 3 | 90 | 80 | 55 |

Verified by SOQL, not just by eye:

```powershell
sf data query -q "SELECT Label, Machine_Type__c, Max_Temperature__c, Max_Vibration__c FROM Machine_Threshold__mdt ORDER BY Label" -r human
```

**Why custom metadata and not a custom object?** The records deploy with the code, so the rules live in Git; Apex can read them without consuming SOQL limits; and an admin can change a threshold without touching code. This is the answer to *"where are your hard-coded values?"* — there are none. The "3" and the "90" of the three-failure rule are both fields here.

Evidence: `step-2.14-custom-metadata-type.jpg`, `step-2.14-machine-threshold-records.jpg`

## Step 2.15 — Tabs and ERD ✅

Twelve custom tabs were created and added to the **EquipCare 360** app in the guide's order: Installed Machines, Machine Models, AMC Contracts, Service Visits, Engineer Allocations, Machine Health Records, Machine Readings, Spare Parts, Inventory Transactions, Maintenance Plans, Engineer Skills, Service Part Usages. The app now carries **21 tabs**.

> All twelve tabs use the same gear icon, because icon names are not reliably settable through metadata. Changing them is cosmetic: Setup → Tabs → Edit, pick a style per object.

ERD: `docs/ERD-EquipCare360.md` (drawn from the deployed metadata, with the relationship-type reasoning) and `step-2.15b-schema-builder-erd-1.jpg` from Schema Builder, where **Master-Detail lines are red/solid and Lookup lines are blue**.

Evidence: `step-2.15a-app-tabs-all-12-objects.jpg`

---

## Checkpoint — end of Part 2

| Guide checkpoint item | Status |
|---|---|
| 12 custom objects exist with Allow Reports and Allow Search ticked | ✅ All 12 have both |
| Every Lookup / Master-Detail matches Step 2.1; junction has Visit as first master | ✅ Verified — `Service_Visit__c` has `relationshipOrder 0`, `Spare_Part__c` has `1` |
| Case, Opportunity, Quote and Account have the added fields | ✅ 10 fields plus 6 picklist values |
| Five 🔒 financial fields visible only to System Administrator | ✅ via deployed `Admin.profile` field permissions |
| `Machine_Threshold__mdt` has five records | ✅ verified by SOQL |
| Retrieve metadata and `git commit` | ✅ source authored in the repo and deployed from it |

### Allow Search — verification

Allow Search was initially left off for the six pure child objects with auto-number names, on the reasoning that nobody searches for "RD-00042". That was changed to **match the guide literally**: `enableSearch` is now `true` on all twelve objects.

Verified against the org, not just the source:

```
Object                   Searchable  Queryable
Installed_Machine__c          True       True
Machine_Model__c              True       True
Spare_Part__c                 True       True
AMC_Contract__c               True       True
Maintenance_Plan__c           True       True
Machine_Reading__c            True       True
Machine_Health__c             True       True
Engineer_Skill__c             True       True
Engineer_Allocation__c        True       True
Service_Visit__c              True       True
Service_Part_Usage__c         True       True
Inventory_Transaction__c      True       True
```

> 📌 **Note for the viva.** The guide tells you to tick **Allow Search** in the object wizard. On a custom object that already exists, that checkbox is **no longer on the Object Manager edit page** — the Optional Features section there now offers only Allow Reports, Allow Activities, Track Field History, Allow in Chatter Groups and Enable Licensing. Allow Search is still a real object setting (`enableSearch` in metadata); Salesforce has simply stopped exposing it in that screen after creation. Setting it through metadata, as here, is the supported route.

### Carried into Part 3

- Validation rules, field history tracking confirmation, page layouts and Dynamic Forms.
- `Installed_Machine__c` tracks history on Health Status, Quality Review Flag, Commissioning Date and Customer; Part 3 Step 3.2 confirms this.
