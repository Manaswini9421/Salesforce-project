# Part 6 — Apex programming

**Goal (guide):** write the logic Flows cannot do well — scoring, rolling windows,
per-machine aggregation and nightly batch recalculation. Evaluation metrics **5 (Apex)**
and **6 (Analytical Problem Solving)**.

Org: `orgfarm-b7bf90ecdb-dev-ed` · alias `equipcare` · API 62.0
Source: `force-app/main/default/classes/` and `force-app/main/default/triggers/`
Throwaway scripts: `scripts/apex/part6_*.apex`

---

## What was built

Fourteen classes and three triggers, created in the guide's dependency order and
deployed in a single `sf project deploy start` — **17/17 components, first attempt, no
errors**. (Deploy ID `0Afg700000MDpBKCA1`.)

| # | Class | Sharing | Role |
|---|---|---|---|
| 1 | `TriggerHandler` | `with sharing`, `virtual` | Base class: inspects the Trigger context and calls the matching overridable method |
| 2 | `SystemAccess` | **`without sharing`** | The single audited place that writes derived data in system mode |
| 3 | `MachineThresholdProvider` | `with sharing` | Reads `Machine_Threshold__mdt` with **no SOQL** (`getAll()`), so limits cost nothing |
| 4 | `MachineHealthService` | `with sharing` | Rule-based condition monitoring: ratio → score → status → preventive Case |
| 5 | `MachineFailureService` | **`without sharing`** | 3 breakdowns in the rolling window → quality flag + Quality Review Case |
| 6 | `MachineReadingTriggerHandler` | `with sharing` | after insert → `assessReadings` |
| 7 | `CaseTriggerHandler` | `with sharing` | after insert / after update → `MachineFailureService.evaluate` |
| 8 | `ServicePartUsageTriggerHandler` | `with sharing` | before insert → `InventoryService.validateStock` |
| 9 | `AMCPricingService` | `with sharing` | `@InvocableMethod` — tiered fee + renewal priority score |
| 10 | `EngineerAssignmentService` | `with sharing` | Weighted ranking, store, and one-click assign |
| 11 | `InventoryService` | `with sharing` | Bulk-safe stock block and restock |
| 12 | `MaintenanceService` | `with sharing` | Per-machine financials and overdue plan flags |
| 13 | `MaintenanceBatch` | `with sharing` | `Database.Batchable`, chunks of 200 |
| 14 | `MaintenanceScheduler` | `with sharing` | `Schedulable` wrapper for the nightly run |

Triggers — one per object, each a single line: `MachineReadingTrigger` (after insert),
`CaseTrigger` (after insert, after update), `ServicePartUsageTrigger` (before insert).

**Why those event types.** `after insert` for readings and Cases, because the record must
already exist for the service to query it with its related data. `before insert` for part
usage, because `addError` can only block a save *before* the record is written.

### The two deliberate `without sharing` exceptions

Both carry a comment in the file saying why, which is the answer expected in the viva:

- **`SystemAccess`** — health records, quality flags and preventive Cases must be written
  even when the user who caused them (a Service Engineer logging a reading) has no edit
  access to those records. Every method is narrow, takes ids prepared by a `with sharing`
  caller, and returns nothing to the UI.
- **`MachineFailureService`** — the failure count must see *every* breakdown Case. Under
  normal sharing an engineer would only count the Cases they can read, and the machine
  would never reach three.

---

## Step 6.12 — the catch-up batch run

The sample data was loaded in Part 4, before any of these triggers existed, so nothing had
ever been assessed. One run catches everything up:

```
Database.executeBatch(new MaintenanceBatch(), 200);
```

Job `707g700001G48gSAAR` — **Completed, 1/1 batches, 0 errors**.

Every row of the guide's expected table matches:

| Check | Expected | Actual |
|---|---|---|
| `SELECT COUNT() FROM Machine_Health__c` | 10 | **10** ✅ |
| EQ-1004 and EQ-1009 | Critical | **Critical** ✅ |
| EQ-1006 | Warning, no new Case | **Warning (score 63), no new Case** ✅ |
| Preventive Maintenance Cases | New open Cases on EQ-1004 and EQ-1009 | **00001041 (EQ-1004), 00001040 (EQ-1009)**, both High/New ✅ |
| EQ-1007 | `Quality_Review_Flag__c` checked + Quality Review Case | **flag true, Case 00001042**, model *ABC PrecisionCNC 200* ✅ |
| EQ-1005 (two breakdowns) | Not flagged | **not flagged** ✅ |

