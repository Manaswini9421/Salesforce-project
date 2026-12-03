# Part 5 — Declarative Automation: Flows and the Approval Process

> Guide reference: Part 5, Steps 5.0–5.4 and the Approval Process (Weeks 3–4)
> Org: **orgfarm-b7bf90ecdb-dev-ed** · Flows: `force-app/main/default/flows/`
>
> **Evaluation metric 4.** Ten Flows and one Approval Process, all active, all tested against the Part 4 dataset.

---

## How this was built

Flow Builder is the same heavy canvas app as Schema Builder and Lightning App Builder, both of which froze this browser reproducibly. So all ten Flows were **authored as metadata and deployed from source**. They are ordinary Flows in the org — openable, editable and debuggable in Flow Builder — and the repo is the source of truth.

Naming follows the guide: `SF_` subflow, `RT_` record-triggered, `SCH_` scheduled. Every Flow has its Description filled in, because reviewers read them.

## What exists now

| Flow | Type | Object | Rule it enforces |
|---|---|---|---|
| `SF_Log_Flow_Fault` | Subflow | — | Every failure emails the admin |
| `RT_Opp_ClosedWon_Create_Machine` | Record-triggered, after | Opportunity | Sale closes → machine registered |
| `RT_Machine_Assign_Code` | Record-triggered, after | Installed Machine | New machine gets its `EQ-####` code |
| `SCH_AMC_Renewal_90Day` | Scheduled, daily 02:00 | AMC Contract | AMC ending within 90 days → renewal Opp + draft Quote |
| `SCH_Warranty_Renewal_90Day` | Scheduled, daily 02:00 | Installed Machine | Warranty ending within 90 days → renewal Opp + draft Quote |
| `RT_Case_Before_Assign_Queue` | Record-triggered, **before** | Case | Every new Case starts in the queue |
| `RT_Case_After_SLA_Escalation` | Record-triggered, after + **scheduled path** | Case | Unassigned for 4 hours → breach flagged, managers alerted |
| `RT_PartUsage_Before_SetCost` | Record-triggered, **before** | Service Part Usage | Price frozen at time of use |
| `RT_PartUsage_After_CreateTxn` | Record-triggered, after | Service Part Usage | Usage → Out movement in the ledger |
| `RT_InvTxn_After_AdjustStock` | Record-triggered, after | Inventory Transaction | Movement → stock adjusted, low stock alerted |
| `Quote_Discount_Approval` | Approval Process | Quote | Discount over 10 % needs the manager |

## Step 5.0 — Shared groundwork ✅

| Item | What it is |
|---|---|
| Custom Label `Flow_Admin_Email` | The fault handler's recipient, editable without touching a Flow |
| `Case_SLA_Breach`, `Low_Stock_Alert` | Custom Notification Types, desktop + mobile |
| `EquipCare Templates` folder | Holds the two email templates |
| `Case SLA Breach`, `Low Stock` | Email templates |
| `Case_SLA_Breach_Alert`, `Low_Stock_Alert` | Email alerts, addressed to **public groups** not named people — the person in the job changes, the group does not |
| `SF_Log_Flow_Fault` | The reusable fault handler |

**Every** Get, Create, Update and Action element in every Flow has a fault path wired to `SF_Log_Flow_Fault`, which emails the admin the Flow name, the record Id and the error. Without one, a user sees a raw "An unhandled fault has occurred" and you learn nothing.

## Flow 1 — Closed Won creates the machine ✅ tested

Test run ([`scripts/apex/test_flow1_closed_won.apex`](../scripts/apex/test_flow1_closed_won.apex)):

```
T1 machines before: 20
T2 machines after : 21  (expect 21)
T3 Source_Machine__c linked back: true
T4 machine IM-0023 code=EQ-2024 seq=2024 customer=Sunrise Manufacturing
   model=ABC AirMax 500 value=950000.00 health=Healthy
T5 commissioning tasks: 1 -> Commission and register serial number due 2026-12-16
T6 machines after re-save: 21  PASS no duplicate
```

T6 is the one that matters most. "Only when a record is updated to meet the condition requirements" is what stops every later edit of a won Opportunity from creating another machine.

T4 shows **two** Flows working together: the first creates the machine, and `RT_Machine_Assign_Code` then builds `EQ-2024` from the auto-number. They are separate because `Machine_Seq__c` only receives its value when the record is saved, so the code can only be built after the save — blueprint fix 8.

## Flow 2 — The two 90-day renewal Flows ✅ deployed and scheduled

Both are Active with cron jobs registered:

```
SCH_AMC_Renewal_90Day-1        WAITING  2026-12-02T20:30:00Z
SCH_Warranty_Renewal_90Day-1   WAITING  2026-12-02T20:30:00Z
```

20:30 UTC is **02:00 India time**, exactly as the guide specifies.

