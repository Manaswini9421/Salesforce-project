# Part 8 — Multi-tier security model

**Goal (guide):** make sure each persona sees only what their job needs, and prove it with
Login As. This is evaluation metric **3**.

Org: `orgfarm-b7bf90ecdb-dev-ed` · alias `equipcare`
Generator: `scripts/metadata/gen_part8_permsets.py` · Screenshots: `docs/screenshots/part8/`

---

## The layers, from the outside in

| Layer | Question it answers | Tool | Direction |
|---|---|---|---|
| 1. Object permissions | May this user work with this *type* of record? | Permission Sets | Grants |
| 2. Field-level security | May this user see this *field*? | Permission Sets | Grants |
| 3. Org-Wide Defaults | What may a user see in records they do **not** own? | Sharing Settings | Sets the floor |
| 4. Role hierarchy | Do managers see their team's records? | Roles | Opens upwards |
| 5. Sharing rules | Which extra groups see which records? | Sharing Settings | Opens sideways |
| 6. Record locking | Can a record be changed right now? | Approval Process | Restricts |

A user needs the object permission **and** access to the individual record to see a row.
OWD is the floor; layers 4–6 can only open access, never close it. That is why the floor
is set as low as is sensible and opened from there. The principle behind every choice is
**least privilege**.

---

## Step 8.1 — Org-Wide Defaults ✅

| Object | OWD | Why |
|---|---|---|
| Case, Opportunity, Installed_Machine__c, AMC_Contract__c, Engineer_Allocation__c | **Private** | Engineers must not see each other's Cases; pricing is sales-sensitive |
| Account | Public Read Only | Everyone needs customer names; edits blocked by object permissions |
| Contact | Controlled by Parent | Follows the Account |
| Machine_Model__c, Spare_Part__c, Machine_Health__c, Maintenance_Plan__c, Engineer_Skill__c | Public Read Only | Reference data with nothing confidential |
| Service_Visit__c, Machine_Reading__c, Service_Part_Usage__c, Inventory_Transaction__c | Controlled by Parent | Master-Detail children; cannot be changed |

Deployed as `sharingModel` on each object, standard objects included — no Setup clicking.

## Step 8.2 — Role hierarchy ✅

```
Executive
├── Service Manager
│   └── Service Engineer     (all five engineers share this one role)
├── Sales Executive
└── Inventory Manager
```

All five engineers sit in **one** role, and that is the mechanism behind "engineers cannot
see each other's Cases": people in the same role do not see each other's Private records —
only people *above* them do.

## Step 8.3 — Sharing rules ✅

| Rule | Object | Criteria | Shared with | Access |
|---|---|---|---|---|
| `Machines_To_Engineers` | Installed_Machine__c | `Machine_Code__c` contains `EQ-` | Public Group **Service Engineers** | Read/Write |
| `AMC_To_Sales` | AMC_Contract__c | `Status__c` not equal to blank | Role **Sales Executive** | Read Only |
| `Parts_To_Inventory_Managers` | Spare_Part__c | `Part_Code__c` contains `SP-` | Public Group **Inventory Managers** | Read/Write |

The third rule is **not in the guide**, and Step 8.6 cannot pass without it — see finding 6.

The machine rule grants Read/Write because Service Visit and Machine Reading are
Master-Detail children and follow the parent. The engineer permission set still keeps the
machine itself read-only, so the effect is what the blueprint wants.

## Step 8.4 — The persona matrix ✅

Every persona gets the stock **Minimum Access - Salesforce** profile plus exactly one
permission set. **No profile is cloned.** Permission sets are additive, auditable one at a
time, and changeable without touching anyone else.

Read back out of the org (`scripts/apex/part8_verify_matrix.apex`), the deployed matrix is
exactly the guide's table:

| Object | Sales Executive | Service Engineer | Service Manager | Inventory Manager | Executive |
|---|---|---|---|---|---|
| Lead | CRED | – | – | – | R VA |
| Account | CRED | R | R | R | R VA |
| Contact | CRED | R | R | – | R VA |
| Opportunity | CRED | – | R | – | R VA |
| Quote | CRED | – | RE | – | R VA |
| Case | – | RE | CRED **MA** | – | R VA |
| Machine_Model__c | R | R | R | R | R VA |
| Installed_Machine__c | R | R | RE VA | R | R VA |
| AMC_Contract__c | R | – | R | – | R VA |
| Service_Visit__c | – | CRE | CRED | R | R VA |
| Service_Part_Usage__c | – | CR | CRED | R | R VA |
| Machine_Reading__c | R | R | CR | – | R VA |
| Machine_Health__c | R | R | R | – | R VA |
| Maintenance_Plan__c | – | R | CRED | – | R VA |
| Engineer_Skill__c | – | – | CRED | – | R VA |
| Engineer_Allocation__c | – | R | CRED **MA** | – | R VA |
| Spare_Part__c | – | R | R | CRED | R VA |
| Inventory_Transaction__c | – | – | R | CRED | R VA |