Health scores produced by the batch:

| Machine | Score | Risk | Reason |
|---|---|---|---|
| EQ-1009 | 2 | Critical | Vibration 6.20 vs limit 4.5 |
| EQ-1004 | 32 | Critical | Temperature 102.5 vs limit 95.0 |
| EQ-1003 | 63 | Medium | Temperature 72.0 vs limit 85.0 |
| EQ-1006 | 63 | Medium | Temperature 76.5 vs limit 90.0; Vibration 3.40 vs limit 4.0 |
| EQ-1010 | 70 | Medium | Temperature 68.0 vs limit 85.0 |
| EQ-1007 | 72 | Low | All readings within normal range |
| EQ-1002, EQ-1005 | 74 | Low | All readings within normal range |
| EQ-1001, EQ-1008 | 76 | Low | All readings within normal range |

`MaintenanceService.refreshMachineFinancials` also populated `Total_AMC_Revenue__c` on the
ten machines that hold contracts, and `flagOverduePlans` flagged **2** maintenance plans.
`Total_Parts_Cost__c` is 0 across the board because the Part 4 dataset contains no Service
Visits or Part Usage yet — those arrive with the Part 7 demo.

### The nightly schedule

```
System.schedule('EquipCare Nightly Maintenance', '0 0 1 * * ?', new MaintenanceScheduler());
```

Registered and `WAITING`, next fire **19:30 UTC = 01:00 India time** (see finding 5).

---

## Step 6.13 — manual tests

### Health, live

`scripts/apex/part6_test_health_live.apex` inserts one abnormal reading on EQ-1001 and
lets the trigger do the rest:

```
Before: EQ-1001 (Air Compressor) status Healthy
After:  status Critical, score 15, risk Critical,
        reason Temperature 104.0 vs limit 95.0; Vibration 8.90 vs limit 7.1
Case 00001043 / High / New / Preventive maintenance required - EQ-1001
```

**Exactly the guide's expected result** — Critical, score about 15, open Preventive Case.
Worked by hand: vibration 8.9 against a limit of 7.1 is a ratio of 1.2535, which is the
worst of the two, so `40 − (0.2535 × 100) = 14.6`, rounding to 15.

`part6_test_health_cleanup.apex` then deletes the reading and the Case and re-scores from
the real latest reading, restoring EQ-1001 to **Healthy, 76** with its original 3 readings.
That keeps the Part 11 demo's "Healthy → Critical" moment intact and leaves the Part 4
counts untouched.

### Smart assignment, ranked

`scripts/apex/part6_test_assignment.apex` ranks every open Breakdown Case:

```
--- Case 00001030 on EQ-1005 (Industrial Pump, Maharashtra)
Sanjay Kulkarni = 100.00 | Skill 100, availability 100, location 100, workload 100
Manaswini Prathuru    =  80.00 | Skill  80, availability 100, location  40, workload 100
Vikram Singh    =  72.00 | Skill  80, availability 100, location   0, workload 100
Neha Joshi      =  60.00 | Skill   0, availability 100, location 100, workload 100
Pooja Mehta     =  18.00 | Skill   0, availability   0, location  40, workload 100

--- Case 00001028 on EQ-1007 (CNC Machine, Maharashtra)
Neha Joshi      = 100.00 | Skill 100, availability 100, location 100, workload 100
Vikram Singh    =  64.00 | Skill  60, availability 100, location   0, workload 100
Sanjay Kulkarni =  60.00 | Skill   0, availability 100, location 100, workload 100
Manaswini Prathuru    =  48.00 | Skill   0, availability 100, location  40, workload 100
Pooja Mehta     =  34.00 | Skill  40, availability   0, location  40, workload 100
```

The guide's worked example reads *"Sanjay wins even with lower skill because he is
local"*. It reproduces here on EQ-1005: **Manaswini Prathuru and Vikram Singh both hold skill 4
on Industrial Pumps and both score 80 on skill, yet Manaswini beats Vikram 80 to 72 purely
because Gujarat neighbours Maharashtra while Rajasthan does not.** That 8-point gap is the
location weight doing its job, and it is the cleanest way to explain weighted scoring in
the viva.