**Blueprint fix 6 in action.** The original rule was "ends in exactly 90 days", which loses a renewal forever if the job fails for one night and duplicates if it runs twice. These ask *"ends within the next 90 days AND not yet handled"* and then tick `Renewal_Opp_Created__c` / `Warranty_Renewal_Opp_Created__c`. Safe to re-run, safe to miss a night.

The window test sits in a **Decision**, not the Start filter, because Start filters take fixed values rather than "today plus 90" — and on the warranty Flow, `Warranty_End_Date__c` is a formula field, which a Start filter cannot evaluate at all.

> ⏳ **One element deliberately missing.** The guide's step 5 of this Flow calls the invocable Apex action **Calculate AMC Price**, which does not exist until Part 6, and says to "build the Flow after Part 6, or leave this element for Week 5". So the Flows currently create the renewal Opportunity and the draft Quote but leave `Proposed_Amount__c`, the Opportunity Amount and `Renewal_Priority_Score__c` unset. Part 6 adds the pricing action and those three assignments.

## Flow 3 — Cases to the queue, then escalate ✅ tested both ways

**Queue assignment.** Two Cases created by API:

```
SLA TEST unassigned  owner=Unassigned Service Cases  prefix=00G
SLA TEST assigned    owner=Unassigned Service Cases  prefix=00G
```

Both land in the queue. The `00G` prefix is the point: every Group and Queue Id starts `00G`, every User Id starts `005`, which is how the escalation later tells "unassigned" from "assigned". This runs **before save**, so it costs no extra DML.

**Escalation.** One Case was left in the queue, the other reassigned to a user. After the scheduled path ran:

```
CaseNumber  Subject              Owner                      SLA_Breached__c
00001039    SLA TEST assigned    PRATHURU MANASWINI         false
00001038    SLA TEST unassigned  Unassigned Service Cases   true
```

That is the rule proven in both directions — it fires on the Case nobody picked up, and leaves alone the one that was assigned in the meantime. The test ran with the offset temporarily set to **5 minutes**, as the guide suggests; it has since been **put back to 4 hours** and redeployed.

> 📌 **Timing note for your demo.** The scheduled path did not run at exactly 5 minutes — it fired around **14 minutes** after the Cases were created. Salesforce queues scheduled paths and runs them on its own cadence, and Developer orgs are not prioritised. Do not stand in front of an audience expecting it to the second; set it up before the demo and come back to it.

## Flow 4 — The stock ledger ✅ tested

The design makes the **Inventory Transaction the single source of truth** for stock. A usage creates an Out movement; any movement — including a restock In from the Part 7 LWC — adjusts the part. One stock rule, one place.

Test on SP-019 Vacuum Gasket (stock 2, reorder 8):

| Step | Result |
|---|---|
| Use 1 unit on a visit | `Unit_Cost_At_Use__c` = **₹1,950**, frozen from the part — blueprint fix 7 |
| | `Total_Cost__c` = **1,950** (same-object formula) |
| | Ledger gained an **Out, qty 1** |
| | Stock **2 → 1** |
| Restock In of 5 | Stock **1 → 6** |
| Further Out of 1 | Stock **6 → 5**, then **5 → 4** |
| Low stock reached | Task **"Restock Vacuum Gasket"**, priority High, due **2026-12-05** (today + 3) |

All test data was removed afterwards and SP-019 reset to 2, so Part 4's verification numbers still hold.

> **Honest limitation for the viva.** Flows process records one at a time. If two usages of the same part are saved in one bulk operation, both read the old quantity and one subtraction is lost. In normal use — one usage per save — it is exact. `InventoryService` in Part 6 validates stock before each insert, and its 200-record test shows how the aggregated case is handled in code.

## Approval Process — Quote discount over 10 % ✅

| Setting | Value |
|---|---|
| Entry criteria | `Quote.Discount` greater than 10 |
| Approver | **Manager** via the user hierarchy — works for any number of sales people and needs no maintenance when managers change |
| On submission | Status → **Needs Review**, record locked (`recordEditability = AdminOnly`) so the discount cannot be changed after submission |
| On approval | Status → **Approved**, unlocked |
| On rejection | Status → **Denied**, unlocked, final rejection |

> **Waiting on Part 8.** The approver is the submitter's Manager field, which is empty until the persona users exist. Part 8 sets the Sales Executive's Manager to the Service Manager. Until then, submitting for approval will fail for want of an approver.

### Correction, found while writing the demo runsheet

This approval process was marked done here, and Part 12's week-3 gate claimed it routed to
the Manager. **Neither was true.** It had never been submitted once in the life of the
project - `ProcessInstance` was empty - and as built it could not be.

The entry criteria read **`Quote.Discount`**. That standard field is a read-only roll-up of
the discounts on **QuoteLineItem** records, and this project prices AMC renewals in the
custom `Proposed_Amount__c` with no price book and no quote line items anywhere. So
`Quote.Discount` was permanently `0`, the criteria `greater than 10` could never be met,
and no record ever entered the process. It was deployed, active and unreachable - which is
why nothing ever complained.

