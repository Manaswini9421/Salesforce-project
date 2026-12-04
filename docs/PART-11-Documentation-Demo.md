# Part 11 — Documentation, demo script and viva preparation

**Goal (guide):** package the project so an evaluator understands it in ten minutes,
watches it work in a twelve-minute demo, and is not surprised by any question.
Evaluation metrics **9** and **10**.

---

## Step 11.1 — The documentation pack

| # | Document | Where it lives |
|---|---|---|
| 1 | Project overview | [below](#step-111a--project-overview-one-page) |
| 2 | Data model (ERD) | [ERD-EquipCare360.md](ERD-EquipCare360.md) and [Part 2](PART-02-Data-Model.md) |
| 3 | Security matrix | [Part 8](PART-08-Security.md), Step 8.4 |
| 4 | Architecture diagram | [below](#step-113--architecture) |
| 5 | Automation catalogue | [below](#step-112--automation-catalogue) |
| 6 | Test report | [Part 10](PART-10-Testing.md) — 89 test runs, 96% coverage |
| 7 | Login As evidence | [Part 8](PART-08-Security.md), Step 8.6 and `screenshots/part8/` |
| 8 | Demo script | [below](#step-114--the-demo-script-about-12-minutes) |
| 9 | Known limitations | [below](#step-116--known-limitations) |

### Step 11.1a — Project overview (one page)

**The problem.** ABC Industrial Machines of Ahmedabad sells industrial machines across
Gujarat, Maharashtra and Rajasthan, then maintains them for years. Sales tracks the sale,
service tracks the breakdown, finance tracks the contract, and nobody tracks the machine.
When a customer rings about EQ-1001 no one person can say what it is, who owns it,
whether it is under warranty, what has gone wrong before, or who fixed it last.

**The solution.** EquipCare 360 follows one machine through its whole life — sold,
installed, under warranty, under an AMC, broken down, repaired with spare parts, and
monitored so it breaks less often — in three layers:

| Layer | What it does |
|---|---|
| **Sales and AMC** | Closed-Won opportunity creates the installed machine; warranty and AMC renewals surface 90 days out; discounts above 10% go to the manager for approval |
| **Service** | Breakdowns route to a queue, a weighted algorithm ranks engineers, visits consume spare parts, stock moves are ledgered, SLA breaches escalate |
| **Intelligence** | Readings score machine health against thresholds held in Custom Metadata; three failures in the window flag the model for quality review; an executive dashboard puts revenue, renewals and failures on one screen |

**The personas.** Executive (everything, read-mostly), Service Manager (all service, all
regions), Service Engineer (own cases and visits only, no financials), Sales Executive
(accounts, opportunities, quotes, AMC), Inventory Manager (parts and stock).

**The scale.** 12 custom objects, 10 Flows, 1 approval process, 14 Apex classes, 4
triggers, 6 Lightning Web Components, 5 permission sets, 5 custom report types, 14
reports, 2 dashboards, 15 test classes.

## Step 11.2 — Automation catalogue

### Flows

| Flow | Trigger | What it does | Why Flow |
|---|---|---|---|
| `RT_Machine_Assign_Code` | Installed Machine, before save | Stamps the EQ-nnnn machine code | Same-record field change — no extra DML |
| `RT_Opp_ClosedWon_Create_Machine` | Opportunity, after save | Creates the installed machine on Closed Won | Record creation an admin can read and change |
| `RT_Case_Before_Assign_Queue` | Case, before save | Routes a new breakdown to the Unassigned Service Cases queue | Owner change on the same record |
| `RT_Case_After_SLA_Escalation` | Case, after save + scheduled path | Escalates a case still unowned after 4 hours | Scheduled paths are a Flow strength |
| `RT_PartUsage_Before_SetCost` | Service Part Usage, before save | Copies the part's unit cost onto the line | Same-record field change |
| `RT_PartUsage_After_CreateTxn` | Service Part Usage, after save | Writes the matching **Out** stock transaction | Ledger row creation |
| `RT_InvTxn_After_AdjustStock` | Inventory Transaction, after save | Adds or subtracts the part's available quantity | Keeps the ledger as the single source of stock movement |
| `SCH_Warranty_Renewal_90Day` | Scheduled | Opens a renewal opportunity 90 days before warranty end | Self-healing: "within 90 days and not yet handled", not exactly 90 |
| `SCH_AMC_Renewal_90Day` | Scheduled | Opens a renewal opportunity 90 days before AMC end | Same |
| `SF_Log_Flow_Fault` | Subflow | Logs and emails a Flow fault | One fault handler reused everywhere |

**Approval:** `Quote.Quote_Discount_Approval` — a discount above 10% locks the quote and
routes to the submitter's **Manager** field, not a hard-coded user.

### Apex

| Class | Kind | What it does | Why Apex, not Flow |
|---|---|---|---|
| `TriggerHandler` | Framework | One trigger per object, no logic in the trigger file | — |
| `SystemAccess` | `without sharing` | The narrow, documented place where system writes happen | Calculated values must be written even when the acting user cannot see the target |
| `MachineThresholdProvider` | Provider | Reads `Machine_Threshold__mdt` with `getAll()` | No SOQL cost; admins change limits without code |
| `MachineHealthService` | Service | Scores a reading 0–100, sets status, raises one preventive case | Algorithmic and must be bulk-safe |
| `MachineFailureService` | Service | Three breakdowns inside the window flag the machine and open a quality review | Counts breakdowns the user may not be able to see |
| `AMCPricingService` | Invocable | Tiered fee plus renewal priority, called from Flow 2 | Arithmetic with tiers and surcharges |
| `EngineerAssignmentService` | Service | Weighted ranking: skill 40, availability 30, location 20, workload 10 | Ranking across four aggregated signals |
| `InventoryService` | Service | Totals a whole save per part before allowing it | A per-record Flow check oversells the shelf |
| `MaintenanceService` | Service | Parts cost and AMC revenue per machine, overdue plan flags | Roll-up summaries cannot cross these relationships |
| `MaintenanceBatch` + `MaintenanceScheduler` | Batch | Nightly pass over every machine, 200 at a time | Fresh governor limits per chunk |
| 5 controllers | `@AuraEnabled` | Feed the six LWCs | — |

### Triggers

`MachineReadingTrigger` (after insert) · `CaseTrigger` (after insert, after update) ·
`ServicePartUsageTrigger` (before insert)

## Step 11.3 — Architecture

Four bands, top to bottom. Simulated IoT readings enter at the **Experience** band — the
Simulate button on the health dashboard — and travel down into **Logic**.

```
┌─ EXPERIENCE ─────────────────────────────────────────────────────────────┐
│  Lightning app "EquipCare 360"                                           │
│  Machine Timeline · Machine Health Dashboard · Engineer Assignment Board │
│  Spare Parts Inventory · Machine QR Code · Machine Scanner               │
│  17 reports · Executive + My Service View dashboards                     │
└──────────────────────────────────────────────────────────────────────────┘
          │  ▲                                  ▲
          │  └─ Simulate IoT reading ───────────┘
          ▼
┌─ AUTOMATION ─────────────────────────────────────────────────────────────┐
│  Record-triggered Flows (machine code, machine creation, case routing,   │
│  SLA escalation, part cost, stock ledger)                                │
│  Scheduled Flows (warranty 90-day, AMC 90-day)                           │
│  Approval Process (quote discount over 10% → Manager)                    │
└──────────────────────────────────────────────────────────────────────────┘
          ▼
┌─ LOGIC ──────────────────────────────────────────────────────────────────┐
│  Apex services: health · failure · pricing · assignment · inventory ·    │
│  maintenance                                                             │
│  Trigger handlers · Batch + Scheduler · Custom Metadata thresholds       │
└──────────────────────────────────────────────────────────────────────────┘
          ▼
┌─ DATA AND SECURITY ──────────────────────────────────────────────────────┐
│  12 custom objects + Account, Contact, Case, Opportunity, Quote          │
│  OWD Private · 5 roles · 3 sharing rules · 5 permission sets · FLS       │
└──────────────────────────────────────────────────────────────────────────┘
```

Being honest about the arrow matters: the readings are **simulated** and the diagnosis is
**rule-based**. That is a strength in the viva, not a weakness — see Step 11.6.

## Step 11.4 — The demo script (about 12 minutes)

> **Superseded by [the demo runsheet](DEMO-RUNSHEET.md).** The table below was written
> before anyone tried to perform it. Three of its scenes could not be performed as
> written - the approval process had never run and could not, Ananya Rao could not have
> submitted it on one free licence, and EQ-1007 arrives already flagged so its reveal was
> over before the scene began. The runsheet has the corrected scenes, real elapsed times,
> a self-scoring sheet and the shelf-life warnings. Keep this table for the narration.

Before starting: run the Step 11.5 reset, log in as System Administrator, open the app in
one window and keep a second ready for Login As. Today's date in the org is **early
December 2026**, so EQ-1001's warranty ends on **31 December 2026** — a few weeks away.

| Min | Scene | What you do | What you say |
|---|---|---|---|
| 0:00 | Introduce | App home and the architecture diagram | "EquipCare 360 connects sales, contracts, service and machine health in one system." |
| 1:00 | Machine 360 | Open **EQ-1001**; show the QR code; open the **Timeline** tab | "Every machine has a QR label and its whole history in one timeline — installation, warranty, contracts, visits, breakdowns." |
| 2:00 | Warranty to AMC | Show the warranty end (31 Dec 2026) and the renewal opportunity the scheduled Flow created; open the AMC quote at **₹60,000** | "The system noticed the warranty ending. The price comes from Apex: ₹10,00,000 × 6% for a machine under two years old." |
| 3:30 | Approval | Login As **Ananya Rao** (Sales Executive), set the quote discount to 12%, submit | "Discounts above 10% need manager approval; the record locks." |
| 4:30 | Approve | Login As **Karan Malhotra** (Service Manager), open and approve | "The approver is the submitter's Manager field, not a hard-coded user." |
| 5:30 | Breakdown and routing | As admin, raise a Breakdown case on **EQ-1009**; open the **Engineer Assignment Board** | "The case lands in a queue. The board ranks engineers: 40% skill, 30% availability, 20% location, 10% workload." Press **Assign**. |
| 7:00 | Repeat failure | On **EQ-1007** (one breakdown already in the data) raise two more | "The third failure inside the window flags the machine and opens a Quality Review for the whole model." Show the flag and the case. |
| 8:30 | Predictive maintenance | Open EQ-1001's **Health** tab; press **Normal**, then **Abnormal** | "Simulated IoT reading. The score falls into the red and a Preventive Maintenance case appears. The thresholds live in Custom Metadata, so an admin changes them without code." |
| 10:00 | Spare parts | Add a Service Part Usage of **SP-014** on a visit; open the **Inventory Desk** | "Using a part writes a stock transaction and reduces stock; the low-stock alert fires." |
| 10:45 | Security proof | Login As **Manaswini Prathuru** (Service Engineer): only her cases, no AMC tab, no dashboard | "Least privilege, enforced by sharing rules and permission sets." |
| 11:30 | Finale | Open the **Executive Dashboard**, then filter by **Region** | "Revenue, renewals due, SLA breaches and repeat-failure models — for one region or all." |

If something fails live, say so calmly, show the matching record in the data, and move on.
Evaluators mark recovery well.

> **Licence note.** This Developer Edition has four Salesforce licences and three are
> taken, so the five personas cannot all be active at once. Before the demo, activate the
> persona you are about to use and deactivate the previous one —
> `scripts/apex/part8_activate_persona.apex` does the rotation. Budget a minute for it
> between the approval scene and the security proof, or rehearse with two personas only.

## Step 11.5 — Reset checklist (before every rehearsal and the final demo)

- [ ] Delete the cases, quotes and extra readings created in the last run (list view filtered on **Created Today**)
- [ ] Run `scripts/apex/demo_reset.apex` and read its READY block: **20** machines, **30** readings, **2** low-stock parts, **4 or 5** AMCs inside 90 days, and **EQ-1005 at 2 breakdowns** so the third fires live. (The old line here said *1 EQ-1007 breakdown* — wrong: the seed loads **three**, and EQ-1007 is meant to arrive already flagged.)
- [x] ~~EQ-1007's `Quality_Review_Flag__c` unticked~~ — **leave it ticked.** It comes from EQ-1007's seeded history and is evidence. The reset clears **EQ-1005**'s flag instead, which is the one that fires live.
- [ ] Re-run the sample-data script with today's date if more than a few weeks have passed, so "next 90 days" is still true
- [x] ~~Engineers' skill records marked available~~ — **do not do this.** ES-0010 (Pooja Mehta, Air Compressor) is seeded unavailable on purpose, so the assignment board's availability weighting is visible. Setting it available flattens the 5:30 scene.
- [ ] Spare part SP-014 stock back to its starting value
- [ ] The persona you open with is the active one
- [ ] Browser zoom 110%, notifications off, two windows ready

## Step 11.6 — Known limitations

Say these before they are asked.

| Limitation | The honest explanation |
|---|---|
| **IoT readings are simulated** | There is no physical sensor. The button inserts a reading; the same path would accept readings from a real integration or Platform Event. |
| **"Predictive" maintenance is rule-based** | Thresholds and weighted scores, not machine learning. It is predictive in the sense of acting before failure, not of learning from history. |
| **Flow race on the same part in one bulk batch** | Two simultaneous usages of the last unit could both pass the check. The Apex stock service or a row lock removes this in production. |
| **QR image from a public service** | The machine code leaves the org in the image URL. Production would bundle a QR library as a static resource. |
| **Developer Edition licence ceiling** | Four Salesforce licences, three taken. The five personas are created inactive and rotated; the Login As evidence was collected one persona at a time, which is why it took five separate sign-ins. |
| **Single currency, single time zone** | INR and IST only, by design. |
| **Two classes sit below 90%** | `TriggerHandler` (76%) and `SparePartsController` (86%). The uncovered lines are trigger contexts no trigger in the project uses, and a `catch` that only fires if the SOQL itself fails. Overall coverage is **96%**. |

## Step 11.7 — Viva questions and strong answers

### Design choices

**1. Why custom objects instead of standard Asset and ServiceContract?**
Asset and ServiceContract come with Service Cloud licences and carry features this project
does not need in a Developer Edition. Custom objects model exactly what the blueprint asks
for, show the data-modelling reasoning, and keep control of field names and relationships.
In production I would evaluate the standard objects first.

**2. Why Master-Detail for readings and visits but Lookup for contracts?**
Dependency and security. A reading has no meaning without its machine, should inherit its
sharing and be deleted with it, and needs roll-up summaries. A contract has a life of its
own — the machine survives if the contract is deleted.

**3. Why a junction object for parts?**
A visit uses many parts and a part is used on many visits. `Service_Part_Usage__c` is the
many-to-many junction, and it carries its own data — quantity and cost at the time.

**4. Why Custom Metadata for thresholds?**
Admins change limits without code or a deployment, the values travel with the metadata in
version control, and `getAll()` does not count as a SOQL query.

### Automation

**5. Flow or Apex?**
Flow for orchestration an admin can read and change — record creation, notifications,
scheduled paths, approvals. Apex where the logic is algorithmic or must be bulk-safe:
scoring, pricing, ranking, the stock check.

**6. Why a before-save Flow for queue routing?**
It changes a field on the same record without a second update, so it is faster and uses
fewer limits.

**7. Why not exactly 90 days for renewals?**
One missed night would lose a renewal forever. "Within 90 days and not yet handled", plus
a flag, is self-healing — a missed run catches up the next night.

**8. Why a trigger handler?**
One trigger per object, no logic in the trigger file, and handlers can be unit-tested and
reused. `TriggerHandlerTest` proves a handler that overrides nothing pays for nothing.

**9. How do you prevent a trigger loop or duplicate cases?**
Duplicate guards: the services check for an existing **open** case of that type before
creating one, and the quality-review path checks the flag before raising a second review.
`MachineHealthServiceTest.abnormalReadingRaisesExactlyOneCase` pins this down.

### Security

**10. Why `with sharing` by default and `without sharing` in one class?**
The default is the user's own view. `MachineFailureService` must count **every** breakdown,
including ones the acting user cannot see, so the system writes go through `SystemAccess`,
which is `without sharing`, narrow, and documented. It takes ids prepared by a
`with sharing` caller and never returns data to the UI.

**11. How do engineers not see each other's cases?**
OWD Private on Case, and all engineers share one role, so neither the role hierarchy nor a
sharing rule opens it sideways. Proved at record level in Part 8.

**12. Where is the financial data protected?**
Field-level security on the cost, profit and fee fields, plus the AMC object being
unavailable to engineers entirely. The timeline component checks
`Schema.sObjectType.AMC_Contract__c.isAccessible()` before it even queries.

**13. Profile versus Permission Set?**
A profile is the base and a user has exactly one; permission sets are additive. I keep
profiles minimal and grant access with sets, so access is easy to audit and a persona is
one assignment.

### Intelligence

**14. Is this AI?**
No, and the project does not claim it. It is rule-based condition monitoring with
transparent thresholds. The architecture is ready for a model: a trained service could
replace `MachineHealthService.score` without changing anything else, because the score is
a pure function of a reading and a threshold — which is exactly why it can be tested by
hand.

**15. How is the engineer score computed?**
40% skill match (level 1–5 ÷ 5), 30% availability (100 free, 60 with one visit today, 30
with two or more, 0 if marked unavailable), 20% location (100 same state, 40 neighbouring,
0 otherwise), 10% workload (100 minus 25 per open case, floored at 0).

**16. How does AMC pricing work?**
Base price × 6% under two years, 8% from two to five, 10% over five, plus ₹5,000 for each
breakdown beyond the first in twelve months.

### Quality

**17. How do you know it works?**
78 unit tests across 12 classes with positive, negative and 200-record bulk cases, 96%
coverage, plus Login As evidence at record level and a rehearsed demo. Three tests push
200 records through the triggers, so "bulk safe" is tested rather than asserted.

**18. What would you do with more time?**
A real device integration through Platform Events, a bundled QR library as a static
resource, per-region sharing rules instead of role-wide ones, and a Flow-to-Apex stock
lock to close the bulk race.

---

## Findings

1. **The demo script in the guide names a persona that no longer exists.** The first
   engineer was renamed from Rakesh Patel to **Manaswini Prathuru** in Part 8; the script
   above uses the real name, and the Part 8 screenshots were retaken to match.

2. **The licence ceiling is a demo problem, not just a build problem.** Four personas are
   deactivated at any moment, so the guide's script — which hops between Ananya, Karan and
   an engineer — needs a rotation step between scenes. That is now written into the script
   rather than discovered live.