Pooja Mehta scores 0 on availability because one of her skill rows has
`Is_Available__c = false`, which the service treats as "unavailable for everything".

**All five engineers appear in the ranking**, which is the Part 4 constraint being
honoured: four of the five engineer users are deactivated to stay inside the Developer
Edition licence ceiling, so `EngineerAssignmentService` deliberately does **not** filter on
`Engineer__r.IsActive`. The class carries that as a comment so it is not "tidied up" later.

### Stock block (the third trigger)

`scripts/apex/part6_test_inventory_block.apex`, run inside a savepoint and rolled back, on
SP-019 *Vacuum Gasket* with 2 in stock:

| Case | Result |
|---|---|
| One line asking for 3 | **blocked** — *Not enough stock for Vacuum Gasket: requested 3, available 2. Ask the Inventory Manager to restock.* |
| Two lines in one save, 2 + 1 | **blocked** — the two lines are fine apart but total 3 together |
| One line asking for 1 | **allowed** |

The middle case is the point of the design: `validateStock` totals the request **per part
across the whole batch** before comparing to stock. A per-record check would let those two
lines through and drive stock negative.

### Pricing

`scripts/apex/part6_test_pricing.apex`:

| Machine | Base price | Age tier | Breakdowns (12m) | Surcharge | Annual fee | Priority |
|---|---|---|---|---|---|---|
| EQ-1001 | ₹10,00,000 | Standard, 6% | 1 | — | **₹60,000** | 28 |
| EQ-1005 | ₹4,20,000 | Standard, 6% | 2 | ₹5,000 | ₹30,200 | 20 |
| EQ-1007 | ₹22,80,000 | Standard, 6% | 3 | ₹10,000 | ₹1,46,800 | 51 |
| EQ-1009 | ₹22,80,000 | Standard, 6% | 0 | — | ₹1,36,800 | 48 |

**EQ-1001 prices at exactly ₹60,000**, the number the demo quotes (see finding 2).

---

## The Part 5 carry-over: pricing inside the renewal Flows

Both scheduled Flows now call the invocable action, inserted between **Get Account** and
**Create Renewal Opp**:

```
Start → In Window → (Get Machine) → Get Account → Calculate AMC Price
      → Create Renewal Opp → Create Draft Quote → Mark Handled
```

| Flow | `machineId` input | What the outputs feed |
|---|---|---|
| `SCH_Warranty_Renewal_90Day` | `$Record.Id` | Opportunity `Amount`, Quote `Proposed_Amount__c` |
| `SCH_AMC_Renewal_90Day` | `Get_Machine.Id` | Opportunity `Amount`, Quote `Proposed_Amount__c`, and `Renewal_Priority_Score__c` back onto the AMC Contract |

The action element carries a fault connector to `SF_Log_Flow_Fault` like every other
failable element in the project, and `storeOutputAutomatically`, so the outputs are
referenced as `{!Calculate_Price.annualFee}` and `{!Calculate_Price.priorityScore}`.

The warranty Flow has nowhere to put the priority score — `Renewal_Priority_Score__c` lives
on `AMC_Contract__c`, and a machine still under warranty has no contract yet. Only the AMC
Flow writes it.

### Tested end to end, not just deployed

Both Flows were temporarily rescheduled to fire a few minutes ahead (the same technique
used for the SLA offset in Part 5), allowed to run for real, and then restored to 02:00 IST.
They produced eight priced renewals between them:

| Opportunity | Type | Amount | Quote | Proposed Amount |
|---|---|---|---|---|
| Warranty Renewal - EQ-1001 | Warranty Renewal | **₹60,000** | AMC Quote - EQ-1001 | **₹60,000** |
| Warranty Renewal - EQ-1002 | Warranty Renewal | ₹1,36,800 | AMC Quote - EQ-1002 | ₹1,36,800 |
| Warranty Renewal - EQ-1003 | Warranty Renewal | ₹99,000 | AMC Quote - EQ-1003 | ₹99,000 |
| Warranty Renewal - EQ-1017 | Warranty Renewal | ₹46,800 | AMC Quote - EQ-1017 | ₹46,800 |
| AMC Renewal - EQ-1003 | AMC Renewal | ₹99,000 | AMC Quote - EQ-1003 | ₹99,000 |
| AMC Renewal - EQ-1004 | AMC Renewal | ₹60,000 | AMC Quote - EQ-1004 | ₹60,000 |
| AMC Renewal - EQ-1005 | AMC Renewal | ₹30,200 | AMC Quote - EQ-1005 | ₹30,200 |
| AMC Renewal - EQ-1007 | AMC Renewal | ₹1,46,800 | AMC Quote - EQ-1007 | ₹1,46,800 |