| | Before | After |
|---|---|---|
| Entry criteria field | `Quote.Discount` (read-only roll-up, always 0) | `Quote.Discount_Percent__c` (custom Percent, writeable) |
| Times ever submitted | 0 | proved end to end |

The new field follows the pattern this object already uses for money, and field-level
security is granted in the Sales Executive, Service Manager and Executive permission sets.
`scripts/apex/part5_prove_approval.apex` proves the whole chain and reverts everything it
touches:

```
== submit success: true, instance status: Pending
== status after submit: Needs Review   expect Needs Review
== routed to: <the submitter's manager>
== approve success: true, instance status: Approved
== status after approve: Approved      expect Approved
```

**The lesson, and it is the same one Part 9 learned about the dashboard:** deploying a
component is not the same as exercising it. An approval process reports no error when its
criteria can never be true. Nothing fails; nothing happens. The only honest test is to
submit a record and watch where it goes.

---

## What this part cost, and the eight things worth remembering

Part 5 took far more deploy cycles than it should have. Every one of these is a real finding, and most are not in the guide.

**1. Salesforce deployments are atomic.** This caused the most confusion. Several components appeared to "deploy successfully" and then were simply not in the org. The reason: if *any* component in a deployment fails, the **whole deployment rolls back** — including the ones that reported success. A deploy of twelve components where one Flow fails leaves you with zero of the twelve. Deploy in small, dependency-ordered batches and verify, rather than firing the whole folder at the org.

**2. The Send Email action's recipient parameter is `emailAddresses`.** Not `emailAddressesCommaSeparated`. Guessing cost four failed deploys; the org answered it in one call:

```powershell
sf api request rest "/services/data/v62.0/actions/standard/emailSimple"
```

That endpoint returns the exact input schema of any invocable action. Use it rather than guessing.

**3. Dependency order is strict and unforgiving.** Email **folder** → email **templates** → email **alerts** → the Flows that call them. A Flow referencing an alert that does not exist fails with "We can't find the action", which looks like a Flow problem but is a sequencing problem.

**4. `TEXT()` is invalid on an Id field** in a Flow formula — Ids are already text. `BEGINS({!$Record.OwnerId}, "00G")` works; wrapping it in `TEXT()` does not.

**5. `CustomNotificationType` has no `email` or `slack` elements.** Only `customNotifTypeName`, `desktop`, `mobile` and `masterLabel`.

**6. A Task's `WhatId` requires Allow Activities on the target object.** The restock Task silently failed to appear until Allow Activities was enabled on `Spare_Part__c`. The symptom is misleading: the Flow succeeds, the branch runs, and no Task appears.

**7. Order the visible outcome first.** The low-stock branch originally ran notification → email → Task. The manager groups are empty until Part 8, the notification action failed, the fault path fired, and the Task never got created. Reordering to **Task first, then alerts** means the demonstrable artifact survives a failure in the optional one.

**8. The Custom Notification Type Id is baked into the Flow.** `customNotifTypeId` stores an org-specific 18-character Id (`0MLg7000001NXcDGAW` here), not a developer name. If this metadata is ever deployed to a different org, those two Ids must be re-pointed.

---

## Checkpoint — end of Part 5

The guide's explicit checkpoint list did not survive PDF extraction (it sits in a table on page 48), so this is measured against each step's own test.

| Item | Status |
|---|---|
| `SF_Log_Flow_Fault` built and every Flow's fault path wired to it | ✅ |
| Flow 1: Closed Won creates a machine with a code, links back, raises a Task, no duplicate on re-save | ✅ tested |
| Flow 2: both scheduled Flows active, running daily at 02:00 IST | ✅ deployed, pricing step deferred to Part 6 |
| Flow 3: new Cases land in the queue | ✅ tested |
| Flow 3: unassigned Case escalates, assigned Case does not | ✅ tested both ways |
| Flow 4: usage freezes price, creates a movement, reduces stock, raises a restock Task | ✅ tested |
| Approval Process active with 10 % entry criteria and manager approver | ✅ deployed |
| All ten Flows Active | ✅ verified by query |

### Carried into Part 6

1. **Add the pricing step to both renewal Flows** — the invocable `Calculate AMC Price`, then set `Proposed_Amount__c`, the Opportunity `Amount` and `Renewal_Priority_Score__c`.
2. **`EngineerAssignmentService` must not filter on `Engineer__r.IsActive`** — four of the five engineers are inactive by design (Part 4).

### Carried into Part 8

3. **Set the Sales Executive's Manager** to the Service Manager, or the Quote approval has no approver.
4. **Add members to the Service Managers and Inventory Managers groups**, or the notifications and email alerts have nobody to reach.