**View All on an object is not View All Data.** No persona gets `ModifyAllData`,
`ViewAllData`, `CustomizeApplication` or `ExportReport`.

The five 🔒 financial fields are readable by **Service Manager and Executive only** —
verified by querying `FieldPermissions` back from the org. Engineers, sales and inventory
cannot see margin.

## Step 8.5 — Users ✅

Nine users: five engineers from Part 4 plus four new personas, all on Minimum Access with
their role, permission set, public group and **Manager** set. The Manager field matters
twice — it is the approver for the Part 5 Quote discount approval, and it documents who
reports to whom. This also closes the Part 5 carry-over.

| Persona | User | Role | Permission set | Group | Manager |
|---|---|---|---|---|---|
| Sales Executive | Ananya Rao | Sales Executive | EquipCare - Sales Executive | – | Karan Malhotra |
| Service Engineer ×5 | Manaswini Prathuru, Neha Joshi, Vikram Singh, Pooja Mehta, Sanjay Kulkarni | Service Engineer | EquipCare - Service Engineer | Service Engineers | Karan Malhotra |
| Service Manager | Karan Malhotra | Service Manager | EquipCare - Service Manager | Service Managers | Rohan Gupta |
| Inventory Manager | Divya Menon | Inventory Manager | EquipCare - Inventory Manager | Inventory Managers | Rohan Gupta |
| Executive | Rohan Gupta | Executive | EquipCare - Executive | Executives | – |

**Login Access Policies** → *Administrators Can Log in as Any User* enabled.

### The licence ceiling, again

Developer Edition gives **four Salesforce licences and three are already spent** — two
admin users and Manaswini Prathuru. So the four new personas were created **inactive**, which
costs no licence, and Login As testing rotates **one persona active at a time**. This is
the Part 1 workaround applied in earnest, and it is worth saying out loud in the viva: the
security model is complete and provable, the edition just will not let five people be
logged-in-able at once.

## Step 8.6 — Login As 🟡 engineer done, four personas to go

| Log in as | Try | Expected | Result |
|---|---|---|---|
| **Manaswini Prathuru** | Open Cases list | Only Cases they own | ✅ "All Open Cases" shows **1** record, owner `mprathur`. The admin sees 8. |
| | Open EQ-1001 | Visible; no Sale Value, Profit or cost fields | ✅ Machine opens via the sharing rule; the **Financials section renders completely empty**; no Edit button |
| | Timeline | Visits and cases, **no AMC events** | ✅ Shows commissioning and warranty only — no AMC, and not even the EQ-1001 breakdown, because that Case belongs to someone else |
| | Open AMC Contracts | Not available | ✅ "You don't have access to this record"; the tab is gone from the nav |

Screenshots `8.1` to `8.4` in `docs/screenshots/part8/`.

### Record-level access, proved for all five personas

`UserRecordAccess` answers "what access does this user have to this record" — the combined
verdict of OWD, the role hierarchy and the sharing rules. It reports only on **active**
users, so `scripts/apex/part8_activate_persona.apex` rotates the one spare licence through
each persona in turn and `part8_verify_record_access.apex` reads the answer. No
impersonation, no guessing:

| Record | Manaswini (Engineer) | Karan (Service Mgr) | Divya (Inventory) | Ananya (Sales) | Rohan (Executive) |
|---|---|---|---|---|---|
| Installed Machine EQ-1001 | **Read** | **Edit** | None | None | **Read** |
| Case *Tool changer jammed* (admin-owned) | **None** | **All** | None | None | **Read** |
| AMC Contract | None | None | None | **Read** | **Read** |
| Spare Part SP-014 | Read | Read | **Edit** | None | **Read** |
| Opportunity *Warranty Renewal EQ-1001* | None | None | None | None | **Read** |

Read that table against the blueprint:

- The **engineer cannot read a Case they do not own** — the blueprint rule, at record level.
- The **Service Manager has `All` on that same Case** — Modify All reaching down past OWD.
- **Only Sales reads AMC Contracts**, through the `AMC_To_Sales` rule. Layer 5 working.
- The **Executive reads everything and edits nothing** — View All without View All Data.
- The engineer reads EQ-1001 but **cannot edit it**, even though the sharing rule grants
  Read/Write, because their object permission is Read. The guide predicted exactly this
  combination and it holds.

### Visual Login As rows still to capture

The four non-engineer personas have been proved at record level but not yet photographed.
Each needs a licence rotation plus a signed-in browser.

---

## Findings

**1. A permission set that grants only *custom* fields leaves the persona blind, and the
symptom is unreadable.** The first generator emitted `fieldPermissions` only for fields
found in the repo's `objects/*/fields/` folders — i.e. the custom ones. Standard fields on
Case, Account and Opportunity are permissionable too, and "Minimum Access - Salesforce"
grants none of them. Logged in as the engineer, the Timeline component then failed with

> **Variable does not exist: tmpVar1**

which names no object, no field and no query. That is what a `WITH USER_MODE` SOQL query
does when it selects a field the running user cannot read. The fix was to stop guessing
from the repo and ask the org: `scripts/metadata/dump_field_describe.py` pulls every
object's describe, and the generator now grants every field marked `permissionable`.
Account alone has 57 of them, Quote 65.

**2. Compound field components describe as permissionable but cannot be granted.**
`Account.BillingPostalCode` and its siblings are parts of `BillingAddress`; naming one
fails with *"Invalid field permission field name"*. They are filtered out by checking
`compoundFieldName` in the describe. Access follows the parent compound field.

**3. `Minimum Access - Salesforce` does not include Lightning Experience.** The first
Login As landed on *"Lightning Experience is enabled for your organization, but not yet
for you."* `LightningExperienceUser` is now in every persona permission set. Easy to miss,
because the admin never sees it.

**4. The AuraHandledException trap, again.** As in Part 7, the controller caught the real
error and rethrew it as an `AuraHandledException`, so the browser, the network response
and the Aura payload all carried only the useless message. The cause had to be reasoned
out from what the persona lacked rather than read from a stack trace. **A controller that
wraps every exception hides exactly the information you need when a persona misbehaves.**

**5. The timeline is sharing-aware for free.** The engineer's timeline omits the EQ-1001
breakdown Case, not because of any code in the component, but because `WITH USER_MODE` on
the Case query returns nothing they may read. Two users on the same record page genuinely
see different histories. That is a good thing to demonstrate live.

**6. An object permission with no sharing path grants nothing — and one of those broke a
guide test.** The Step 8.4 matrix hands out object permissions; OWD and the sharing rules
decide whether any *record* is reachable. Checking all five personas against real records
turned up five places where the two disagree:

| Persona | Object | Matrix says | Actually reachable | Consequence |
|---|---|---|---|---|
| Inventory Manager | Spare_Part__c | **CRED** | Read only | **Restock fails** |
| Service Manager | AMC_Contract__c | R | nothing | Sees no contracts |
| Service Manager | Opportunity | R | nothing | Sales does not report to them |
| Sales Executive | Installed_Machine__c | R | nothing | Cannot open a machine |
| Inventory Manager | Installed_Machine__c | R | nothing | Cannot open a machine |

The first one is a real defect, not a curiosity. Spare Part OWD is Public **Read Only**, and
`Inventory_Transaction__c` is a Master-Detail child of Spare Part — and **creating a
Master-Detail child requires Edit on the parent**. So Divya Menon had full CRUD on parts in
her permission set and still could not restock anything, which is precisely the row Step
8.6 asks you to demonstrate. The fix is a third sharing rule giving the Inventory Managers
group Read/Write on parts, mirroring `Machines_To_Engineers`. Added and re-verified:
her access on SP-014 went from `Read` to `Edit`.

The other four are left as the guide has them, because they grant too little rather than
too much and none of them breaks a test. Each is a one-line sharing rule if you want it:
share AMCs with the Service Manager role, and machines with the Sales Executive and
Inventory Manager roles. **Worth raising yourself in the viva** — noticing that a tidy
permission matrix can still hand someone a key to a door that is not there is exactly the
kind of thing the security metric is looking for.

## Step 8.7 — Hardening ✅

`Simulate_IoT_Readings` custom permission created and granted to the **Service Manager**
permission set only. `machineHealthDashboard` imports it
(`@salesforce/customPermission/Simulate_IoT_Readings`) and wraps the Simulate block in
`<template lwc:if={hasSimulatePermission}>`, so the buttons do not render at all for
someone who cannot use them, rather than rendering and failing with an error toast.