And all four AMC contracts in the window received their renewal priority:

| Contract | Machine | Renewal Priority Score |
|---|---|---|
| AMC-0003 | EQ-1007 | 51 |
| AMC-0000 | EQ-1003 | 38 |
| AMC-0001 | EQ-1004 | 28 |
| AMC-0002 | EQ-1005 | 20 |

EQ-1007 ranks first for renewal, which is the intended behaviour: it is the highest-value
contract *and* the machine with three breakdowns, so it is both the most lucrative and the
most at risk of being lost.

To re-run this live in the demo, untick `Warranty_Renewal_Opp_Created__c` on the machine
(or `Renewal_Opp_Created__c` on the contract) and delete the Opportunity and Quote.

---

## Findings and deviations

Eight things worth recording, most of them absent from the guide.

**1. The dataset's EQ-1009 is not the guide's EQ-1009.** The guide's Step 6.13 worked
example describes EQ-1009 as an Air Compressor in Mumbai, Maharashtra, and predicts Sanjay
92 / Manaswini 88 / Neha 84. This project's dataset was generated from the guide's written
*spec* because the sample zip was not available (Part 4), and the spec only required
"EQ-1009 with a critical vibration" — which it has. Here EQ-1009 is a CNC Machine in
Rajasthan with no open breakdown, so those three numbers cannot reproduce. The ranking
logic is unchanged and the same lesson is visible on EQ-1005, shown above.

**2. The model's list price had to be ₹10,00,000, not ₹9,50,000.** `Base_Price__c` on
`MM-AC500` was generated as 9,50,000 to mirror EQ-1001's sale value, which priced the
renewal at ₹57,000 instead of the ₹60,000 the guide quotes throughout. The two fields mean
different things — `Base_Price__c` is described in Part 2 as the *list price used in
quotes*, while `Sale_Value__c` is what that machine actually sold for — so a list price of
₹10,00,000 and a sale at ₹9,50,000 is coherent, and ₹10,00,000 is also what the guide's own
Part 10 test fixture uses. Changed in `scripts/data/make_equipcare_data.py`,
`data/03_machine_models.csv` and the org.

**3. Bulk API CSVs must have uniform line endings.** Editing
`data/03_machine_models.csv` with `sed -i` on Windows rewrote one line with a bare LF while
the rest kept CRLF. The upsert failed with

> `ClientInputError : LineEnding is invalid on user data. Current LineEnding setting is CRLF`

which names the setting but not the offending row. Normalising the whole file back to CRLF
fixed it. Worth knowing before editing any of the ten CSVs by hand.

**4. `MachineFailureService` needed a null guard the guide omits.** The guide builds the
Quality Review Case description with `m.Machine_Model__r.Name` directly. Apex throws a
`NullPointerException` on a null relationship, so any machine with no model would break the
whole failure evaluation — including the nightly batch. Added a guard that falls back to
`'unknown'`. This is the only functional change made to the guide's code.

**5. `System.schedule` uses the *running user's* timezone, not the org's.** The first
schedule of `'0 0 1 * * ?'` registered a next fire time of **09:00 UTC**, which is 01:00
*Pacific*, not 01:00 India. The cause: Part 1 set the **org default** to Asia/Kolkata and
en_IN, but the admin user predates that change and was still on America/Los_Angeles and
en_US — new users such as Manaswini Prathuru had picked up the India defaults correctly, which is
what made the gap easy to miss. The admin user was switched to Asia/Kolkata / en_IN and the
job re-registered; it now fires at **19:30 UTC = 01:00 IST**. This also means every record
page, date and currency in subsequent screenshots renders in Indian format, which Part 1's
checkpoint asked for.

**6. A scheduled Flow's `startTime`, by contrast, *is* read in the org default timezone.**
Setting `<startTime>20:00:00.000Z</startTime>` produced a `CronTrigger.NextFireTime` of
14:30 UTC — 20:00 IST. So the two scheduling mechanisms disagree about whose timezone
wins, and the `Z` suffix in the Flow metadata is misleading. Always confirm against
`CronTrigger.NextFireTime` rather than trusting the metadata.

**7. The Quality Review Case carries the model, not just the machine.** Case 00001042
links to *ABC PrecisionCNC 200*, which is the entire point of the rule: three failures on
one machine are a maintenance problem, but three failures across several machines of the
same model are a batch defect. The `Machine_Model__c` lookup on Case added in Step 6.1 is
what makes that query possible.

**8. The stock check is bulk-safe by construction.** See the middle row of the stock table
above. This is the "block zero-stock part usage" upgrade from the blueprint, and the
two-lines-in-one-save case is the part that a reviewer will probe.

**9. Scheduled Flows in a Developer org fire several minutes late.** Both Flows were
registered with a `NextFireTime` of 14:30 UTC and were still `WAITING` at 14:31; they moved
to `ACQUIRED` at about 14:37 and completed shortly after. Nothing was wrong. The lesson is
not to conclude a scheduled Flow is broken until its `CronTrigger.State` has left
`WAITING` — checking the created records alone is misleading.

**10. `Proposed_Amount__c` was never on the Quote page layout.** Part 2 created the field
and Part 3 rebuilt only the Installed Machine, Case and Service Visit layouts, so Step
6.8's instruction to *"read the Quote's Proposed Amount"* could not actually be followed in
the UI. `Proposed_Amount__c` and `Source_AMC__c` were added to `Quote-Quote Layout`. Both
the deployed layout (confirmed by retrieving it back) and field-level security (confirmed by
querying `FieldPermissions`) are correct, but Lightning kept serving a cached layout to the
signed-in session, so the fields did not appear during this session. The value itself is
confirmed by SOQL and is visible as the standard `Amount` on the renewal Opportunity.

**11. Flow Builder works in Claude's in-app browser.** Schema Builder, Lightning App
Builder and Flow Builder all froze the Chrome renderer throughout Parts 2–5, which is why
every Flow and FlexiPage in this project was authored as metadata. All of them render
normally in the Claude desktop app's browser pane, which is a separate browser with its own
profile. That does not change the metadata-first approach — it is faster and version
controlled — but it does mean the builders are available for inspection and screenshots.

---

## Screenshots

In `docs/screenshots/part6/`:

| File | Shows |
|---|---|
| `6.1` / `6.2-apex-classes-list*.jpg` | All 14 classes, API 62.0, Active |
| `6.3-apex-triggers.jpg` | Three triggers, one per object |
| `6.4-scheduled-jobs-nightly-0100-IST.jpg` | `EquipCare Nightly Maintenance` next run 03/12/2026 **1:00 am**, plus both Scheduled Flows |
| `6.5-renewal-opportunity-EQ-1001-60000.jpg` | Renewal Opportunity, **Amount ₹60,000.00** |
| `6.6-EQ-1009-critical-health.jpg` | EQ-1009 Health Status **Critical**, three readings ending in vibration 6.20, Total AMC Revenue populated by the batch |
| `6.7-quality-review-case-EQ-1007.jpg` | Case 00001042 with the model named in the description |
| `6.8-EQ-1007-quality-review-flag.jpg` | Quality Review Flag ticked — and the Part 3 Dynamic Forms visibility rule revealing the section |
| `6.9-apex-jobs-batch-completed.jpg` | Batch Apex **Completed, 1/1 batches, 0 failures** |
| `6.10-flow-calculate-amc-price-wired.jpg` | Flow canvas with **Apex Action: Calculate AMC Price** and every element's fault path |

---

## Checkpoint — end of Part 6

- [x] All classes and three triggers deploy without errors — 17/17, first attempt
- [x] One batch run produced the expected results in Step 6.12 — all six checks match
- [x] The live reading test produced a Critical status and a Preventive Case — score 15
- [x] Ranked output matches the worked example — same trade-off, different machine (finding 1)
- [x] Nightly job scheduled — `EquipCare Nightly Maintenance`, 01:00 IST
- [x] Committed to Git before writing LWCs

Tests for these classes are written in Part 10, per the guide's own schedule.