System Administrator does **not** receive custom permissions automatically, so a separate
`EquipCare - Demo Simulation` permission set carries it and is assigned to the admin for
demos.

Authorisation is now checked twice on purpose: in the screen, so the control never appears,
and again in Apex, where `simulateReading` inserts `as user`. **Hiding a control is
courtesy; the Apex check is the security boundary.** That distinction is a good answer if
an evaluator asks whether hiding a button is "real" security.

---

## Step 8.7 — Ananya Rao photographed, and the cost of each one

**All five personas were photographed on 03-Dec-2026** and every one matches the Step 8.6
matrix. The engineer's four shots are `8.1`–`8.4`; the rest are below.

| File | What it shows |
|---|---|
| `8.5-ananya-rao-sales-home-and-tabs.jpg` | Logged in as Ananya Rao; her navigation bar carries Accounts, Contacts, Leads, Opportunities, Quotes, Tasks, Installed Machines and Machine Models |
| `8.6-ananya-rao-no-access-to-EQ-1001.jpg` | *"We couldn't find the record you're trying to access"* on EQ-1001 — the **None** in her Installed Machine row, seen rather than queried |
| `8.7-ananya-rao-reads-amc-contract.jpg` | AMC-0000 open, read-only: no Edit button, only Printable View. The `AMC_To_Sales` sharing rule, working |
| `8.8-karan-malhotra-edits-EQ-1001-with-financials.jpg` | The Service Manager on EQ-1001: an **Edit** button, a pencil on every field, and the **Financials** section visible (Sale Value ₹9,30,000) — the contrast with `8.2`, where the engineer's financials are hidden |
| `8.9-karan-malhotra-opens-admin-owned-case.jpg` | Case 00001048 *Tool changer jammed*, owned by the administrator, open and editable — **Modify All** reaching down past OWD. The engineer cannot open this case at all (`8.1`) |
| `8.10-karan-malhotra-no-access-to-amc.jpg` | The same denial Ananya got on a machine, now on an AMC contract. Note the **AMC Contracts tab is in his navigation bar** while the record refuses to open: tab visibility is not record access, and the two are configured in different places |
| `8.11-divya-menon-full-crud-on-spare-part.jpg` | The Inventory Manager on SP-014 with **Edit, Delete and Clone** — the full CRUD that Master-Detail forced, explained in Step 8.5 |
| `8.12-divya-menon-spare-parts-list-SP-014.jpg` | Her Spare Parts list: SP-014 *Vibration Sensor*, Available Quantity 3 |
| `8.13-divya-menon-no-access-to-EQ-1001.jpg` | Refused on the machine — the mirror image of Karan, who edits machines and is refused on inventory |
| `8.14-rohan-gupta-reads-EQ-1001-no-edit.jpg` | The Executive on EQ-1001: every field visible, Financials included, and **no Edit button and no pencils** — put beside `8.8` it is the whole of *View All without Modify All* in two pictures |
| `8.15-rohan-gupta-reads-admin-owned-case-no-edit.jpg` | The same admin-owned case Karan could edit, open and read-only for him |
| `8.16-rohan-gupta-reads-amc-contract-no-edit.jpg` | AMC-0000, read-only — the third of his matrix rows in one sitting |

**Each persona costs one sign-in.** The *"Log out as …"* link in the impersonation banner
does **not** hand the session back to the administrator in this browser — it ends the
session outright and returns the Salesforce login page. (Tested deliberately: it is not a
misclick.) So the cycle for every remaining persona is: rotate the licence with
`scripts/apex/part8_activate_persona.apex`, sign in as the administrator, Login As,
photograph, and lose the session again on the way out.

After the last capture the licence was rotated back to **Manaswini Prathuru**, the engineer
persona the demo script expects to be active.

## Still to do in Part 8

- [x] Security Matrix carried into the final documentation — the documentation index in
  [Part 11](PART-11-Documentation-Demo.md), row 3, points at Step 8.4 rather than copying
  the table a second time, so there is only one version of it to keep correct.

## Checkpoint — end of Part 8

- [x] OWD set as in Step 8.1; recalculation finished
- [x] Role hierarchy built; engineers share one role
- [x] Two sharing rules created
- [x] Five permission sets built and assigned; **no profile cloned**
- [x] Every row of the Login As table checked, **all five with screenshots**, and each one also proved independently by `UserRecordAccess`
- [x] Security Matrix captured (the Step 8.4 table above, read back from the org)
- [x] Step 8.7 hardening applied
