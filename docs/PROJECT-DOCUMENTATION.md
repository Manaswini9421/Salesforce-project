# EquipCare 360 — Salesforce CRM Project Documentation

*Completed against the* Salesforce CRM Project Documentation Guidelines *template. Every
figure in this document is a screenshot taken from the live Developer Edition org, and every
number was read back out of that org rather than assumed.*

| Item | Details |
|---|---|
| Project | **EquipCare 360** — Industrial Equipment Service and Maintenance CRM |
| Learner name and ID | *[your name and learner ID]* |
| Batch and trainer | *[batch, trainer name]* |
| Submission date | *[DD Month YYYY]* |
| Developer Edition org | `https://orgfarm-b7bf90ecdb-dev-ed.develop.my.salesforce.com` |
| Git repository | `https://github.com/Manaswini9421/Salesforce-project` |
| Demo video (unlisted) | *[not yet recorded — see the gap register, section 10]* |

**Declaration:** this work is my own and all sources are listed in the Appendix. *[name, date]*

> **A note on the template.** The guidelines list four project titles (VoltCare 360,
> PropNest Realty 360, CampusConnect 360, MediBook 360). This build follows the
> **EquipCare 360** brief. If your batch expects one of the four listed names, confirm with
> your trainer before submitting — the structure below maps to the template section by
> section regardless.

> **Read section 10 before you submit.** It is an honest register of what this org does and
> does not contain. Several milestones in the template were never built, and the document
> says so rather than claiming them.

---

## 1. Project Overview

**ABC Industrial Machines** is an Ahmedabad manufacturer that sells industrial equipment —
CNC machines, air compressors, hydraulic presses, industrial pumps and vacuum dryers — to
factories across Gujarat, Maharashtra and Rajasthan, and then services that equipment for
the rest of its life. Before EquipCare 360 the sale lived in one system, the warranty in a
spreadsheet, and the service history in the engineers' heads. EquipCare 360 is the single
system that follows a machine from the day it is sold to the day it is replaced: who bought
it, what it is worth, when its warranty lapses, which contract covers it, every fault it has
ever had, every part ever fitted and how healthy it is today.

**Key features:** machine lifecycle tracking with a QR-labelled 360° timeline; automated
warranty-to-AMC renewal with Apex pricing; skills-based engineer assignment with SLA
escalation; and rule-based predictive maintenance driven by simulated IoT readings.

## 2. Objectives

The CRM exists to stop revenue and reputation leaking through the gaps between selling a
machine and looking after it. Every objective below is measurable inside the org today.

- **Never miss a renewal.** Two scheduled Flows look 90 days ahead at warranties and AMC
  contracts and raise a renewal Opportunity with an Apex-calculated price. *Business value:*
  recurring service revenue stops depending on somebody remembering.
- **Get the right engineer to the right machine, fast.** Cases route to a queue, escalate if
  unassigned after four hours, and are ranked by a weighted score across skill, availability,
  location and workload. *Business value:* shorter downtime for the customer and a defensible
  reason for every assignment.
- **See a failure before the customer reports it.** Machine readings are scored against
  thresholds held in Custom Metadata; a third breakdown inside 90 days flags the machine and
  opens a quality review for the whole model. *Business value:* preventive visits instead of
  emergency ones, and early warning of a design fault.
- **Show each person only their own work.** Private org-wide defaults, a five-level role
  hierarchy, three sharing rules and five persona permission sets mean an engineer sees their own
  cases and nothing else. *Business value:* customer commercial data stays with the people
  who need it.

## 3. Requirement Analysis and Scope

**Business requirements.** Sales needs to know which machines are coming off warranty and
what the renewal is worth. Service needs faults to reach a qualified engineer without a
manager triaging every one by hand, and needs the SLA clock to be enforced rather than
remembered. Inventory needs stock to fall automatically when a part is fitted and to be
warned before a part runs out. Management needs one view of revenue, renewals, SLA breaches
and repeat-failure models by region. Everyone needs to be prevented from seeing commercial
data that is not theirs.

**Scope.** *In scope:* the machine lifecycle from Closed Won to decommissioning; AMC
contracts, quoting and discount approval; case routing, escalation and engineer assignment;
spare-part consumption and stock; machine health scoring and preventive maintenance;
reporting and an executive dashboard; a five-persona security model. *Out of scope:*
integration with a real IoT gateway (readings are simulated), payments and invoicing,
multi-currency and multi-time-zone operation, a customer-facing portal, and field-service
scheduling or route optimisation.

**Personas and licence plan.** The org has **4 Salesforce licences and 3 are permanently
used**, which shaped the whole security exercise: the five personas cannot all be active at
once, so they were created inactive and rotated one at a time.

| Persona | Test user | Role | Permission set |
|---|---|---|---|
| System Administrator | PRATHURU MANASWINI | — | System Administrator profile |
| Service Engineer | Manaswini Prathuru | Service Engineer | `EquipCare_Service_Engineer` |
| Service Manager | Karan Malhotra | Service Manager | `EquipCare_Service_Manager` |
| Sales Executive | Ananya Rao | Sales Executive | `EquipCare_Sales_Executive` |
| Inventory Manager | Divya Menon | Inventory Manager | `EquipCare_Inventory_Manager` |
| Executive | Rohan Gupta | Executive | `EquipCare_Executive` |

**Data model.** Twelve custom objects plus Account, Contact, Case, Opportunity and Quote.
`Installed_Machine__c` is the hub: everything that happens to a machine hangs off it, with
Master-Detail where the child has no independent life (readings, visits, part usage) and
Lookup where it does (contracts, cases).

**Security model.** Org-wide defaults are Private on the four objects that carry commercial
or personal weight and Public Read Only on reference data. A five-level role hierarchy rolls
access upward, three sharing rules open specific slices sideways, and five persona permission sets —
**no profile was cloned** — grant object and field access additively.

**Figure 3-1 — ERD from Schema Builder**

![Schema Builder ERD](screenshots/part2/step-2.15b-schema-builder-erd-1.jpg)

A hand-drawn, readable version of the same model is in [`ERD-EquipCare360.md`](ERD-EquipCare360.md).

**Figure 3-0 — org foundation: India / INR / IST, and My Domain**

![Company information](screenshots/part1/step-1.1-company-information-india-inr-ist.jpg)

![My Domain](screenshots/part1/step-1.2-my-domain.jpg)

The org is single-currency INR and single-time-zone IST by design, which is why every figure
in this document shows rupees and IST timestamps. My Domain is enabled, which Lightning Web
Components require.

**Figure 3-2 — User licences in Company Information**

![User licences](screenshots/part1/step-1.3a-user-licenses.jpg)

This is the constraint that drove the persona rotation: four Salesforce licences, three
already consumed.

---

## 4. Implementation by Epic

---

### Epic A — Data Modelling and Relational Database Design (10 marks)

**User stories covered:** US-01 to US-12 (machine, customer, contract, fault, part, reading,
visit, engineer, allocation, plan, health, model).

#### A.1 Objects and tabs

Twelve custom objects, each with a purpose that a business person would recognise. Record
names are auto-numbers where the record is an event (`SV-0000`, `MR-0000`) and text where a
human names it (`Machine_Code__c` such as `EQ-1001`).

| Object | Purpose | Records today |
|---|---|---|
| `Installed_Machine__c` | One physical machine at a customer site | 20 |
| `Machine_Model__c` | The product catalogue entry it was built from | 5 |
| `AMC_Contract__c` | Annual maintenance contract covering a machine | 10 |
| `Machine_Reading__c` | One temperature/vibration/pressure reading | 30 |
| `Machine_Health__c` | Latest computed health score and risk level | 10 |
| `Service_Visit__c` | An engineer's visit to a machine | 1 |
| `Service_Part_Usage__c` | Junction: parts consumed on a visit | 0 |
| `Spare_Part__c` | A stocked part with reorder level | 20 |
| `Inventory_Transaction__c` | Stock ledger entry, in or out | 0 |
| `Engineer_Skill__c` | What an engineer can work on, and how well | 15 |
| `Engineer_Allocation__c` | Which engineer is assigned to which case | 3 |
| `Maintenance_Plan__c` | Scheduled preventive maintenance | 10 |

`Service_Part_Usage__c` and `Inventory_Transaction__c` sit at zero by design: the demo
creates them live, and the reset script clears them again.

**Figure A-1 — the twelve custom objects in Setup**

![Twelve custom objects](screenshots/part2/step-2.0-twelve-custom-objects-list.jpg)

**Figure A-2 — all twelve as tabs inside the EquipCare 360 app**

![App tabs](screenshots/part2/step-2.15a-app-tabs-all-12-objects.jpg)

#### A.2 Fields and data types

`Installed_Machine__c` carries 18 fields and is the richest object; the full dictionary is in
Appendix A. The choices worth defending:

- **Auto-number** on event objects (`Service_Visit__c`, `Machine_Reading__c`) so no human
  invents an identifier.
- **`Machine_Code__c` as the business key** (`EQ-1001`), unique and externally meaningful —
  it is what is printed on the QR label on the machine itself.
- **Global value sets** for Region and Machine Type, so the same list is reused on five
  objects and changing it changes it everywhere.
- **Help text** on every field whose meaning is not obvious from the label.

**Figure A-3 — Installed Machine fields**

![Installed Machine fields](screenshots/part2/step-2.6a-installed-machine-fields-top.jpg)

![Installed Machine fields continued](screenshots/part2/step-2.6b-installed-machine-fields-mid.jpg)

**Figure A-4 — global value sets, reused across objects**

![Global value sets](screenshots/part2/step-2.2-global-value-sets.jpg)

**Figure A-5 — Case and Opportunity picklist values**

![Case Type picklist](screenshots/part2/step-2.13a-case-type-picklist-values.jpg)

![Opportunity Type picklist](screenshots/part2/step-2.13b-opportunity-type-picklist-values.jpg)

#### A.3 Relationships, with justification

**Five Master-Detail:**

| Child → Parent | Why Master-Detail |
|---|---|
| `Machine_Reading__c` → `Installed_Machine__c` | A reading is meaningless without its machine, must inherit its sharing, and is rolled up |
| `Service_Visit__c` → `Installed_Machine__c` | A visit happened *to* a machine; delete the machine and the visit history goes with it |
| `Service_Part_Usage__c` → `Service_Visit__c` | Usage only exists in the context of a visit |
| `Service_Part_Usage__c` → `Spare_Part__c` | The second master makes this a **junction object** |
| `Inventory_Transaction__c` → `Spare_Part__c` | A ledger line belongs to exactly one part and must roll up |

**The junction.** `Service_Part_Usage__c` has two Master-Detail parents, which is what makes
the many-to-many work: a visit uses many parts, a part is used on many visits. It is not a
bare join table — it carries `Quantity_Used__c` and `Unit_Cost_At_Use__c`, so the cost is
captured at the moment of use rather than re-derived later from a price that may have moved.

**Figure A-6 — the junction object's two Master-Detail parents**

![Junction object](screenshots/part2/step-2.12-service-part-usage-junction.jpg)

**Eighteen Lookups**, each where the child outlives the parent. The two worth calling out:
`AMC_Contract__c → Installed_Machine__c` is a Lookup, not Master-Detail, because a contract
has a commercial life of its own and must survive the machine record being re-pointed;
`Case → Installed_Machine__c` is a Lookup because a case can legitimately be raised before
anyone knows which machine it concerns.

**One lookup filter**, on `Case.Installed_Machine__c`: the machine must belong to the account
on the case, or the case must have no account yet.

```
Installed_Machine__c.Customer__c  equals  $Source.AccountId
  OR  $Source.AccountId  equals  (blank)
```

It is a **required** filter rather than an optional one, so it is enforced on save and not
only in the lookup dialog — which means it applies to the API and to Apex, not just to someone
clicking. That is the stronger choice and the riskier one: it could have broken
`MachineHealthService`, `MachineFailureService` and the screen flow, all of which set the
machine from Apex. All 89 tests still pass, including the 200-record bulk test, which is how
that was established rather than assumed.

The second clause is the part worth explaining. Without it, a case with no account yet could
not have a machine attached at all, because a blank `AccountId` matches no customer — so the
filter would block the screen flow, which sets the machine first and derives the account from
it.

Error message when it fires: *"That machine belongs to a different customer. Pick one
installed at the account on this case, or clear the account first."*

#### A.4 Formula and roll-up summary fields

**Ten formula fields and three roll-up summaries.** The ones that carry real logic:

| Field | Definition | Edge case it handles |
|---|---|---|
| `Installed_Machine__c.Warranty_End_Date__c` | `Commissioning_Date__c + 365` | Null commissioning date returns null rather than 1970 |
| `Installed_Machine__c.Warranty_Status__c` | In Warranty / Expiring / Expired by date bands | A machine commissioned today reads "In Warranty", not "Expiring" |
| `Installed_Machine__c.Profit__c` | `Sale_Value__c − Total_Labour_Cost__c − Total_Parts_Cost__c` | Reads zero, not blank, when a machine has had no service |
| `Spare_Part__c.Low_Stock__c` | `Available_Quantity__c ≤ Reorder_Level__c` | Checkbox, so it can be filtered and counted in reports |
| `Service_Visit__c.First_Time_Fix_Num__c` | 1/0 numeric mirror of a checkbox | **Built because a report row-level formula rejects a checkbox** — see F.4 |

| Roll-up | On | Operation |
|---|---|---|
| `Total_Labour_Cost__c` | `Installed_Machine__c` | SUM of visit labour cost |
| `Parts_Cost__c` | `Service_Visit__c` | SUM of part usage total cost |
| `Total_Used__c` | `Spare_Part__c` | SUM of quantity used |

The three roll-ups chain: part usage rolls into a visit, the visit rolls into the machine,
and the machine's `Profit__c` formula reads the result. Fitting one part changes a number on
the machine record three levels up.

**Figure A-7 — formula results on a live record (warranty and financials)**

![Warranty and financials on a record](screenshots/part3/step-3.3b-record-page-warranty-financials.jpg)

#### A.5 Data model diagram

Schema Builder export at **Figure 3-1** above; the authored ERD, which is readable and
explains each relationship choice, is [`ERD-EquipCare360.md`](ERD-EquipCare360.md).

---

### Epic B — Solution Configuration and Data Management (6 marks)

**User stories covered:** US-13 to US-20.

#### B.1 Lightning app

**EquipCare 360**, built in App Manager with **23 navigation items** in business order — 9
standard tabs (Account, Contact, Lead, Opportunity, Quote, Case, Task, Reports, Dashboards),
the 12 custom object tabs, and 2 custom Lightning page tabs (Service Control Room, Inventory
Desk) — plus a utility bar and assignment to the relevant profiles. `isNavPersonalizationDisabled` is set
to true so every user sees the same navigation — without it, new tabs show "Page doesn't
exist" for users who had already personalised their bar.

**Figure B-1 — app details in App Manager**

![App details](screenshots/part1/step-1.8a-new-lightning-app-details.jpg)

**Figure B-2 — navigation items**

![Navigation items](screenshots/part1/step-1.8b-app-navigation-items.jpg)

**Figure B-3 — assigned profiles**

![Assigned profiles](screenshots/part1/step-1.8c-app-user-profiles.jpg)

**Figure B-4 — the app in the App Launcher, and open**

![App Launcher](screenshots/part1/step-1.8d-app-launcher.jpg)

![App open](screenshots/part1/step-1.8e-equipcare360-app-open.jpg)

**Figure B-5 — the utility bar: Scan Machine, docked bottom-left**

![Utility bar in app](screenshots/part7/7.10-utility-bar-scan-machine-in-app.jpg)

![Utility bar panel open](screenshots/part7/7.11-utility-bar-panel-open.jpg)

![Scanner opens EQ-1001](screenshots/part7/7.12-utility-scanner-opens-EQ-1001.jpg)

The utility bar hosts the `machineScanner` LWC: type or scan a machine code anywhere in the
app and the record opens. It is deployed as metadata, with `label` and `icon` declared as
`<type>decorator</type>` properties — a pass-through property fails with
"missing required decorator property", which cost three deploy cycles to work out.

#### B.2 Record types and page layouts

**Four page layouts** are deployed and in use, and **Case carries three record types**:
Breakdown, Preventive Maintenance and Quality Review.

This section used to say no record types were created, on the grounds that *"the business
process does not fork by record type anywhere in this build, so adding them would have been
decoration."* Testing that claim is what made the section worth writing — because the process
does fork, and the fork was being ignored.

**Three creation paths, three kinds of work.**

| Raised by | Record type | Is anyone waiting? |
|---|---|---|
| **Log a Breakdown** screen flow, from a phone call | `Breakdown` | Yes — a machine has stopped |
| `MachineHealthService`, off a falling health score | `Preventive_Maintenance` | No — the system noticed |
| `MachineFailureService`, on repeated failures | `Quality_Review` | No — it is an investigation |

**Figure B-5a — three record types, each with the reason it exists**

![Case record types](screenshots/part2/2.9-case-record-types.jpg)

**The fork is structural, not conventional.** Each record type carries a support process, and
the two processes genuinely differ: `Reactive_Support` reaches `Escalated`, `Scheduled_Work`
does not contain that status at all. A preventive-maintenance case cannot be escalated because
there is nowhere for it to go, rather than because somebody remembers not to.

> **The defect this exposed.** `RT_Case_After_SLA_Escalation` fired on **every** Case that had
> a machine. So a preventive-maintenance case the nightly batch raised at 2am escalated after
> four hours exactly like a customer-down breakdown, and the four-hour SLA — which exists
> because a customer is waiting — was being applied to work nobody was waiting on. Nothing
> failed, nothing logged, and the reports just quietly carried the wrong numbers.
>
> At the moment this was found, seven Cases were flagged `SLA_Breached__c`. **Four of them
> were false:** three Preventive Maintenance and one Quality Review. The
> `SLA_Breaches_4_Hour_Escalations` report, and the SLA component on the Executive Dashboard,
> had been **overstating breaches by more than double** — 7 against a true 3.
>
> The flow entry criteria now read
> `{!$Record.RecordType.DeveloperName} = "Breakdown"`, and
> [`scripts/apex/fix_false_sla_breaches.apex`](../scripts/apex/fix_false_sla_breaches.apex)
> cleared the four historic flags. Figure B-5c is the screenshot taken before that fix: a
> preventive-maintenance case wearing an SLA breach it never earned.

**Figure B-5b — the Breakdown record type: Escalated is reachable, with step guidance**

![Breakdown path](screenshots/part5/5.13-path-breakdown-with-escalated.jpg)

**Figure B-5c — the same page on scheduled work: no Path, and the false SLA breach**

![No path on scheduled work](screenshots/part5/5.14-no-path-on-scheduled-work.jpg)

**How the record type is set.** `CaseTriggerHandler.beforeInsert` maps `Type` to a record
type, so every path gets one without each caller remembering. `CaseRecordTypes.idFor()` looks
ids up through the describe layer rather than hard-coding an 18-character id that would be
wrong in the next org.

> **A trap worth recording.** The obvious guard — *only stamp when `RecordTypeId` is null* —
> never fires. Salesforce populates the running user's **default** record type before a
> before-insert trigger runs, so `RecordTypeId` is never null by the time the handler sees it.
> Every Case silently took the admin's default, `Breakdown`, including preventive maintenance.
> It looked correct nine times out of fifteen, which is exactly why it would have survived.
> There is no way to tell "the user chose this" from "the platform defaulted it", so `Type` is
> the source of truth instead. `CaseRecordTypesTest.typeWinsOverWhateverRecordTypeArrives`
> pins it.

#### B.3 Lightning pages, Dynamic Forms and Path

The `Installed_Machine__c` record page is a custom Lightning page with a tabbed layout:
Details, Warranty and Financials, Related, and three LWC tabs. **Dynamic Forms** is used to
place field sections individually rather than embedding the whole page layout.

**Figure B-6 — the record page, three views**

![Machine details](screenshots/part3/step-3.3a-record-page-machine-details.jpg)

![Warranty and financials](screenshots/part3/step-3.3b-record-page-warranty-financials.jpg)

![Related lists](screenshots/part3/step-3.3c-record-page-related-lists.jpg)

**Figure B-7 — Dynamic Forms field sections**

![Dynamic Forms](screenshots/part3/step-3.4a-dynamic-forms-machine-details.jpg)

**Figure B-7a — a custom list view: Machines at Risk**

![Machines at risk list view](screenshots/part3/step-3.5-listview-machines-at-risk.jpg)

Filtered on health status and warranty, so a manager opens one list rather than sorting the
whole fleet.

**Path** is configured on Case, for the Breakdown record type only — see Figure B-5b. Four
steps (New → Working → Escalated → Closed), each with its key fields and a *Guidance for
Success* note written for the person doing the job, not for the evaluator: the New step says
the SLA clock starts at creation rather than assignment, and the Closed step says that closing
a breakdown is what feeds the repeat-failure check.

Scheduled work has no Path, deliberately. Figure B-5c is the same page on a preventive
maintenance case: the header is bare, because a three-step status with nothing to decide does
not need a path across the top of it.

> **Deploying a Path is three things, not one.** The `PathAssistant` deployed cleanly and
> nothing appeared on the record. The component has to be added to the Lightning record page's
> header region (`runtime_sales_pathassistant:pathAssistant`), *and* Path has to be enabled
> org-wide in `PathAssistantSettings`. Two of the three are silent when missing — the metadata
> deploys, reports success, and renders nothing.

#### B.4 Business-process setup

| Piece | What it is |
|---|---|
| Queue | `Unassigned_Service_Cases` — every new case lands here |
| Public groups | Four regional manager groups, all populated |
| Escalation | Record-triggered Flow with a 4-hour scheduled path, not an escalation rule |
| Quotes | Enabled, with the Quotes related list on all four Opportunity layouts |
| Approval | Quote discount over 10% routes to the submitter's manager |

Case assignment and escalation are done with **Flow rather than assignment/escalation
rules**, deliberately: the routing needed to read a field on the related machine, which an
assignment rule cannot do, and keeping both in one Flow means one place to debug.

**Figure B-8 — the case queue**

![Queue](screenshots/part1/step-1.7a-queue-unassigned-service-cases.jpg)

**Figure B-9 — public groups**

![Public groups](screenshots/part1/step-1.7b-public-groups.jpg)

**Figure B-10 — Quotes enabled and on the layouts**

![Quotes enabled](screenshots/part1/step-1.6a-quotes-enabled.jpg)

![Quotes related list](screenshots/part1/step-1.6b-quotes-related-list-layouts.jpg)

#### B.5 Data loading

Data was loaded with the **Salesforce CLI** (`sf data import`/`sf data query`) from
versioned CSV files in [`data/`](../data/) rather than the Data Import Wizard, so the load is
repeatable and reviewable in git. Files load in dependency order, parents first:

| # | File | Rows | Upsert key |
|---|---|---|---|
| 01 | `01_accounts.csv` | 10 | `Account_Code__c` |
| 02 | `02_contacts.csv` | 15 | — |
| 03 | `03_machine_models.csv` | 5 | `Model_Code__c` |
| 04 | `04_spare_parts.csv` | 20 | `Part_Code__c` |
| 05 | `05_installed_machines.csv` | 20 | `Machine_Code__c` |
| 06 | `06_amc_contracts.csv` | 10 | — |
| 07 | `07_machine_readings.csv` | 30 | — |
| 08 | `08_cases.csv` | 14 | — |
| 09 | `09_maintenance_plans.csv` | 10 | — |
| 10 | `10_engineer_skills.csv` | 15 | — |

**External IDs are the upsert keys**, which is what makes the second run a no-op rather than
a duplicate set. One load genuinely failed and the error file is kept in the repository at
[`data/load-results/cases-failed-createddate-permission.csv`](../data/load-results/) — cases
would not accept a backdated `CreatedDate` until **Set Audit Fields upon Record Creation**
was enabled in Setup. That permission is an org preference and cannot be deployed as
metadata; it has to be ticked by hand first.

*No screenshot exists for the load itself.* See section 10.

#### B.6 Duplicate rules, matching rules and storage

**One matching rule and one duplicate rule**, both on `Installed_Machine__c`.

`Machine_Serial_Number_Exact` matches on `Serial_Number__c`, exact, with
`NullNotAllowed` — a blank serial number is not evidence of anything, so two blanks must not
match each other. `Duplicate_Machine_Serial` **blocks** on insert and update rather than
warning.

Blocking is the deliberate choice. A duplicated machine silently splits a service history in
two, and once visits, readings and an AMC contract have attached themselves to both halves
there is no clean way to put it back together. A warning that can be clicked through is not
much use against a mistake that is expensive to reverse.

Proved rather than assumed — [`scripts/apex/test_duplicate_rule.apex`](../scripts/apex/test_duplicate_rule.apex)
clones an existing machine's serial number and tries to insert it:

```
Existing: EQ-1001 serial SN-2400037
BLOCKED: DUPLICATES_DETECTED
Message: A machine with this serial number is already installed. Open the existing record
rather than creating a second one - the AMC contract, service visits and readings are all
hanging off it.
```

> **Two deploys, not one.** A `DuplicateRule` that names a `MatchingRule` cannot go in the
> same deploy as the rule it names: matching rules activate asynchronously, so the duplicate
> rule's reference fails against a rule that exists but is not yet active. Same shape as the
> QuickAction-and-layout problem in D.3 — a dependent component needs a prior transaction.
> Two other rejections on the way: `securityOption` wants `EnforceSharingRules`, not
> `EnforceSharing`, and a rule whose action is `Block` must not carry `operationsOnInsert` at
> all ("ActionType Block cannot have operations set").

The external-ID upsert keys still cover reloads; this covers manual entry, which they never
did.

**Figure B-9 — Storage Usage**

![Storage usage](screenshots/part2/2.10-storage-usage.jpg)

370 KB of a 5 MB limit, 7% used. Machine Readings is the largest object at 30 records and
60 KB, which is the shape you would expect: the reading table is the one that grows without
bound in a real deployment, and it is the one the nightly batch would eventually need to
archive.

---

### Epic C — Multi-tier Security Model (8 marks)

**User stories covered:** US-21 to US-30. This is the most thoroughly evidenced epic in the
build: every row of the access matrix was proved twice — once by logging in as the persona
and photographing the screen, and once independently by querying `UserRecordAccess`.

#### C.1 User management

Nine users, five roles, one profile family. **No profile was cloned** — all access beyond the
baseline is granted by permission set, which is the modern practice and makes the matrix
readable.

**Figure C-1 — all users**

![All users](screenshots/part1/step-1.3b-all-users.jpg)

**Figure C-2 — user licences**

![Licences](screenshots/part1/step-1.3a-user-licenses.jpg)

#### C.2 Profiles and permission sets, with an access matrix

**Seven permission sets.** Five are the personas; two are utility (`Data_Load_Admin` for the
CSV load, `EquipCare_Demo_Simulation` for the custom permission behind the Simulate buttons).

| Object | Engineer | Manager | Sales | Inventory | Executive |
|---|---|---|---|---|---|
| `Installed_Machine__c` | R | R/W | — | — | R |
| Financial fields on it | hidden | visible | — | — | visible |
| `AMC_Contract__c` | — | R | R | — | R |
| `Case` | own only | all | — | — | R |
| `Spare_Part__c` | R | R | — | R/W/C/D | R |
| Executive Dashboard | — | ✓ | — | — | ✓ |

The Manager row for `AMC_Contract__c` used to read `—`. Writing the `System.runAs` tests in
F.1 forced a line-by-line reading of the permission sets and that cell was simply wrong:
`EquipCare_Service_Manager` has had `allowRead` on the object all along. A matrix written from
intent rather than from the metadata will drift, which is the argument for asserting it in
Apex instead.

**One permission set group.** `EquipCare_Service_Desk` bundles the three sets a service desk
hire needs on day one — `EquipCare_Service_Engineer`, `EquipCare_Service_Manager` and
`EquipCare_Demo_Simulation` — into a single assignment.

That is the whole argument for groups: the three sets stay separately maintainable, and
whoever does the onboarding does not need to know which three. The other four sets stay
directly assigned, because a group of one is just a set with an extra name.

#### C.3 Field-level security

The financial fields on `Installed_Machine__c` (`Sale_Value__c`, `Profit__c`,
`Total_AMC_Revenue__c`, `Total_Labour_Cost__c`, `Total_Parts_Cost__c`) are **hidden from the
Service Engineer** and visible to the Manager and Executive. An engineer needs to fix the
machine, not know what the customer paid.

**Figure C-3 — the same record, engineer's view: financials absent**

![Financials hidden from engineer](screenshots/part8/8.2-engineer-machine-financials-hidden.jpg)

**Figure C-4 — the same record, manager's view: financials present**

![Manager sees financials](screenshots/part8/8.8-karan-malhotra-edits-EQ-1001-with-financials.jpg)

Two screenshots of one record under two users is the clearest proof field-level security can
offer, and it is worth presenting as a pair.

**A field-level security defect found, decided and closed: `Annual_Fee__c`.** Writing the
control test in F.1 turned up an asymmetry nobody had noticed. The Sales Executive read the
AMC Contract object and every field the renewal workflow uses — `Status__c`,
`Days_Remaining__c`, `Renewal_Priority_Score__c` — but **not** `Annual_Fee__c`. The Service
Manager and the Executive both read it. Sales meanwhile read `Opportunity.Amount` and
`Quote.Proposed_Amount__c`: the same money, one step downstream, on the renewal Opportunity
priced from this very fee. Hiding the fee from the person who does the renewing was an
oversight, not a policy.

It was not fixed from inside the test. Widening who can see a price is a decision about the
business, so the broken state was **pinned** instead, by a test named
`salesExecutiveCannotReadTheAnnualFee_underReview` whose own comment said it should be deleted
if the field were opened up. The project owner then granted the read, and the pin did exactly
what a pin is for: it **failed**, by name, in the next run.

> `SecurityModelTest.salesExecutiveCannotReadTheAnnualFee_underReview  Fail`
> `System.AssertException: Recording the current state, not endorsing it: Sales cannot read`
> `AMC_Contract__c.Annual_Fee__c...`

`EquipCare_Sales_Executive` now has `readable=true` and `editable=false` on that field — read,
not write, since Sales reads the fee to price a renewal and does not set it. Verified against
the org rather than against the file:

```
$ sf data query -q "SELECT Field, PermissionsRead, PermissionsEdit FROM FieldPermissions
                    WHERE Parent.Name='EquipCare_Sales_Executive'
                    AND Field='AMC_Contract__c.Annual_Fee__c'"

Field                           PermissionsRead  PermissionsEdit
AMC_Contract__c.Annual_Fee__c   true             false
```

The failing test was replaced by `salesExecutiveCanReadTheAnnualFee`, which asserts the
opposite and runs `SELECT Id, Annual_Fee__c FROM AMC_Contract__c WITH USER_MODE` as the Sales
persona. The guard now points the other way: hide the field from Sales again and the build
breaks. That round trip — assert the defect, let the decision fail the assertion, then assert
the decision — is the part of this worth keeping.

#### C.4 Org-wide defaults and role hierarchy

| Object | OWD | Why |
|---|---|---|
| `Installed_Machine__c` | Private | Carries sale value and profit |
| `AMC_Contract__c` | Private | Commercial terms |
| `Case` | Private | An engineer should see their own work |
| `Opportunity` | Private | Standard commercial practice |
| `Spare_Part__c`, `Machine_Model__c`, `Machine_Health__c`, `Maintenance_Plan__c`, `Engineer_Skill__c` | Public Read Only | Reference data everyone needs |
| `Machine_Reading__c`, `Service_Visit__c`, `Service_Part_Usage__c`, `Inventory_Transaction__c`, `Contact` | Controlled by Parent | Children inherit, by design |

**Role hierarchy:** Executive → Service Manager → Service Engineer, with Sales Executive and
Inventory Manager alongside. **All engineers share one role**, which is deliberate: it means
the hierarchy does *not* let one engineer see another's cases, and the case-visibility proof
below is therefore a real test rather than an artefact of the tree.

#### C.5 Sharing rules

Three, each opening one deliberate slice sideways: `Installed_Machine__c` and
`AMC_Contract__c` to the regional manager groups, and `Spare_Part__c` to the inventory group.

*Declared, not built:* no account teams, case teams or manual sharing. These are mechanisms
for granting access **per record, by hand**, and nothing in this build works that way: every
access rule here is categorical — engineers see machines in their region, sales sees AMC
contracts, the executive sees everything read-only. Four owner-based and criteria-based sharing
rules cover all of it, and they are testable, which a manual share is not. Adding teams to
demonstrate the feature would add a mechanism with no rule behind it.

#### C.6 Field history tracking

**Six objects with history tracking enabled and twelve fields tracked:**
`AMC_Contract__c`, `Engineer_Allocation__c`, `Installed_Machine__c`, `Machine_Health__c`,
`Service_Visit__c`, `Spare_Part__c`. The tracked fields are the ones that carry money, risk
or ownership — sale value, health score, stock level, assignment.

Case is tracked too, which is how the record-type backfill in B.2 left an audit trail rather
than changing 15 records invisibly.

**Figure C-16 — Case History: the tracked Record Type change, with who and when**

![Case history](screenshots/part8/8.11-case-history-field-tracking.jpg)

`SELECT COUNT() FROM CaseHistory` returns 60. The entry at the top is the record-type
stamping: *Field: Case Record Type, New Value: Breakdown, 04/12/2026*. A field history table
is the cheapest audit you can have, and this is the case for turning it on before you need it
rather than after.

*Not captured:* the history-tracking Setup page itself. The related list above is the stronger
evidence of the two — it shows tracking actually recording something, rather than a checkbox
saying it should.

#### C.7 Security proof

Five personas, sixteen screenshots, each one a specific claim proved on screen.

**Figure C-5 — Service Engineer sees only her own cases**

![Engineer sees own cases](screenshots/part8/8.1-engineer-sees-only-own-cases.jpg)

**Figure C-6 — Service Engineer: no AMC access (insufficient privileges)**

![Engineer no AMC](screenshots/part8/8.4-engineer-no-amc-access.jpg)

**Figure C-7 — Service Engineer's timeline: no AMC, no other engineers' cases**

![Engineer timeline restricted](screenshots/part8/8.3-engineer-timeline-no-amc-no-others-cases.jpg)

**Figure C-8 — Sales Executive: home and tabs**

![Ananya home](screenshots/part8/8.5-ananya-rao-sales-home-and-tabs.jpg)

**Figure C-9 — Sales Executive denied a machine record**

![Ananya no machine](screenshots/part8/8.6-ananya-rao-no-access-to-EQ-1001.jpg)

**Figure C-10 — Sales Executive reads an AMC contract (the access she should have)**

![Ananya reads AMC](screenshots/part8/8.7-ananya-rao-reads-amc-contract.jpg)

**Figure C-11 — Service Manager opens an admin-owned case**

![Karan opens case](screenshots/part8/8.9-karan-malhotra-opens-admin-owned-case.jpg)

**Figure C-12 — Service Manager denied an AMC contract**

![Karan no AMC](screenshots/part8/8.10-karan-malhotra-no-access-to-amc.jpg)

**Figure C-13 — Inventory Manager: full CRUD on a spare part**

![Divya CRUD](screenshots/part8/8.11-divya-menon-full-crud-on-spare-part.jpg)

![Divya spare parts list](screenshots/part8/8.12-divya-menon-spare-parts-list-SP-014.jpg)

**Figure C-14 — Inventory Manager denied a machine record**

![Divya no machine](screenshots/part8/8.13-divya-menon-no-access-to-EQ-1001.jpg)

**Figure C-15 — Executive: read everywhere, edit nowhere**

![Rohan reads machine](screenshots/part8/8.14-rohan-gupta-reads-EQ-1001-no-edit.jpg)

![Rohan reads case](screenshots/part8/8.15-rohan-gupta-reads-admin-owned-case-no-edit.jpg)

![Rohan reads AMC](screenshots/part8/8.16-rohan-gupta-reads-amc-contract-no-edit.jpg)

> **A finding worth reporting.** The "Log out as …" link in the impersonation banner does
> **not** hand the session back to the administrator in this browser — it ends the session
> outright and returns the login page. Tested deliberately, twice. Combined with the licence
> ceiling, that meant every persona cost one full sign-in cycle: rotate the licence,
> sign in as admin, Login As, photograph, lose the session. Sixteen screenshots, five
> sign-ins.

---

### Epic D — Business Logic Automation, Declarative (12 marks)

**User stories covered:** US-31 to US-42.

#### D.1 Validation rules

**Eight rules**, one per object where a bad value would corrupt something downstream.

| Object | Rule | Business rule it enforces |
|---|---|---|
| `Installed_Machine__c` | `Machine_Code_Format` | The code must look like `EQ-nnnn` — it is printed on a physical label |
| `AMC_Contract__c` | `End_Date_After_Start_Date` | A contract cannot end before it starts |
| `Case` | `Breakdown_Needs_Machine` | A Breakdown case must name a machine, or routing has nothing to read |
| `Spare_Part__c` | `No_Negative_Stock` | Stock cannot go below zero |
| `Service_Part_Usage__c` | `Quantity_Must_Be_Positive` | You cannot use −2 of a part |
| `Machine_Reading__c` | `Reading_In_Valid_Range` | A sensor value outside physical range is bad data, not an alert |
| `Service_Visit__c` | `Completed_Needs_Work_Notes` | A visit cannot be closed with no record of what was done |
| `Engineer_Skill__c` | `Skill_Level_1_to_5` | Skill level feeds the assignment weighting and must stay in range |

**Figure D-1 — a validation rule in Setup**

![Validation rule](screenshots/part3/step-3.1-validation-rule-installed-machine.jpg)

**Figure D-2 — the same rule refusing a real save**

`EQ-1001` was edited to `1001` and saved. The rule blocked it, inline on the field and in the
page-level notice, with the message written in the rule itself.

![Validation rule firing](screenshots/part5/5.9-validation-rule-machine-code-format.jpg)

**One rule carries a bypass permission.** `Breakdown_Needs_Machine` now opens with
`NOT($Permission.Bypass_Validation)`, so a holder of the `Bypass_Validation` custom permission
can save a breakdown case without a machine. Only `Data_Load_Admin` holds it.

The use is migrating history. A rule written today cannot be satisfied by records created
before it existed, and the alternatives are both bad: deactivate the rule during the load and
hope nobody saves anything else meanwhile, or edit history to fit a rule that did not apply
when it was made. A named permission says who may bypass it and leaves a trail.

The other rules deliberately do **not** carry it. A bypass on every rule is the same as no
rules — this one is bypassable because data migration is a real need, and `Machine_Code_Format`
is not, because there is no legitimate reason to create a badly-formatted machine code.

#### D.2 Record-triggered Flows

**Seven**, each with its before/after choice made for a reason.

**Figure D-3 — all eleven Flows in Setup, every one Active**

Ten auto-launched and one screen flow, all Unmanaged, all Active.

![Flows list](screenshots/part5/5.1-all-eleven-flows-active.jpg)

| Flow | When | What it does | Why that timing |
|---|---|---|---|
| `RT_Machine_Assign_Code` | Before save | Stamps the `EQ-nnnn` code | Same-record field change — before-save costs no extra DML |
| `RT_Opp_ClosedWon_Create_Machine` | After save | Creates the machine from a won opportunity | Creates a *different* record, so it must be after |
| `RT_Case_Before_Assign_Queue` | Before save | Sets the owner to the queue | Same-record change |
| `RT_Case_After_SLA_Escalation` | After save + scheduled path | Escalates an unassigned case after 4 hours | Needs the saved record to schedule from |
| `RT_PartUsage_Before_SetCost` | Before save | Stamps unit cost at time of use | Same-record; freezes the price |
| `RT_PartUsage_After_CreateTxn` | After save | Writes the stock ledger entry | Creates a different record |
| `RT_InvTxn_After_AdjustStock` | After save | Adjusts the part's available quantity | Updates the parent |

**Figure D-4 — `RT_Opp_ClosedWon_Create_Machine` in Flow Builder**

The Start element shows the trigger: Opportunity, *A record is created or updated*, three
entry conditions, optimised for **Actions and Related Records** — the after-save choice
argued for above. The three red connectors leaving each element are fault paths.

![Closed Won flow](screenshots/part5/5.2-flow-closedwon-aftersave-with-fault-paths.jpg)

**Fault handling** is real. `SF_Log_Flow_Fault` is a **reusable subflow**, not a logging
object: every other Flow routes its fault connectors into it, and it sends the administrator
an email naming the Flow, the record and the error instead of showing the user a raw
unhandled-fault screen. One failure was forced deliberately to prove the path fires rather
than assuming it.

> **A finding.** `RT_Case_After_SLA_Escalation` originally had **no entry criteria**. A data
> reload re-saved already-closed cases, every one of them re-entered the Flow, and the SLA
> path fired on cases that had been shut for weeks. The fix is an entry condition of
> `Status != Closed`. An after-save Flow with no entry criteria runs on every save, including
> the ones you did not make.

**Figure D-5 — the fault handler the red connectors lead to**

One Start element and one action. Every fault path in the project ends here.

![Fault handler subflow](screenshots/part5/5.4-fault-handler-subflow-emails-admin.jpg)

**Figure D-6 — the custom notification type the Flows raise**

![Custom notifications](screenshots/part1/step-1.6c-custom-notifications-available.jpg)

> **A finding.** The Flow stores the notification type's **org-specific 18-character Id**,
> not its developer name. Deploy this metadata to a different org and that Id must be
> re-pointed by hand.

**Figure D-7 — a Flow calling Apex**

![Flow wired to Apex](screenshots/part6/6.10-flow-calculate-amc-price-wired.jpg)

#### D.3 Screen flow

`SCR_Log_Breakdown` — guided breakdown intake, launched from an Installed Machine by the
**Log a Breakdown** quick action.

The problem it solves is a real one in this domain. Raising a breakdown correctly means
knowing that `Type` must be `Breakdown` or the routing never reads the machine, that
`Priority` drives the four-hour SLA, and that the machine and its account both have to be
stamped. A call handler taking a phone call from a factory floor knows none of that, and the
Cases tab does not teach it. So the flow asks two questions in the caller's own words and
derives the rest.

| Element | What it does |
|---|---|
| Get Records — Get Machine | Reads the machine from the `recordId` the quick action passes in |
| Decision — Machine Found | If the record cannot be read, a screen says so plainly and **nothing is created** |
| Screen — Describe The Fault | Shows the machine's code, type, region, warranty and health as context, then asks **"What is it doing?"** (six symptoms) and **"How bad is it right now?"** (three states), plus a required free-text box |
| Decision — How Bad Is It | Stopped → **High**, Degraded → **Medium**, Intermittent → **Low** |
| Create Records — Create Case | Type `Breakdown`, Origin `Phone`, Status `New`, subject built by formula, machine and account stamped from the lookup |
| Get Records — Get Case | Re-reads the new Case to get its auto-number |
| Screen — Breakdown Logged | Names the case number and priority, and says what happens next |

**The severity question is the point.** The caller is never asked to choose a Priority. They
are asked whether the machine has stopped, which is something they can actually see, and the
Decision turns that into the Priority the SLA rule depends on. A dropdown labelled "Priority"
would have pushed an internal convention onto someone who has no way to judge it.

Both record elements carry **fault paths into `SF_Log_Flow_Fault`**, the same subflow every
other Flow uses, so a failure here emails the administrator rather than showing a raw error.

**Figure D-15 — the screen flow in Flow Builder**

![Screen flow canvas](screenshots/part5/5.12-screen-flow-canvas.jpg)

**Figure D-16 — the first screen, with live machine context**

![Describe the fault](screenshots/part5/5.10-screen-flow-describe-the-fault.jpg)

**Figure D-17 — the confirmation screen**

![Breakdown logged](screenshots/part5/5.11-screen-flow-confirmation-case-logged.jpg)

Proved end to end on **EQ-1020** on 4 December 2026. The run produced Case **00001056**:

```
Subject   Breakdown: Abnormal noise or vibration - EQ-1020
Type      Breakdown          Priority  High        (from "Stopped", not typed)
Status    New                Origin    Phone
Owner     Unassigned Service Cases     (set by RT_Case_Before_Assign_Queue)
Account   Saurashtra Foods             Machine   EQ-1020
```

The owner is the queue, which means the screen flow handed off cleanly to the existing
record-triggered automation: the Case is now inside the same four-hour SLA path as one raised
any other way. That is the test worth running on a screen flow — not whether it saves a
record, but whether what it saves behaves like every other record of its kind.

#### D.4 Scheduled Flows and scheduled paths

**Two scheduled Flows**, both running daily at 02:00 IST:

- `SCH_Warranty_Renewal_90Day` — finds machines whose warranty ends within 90 days and raises
  a renewal Opportunity, guarded by `Warranty_Renewal_Opp_Created__c` so it cannot duplicate.
- `SCH_AMC_Renewal_90Day` — the same for contracts coming to term, guarded by
  `Renewal_Opp_Created__c`.

**One scheduled path** on `RT_Case_After_SLA_Escalation`: 4 hours after creation, escalate if
still unassigned. Both the positive and negative cases were tested — an assigned case does
*not* escalate.

**Figure D-8 — the scheduled path on `RT_Case_After_SLA_Escalation`**

The Start element reports **Scheduled Paths: 2**. The path runs four hours after creation,
passes through a *Still Unassigned* decision, and only then escalates — so an assigned case
falls out of the branch instead of being escalated anyway.

![SLA escalation flow](screenshots/part5/5.3-flow-sla-escalation-scheduled-paths.jpg)

**Figure D-9 — the nightly scheduled job**

![Scheduled job](screenshots/part6/6.4-scheduled-jobs-nightly-0100-IST.jpg)

**Figure D-10 — a renewal Opportunity the scheduled Flow created, priced by Apex**

The ₹60,000 is 6% of the **machine model's** `Base_Price__c` (₹10,00,000), not 6% of the
machine's own `Sale_Value__c` (₹9,30,000, the discounted price this customer actually paid).
Servicing cost tracks what the equipment is, not what it was sold for, so `AMCPricingService`
reads `Machine_Model__r.Base_Price__c`. Worth saying out loud in the demo, because both
figures are on screen and they do not agree.


![Renewal opportunity](screenshots/part6/6.5-renewal-opportunity-EQ-1001-60000.jpg)

#### D.5 Approval process

`Quote_Discount_Approval` on Quote.

| Setting | Value |
|---|---|
| Entry criteria | `Quote.Discount_Percent__c` greater than 10 |
| Approver | **Manager** via the user hierarchy field — not a hard-coded user |
| On submission | Status → Needs Review; record locked (`recordEditability = AdminOnly`) |
| On approval | Status → Approved, unlocked |
| On rejection | Status → Denied, unlocked, final rejection |

> **The most serious defect found in the whole build, and it was found last.** This approval
> process had **never been submitted once** in the life of the project — `ProcessInstance`
> was empty — and as built it could not be. The entry criteria read **`Quote.Discount`**, a
> standard field that is a read-only roll-up of `QuoteLineItem` discounts. This project
> prices AMC renewals in `Proposed_Amount__c`, with no price book and no quote line items
> anywhere, so `Quote.Discount` was permanently `0` and `greater than 10` could never match.
> It was deployed, active and unreachable — and silent, because an approval process whose
> criteria can never be true raises no error. It simply never fires.
>
> **Fix:** a custom `Quote.Discount_Percent__c` (Percent, writeable) now carries the
> criteria, with field-level security granted in three permission sets. Proved end to end by
> [`scripts/apex/part5_prove_approval.apex`](../scripts/apex/part5_prove_approval.apex):
>
> ```
> == submit success: true, instance status: Pending
> == status after submit: Needs Review   expect Needs Review
> == routed to: Karan Malhotra
> == approve success: true, instance status: Approved
> == status after approve: Approved      expect Approved
> ```
>
> **Prevention:** deploying a component is not the same as exercising it. Submit one record
> by hand and watch where it goes.

**Figure D-11 — the approval process in Setup**

Entry criteria `Quote: Discount Percent GREATER THAN 10`; assigned approver **Manager**;
record locked on submission and unlocked by the decision.

![Approval process setup](screenshots/part5/5.5-approval-process-entry-criteria-and-manager-approver.jpg)

**Figure D-12 — the Quote after submission**

Discount Percent 12.00%, Proposed Amount ₹60,000.00, status **Needs Review**. The record is
locked; `recordEditability = AdminOnly` is why the administrator still sees edit pencils here
and a sales user would not.

![Quote submitted](screenshots/part5/5.6-quote-12-percent-submitted-needs-review.jpg)

**Figure D-13 — the Quote after the manager approved**

![Quote approved](screenshots/part5/5.7-quote-status-approved.jpg)

**Figure D-14 — the approval history on that Quote**

Manager Approval, **Approved**, assigned to **Karan Malhotra** — the submitter's Manager,
reached through the hierarchy field rather than named anywhere in the process. The earlier
rows are the proof runs, including one **Recalled**, which is the recall path exercised.

![Approval history](screenshots/part5/5.8-approval-history-approved-by-manager.jpg)

> The Approval History related list was **not on the Quote layout** until this evidence was
> captured. The approval could be submitted and approved through Apex, but a user had no way
> to see or action it on the record. It is on the layout now — without it the 4:15 demo scene
> could not have been performed at all.

#### D.6 Bulk test

Bulk behaviour is proved in Apex rather than through a 200-record UI update:
`AMCPricingServiceTest` prices **200 machines** in one transaction and asserts 200 results,
and `InventoryServiceTest` inserts **200 part-usage records** and asserts the resulting
ledger. Both pass. A declarative 200-record list-view update was not performed separately;
see section 10.

---

### Epic E — Apex Programming and Platform Fundamentals (12 marks)

**User stories covered:** US-43 to US-55. **Nineteen production classes** — six services
(pricing, assignment, inventory, failure, health, maintenance), five LWC controllers, three
trigger handlers, the virtual base handler, a batch, a scheduler, a Custom Metadata provider
and a `without sharing` helper — plus `TestDataFactory` and **three triggers**. Full source is
in [`force-app/main/default/classes`](../force-app/main/default/classes).

**Figure E-1 — the Apex classes**

![Apex classes](screenshots/part6/6.1-apex-classes-list.jpg)

![Apex classes continued](screenshots/part6/6.2-apex-classes-list-cont.jpg)

**Figure E-2 — the three triggers**

![Apex triggers](screenshots/part6/6.3-apex-triggers.jpg)

#### E.1 Object-oriented design

The inheritance here is real, but it is **not** an interface plus an abstract class. It is a
`virtual` base class with three subclasses, plus the platform's `Comparable` interface
implemented twice:

```apex
public virtual with sharing class TriggerHandler {
    public void run() {
        if (Trigger.isBefore) {
            if (Trigger.isInsert)      { beforeInsert(Trigger.new); }
            else if (Trigger.isUpdate) { beforeUpdate(Trigger.new, Trigger.oldMap); }
        } else if (Trigger.isAfter) {
            if (Trigger.isInsert)      { afterInsert(Trigger.new); }
            // ...
        }
    }
    // subclasses override only the methods they need
}
```

`CaseTriggerHandler`, `MachineReadingTriggerHandler` and `ServicePartUsageTriggerHandler`
each extend it. `Comparable` is implemented by `EngineerAssignmentService.Recommendation`
(to rank engineers by score) and `MachineTimelineController.TimelineEvent` (to sort a mixed
timeline by date) — the natural use of an interface, where two unrelated inner classes both
need to be sortable.

*Deviation:* the template asks for an interface **and** an abstract class. This build has a
virtual base and an implemented platform interface. See section 10.

#### E.2 Custom metadata — nothing hard-coded

`Machine_Threshold__mdt`, five records, one per machine type, holding max temperature, max
vibration, failure count, failure window and the preventive-case score. `getAll()` costs
**no SOQL query**, so thresholds can be read inside a loop without touching limits:

```apex
public static Machine_Threshold__mdt forType(String machineType) {
    if (byType == null) {
        byType = new Map<String, Machine_Threshold__mdt>();
        for (Machine_Threshold__mdt t : Machine_Threshold__mdt.getAll().values()) {
            byType.put(t.Machine_Type__c, t);
        }
    }
    return byType.get(machineType);
}
```

An administrator changes a threshold in Setup; no code is deployed. This is the answer to
"why not a constant?" in the viva.

**Figure E-3 — the custom metadata type and its records**

![Custom metadata type](screenshots/part2/step-2.14-custom-metadata-type.jpg)

![Threshold records](screenshots/part2/step-2.14-machine-threshold-records.jpg)

#### E.3 Trigger and handler

One trigger per object, all logic in the handler, all handlers bulkified — every service
method takes a `Set<Id>` or a `List<SObject>`, never a single record, and every SOQL and DML
statement sits outside the loop.

Errors reach the user in a sentence they can act on rather than a stack trace:

```apex
public class AssignmentException extends Exception {}
// ...
throw new AssignmentException(
    'No engineer could be assigned: four of the five engineers are deactivated.');
```

**The recursion guard and the bypass switch** both live on `TriggerHandler`, so every handler
inherits them.

**Recursion guard.** `processed` is a static `Map<String, Set<Id>>` keyed by handler *and*
context — `CaseTriggerHandler.afterUpdate` rather than just `CaseTriggerHandler` — so a record
that legitimately passes through before-insert and then after-insert is not mistaken for
recursion. The guard applies to **update only**, deliberately: an insert cannot recurse on the
same record, because the record did not exist a moment ago. Guarding insert as well would be
belt-and-braces that costs a map lookup and buys nothing.

**Two bypass switches**, because they answer different questions.

| Switch | How | For |
|---|---|---|
| `TriggerHandler.bypass('CaseTriggerHandler')` | Apex, this transaction only | A script that updates records for a reason the automation should ignore |
| `Bypass_Triggers` custom permission | Permission set, no deploy | The CSV load, where automation would run once per row of a file already correct |

The first one earned its place immediately: the SLA correction in B.2 updated four Cases
purely to clear a flag, and had no business re-running the repeat-failure check on each of
them.

`TriggerHandlerTest.aBypassedHandlerDoesNotRunAndTheBypassLifts` proves both halves — that a
bypassed handler does not reach `MachineFailureService`, and that `clearBypass` restores it.
The second half matters more than it looks: a bypass that is set and never lifted is a silent
permanent hole rather than a temporary one.

#### E.4 SOQL

- **Relationship queries** traverse parent and child: `Installed_Machine__r.Machine_Code__c`
  on Case, and child subqueries in `MachineTimelineController`.
- **Aggregate queries** with `GROUP BY` in `AMCPricingService`:

  ```apex
  SELECT Installed_Machine__c k, COUNT(Id) n FROM Case
  WHERE Type = 'Breakdown' AND Installed_Machine__c IN :machineIds
  GROUP BY Installed_Machine__c
  ```

- **Bind variables** everywhere (`:machineIds`, `:since`) — no string concatenation, so no
  SOQL injection.

> **A finding.** `GROUP BY Region__c` is rejected with *"field Region__c can not be grouped
> in a query call"* because it is a **formula** field. Aggregates cannot group by a formula;
> the workaround is `SELECT COUNT() ... WHERE Region__c = 'Gujarat'` per value, or a
> non-formula copy of the field.

#### E.5 Asynchronous Apex

- **`MaintenanceBatch` (`Database.Batchable`)** — nightly, chunks of 200, each chunk in its
  own transaction with fresh limits. It re-scores health, re-evaluates repeat failures,
  refreshes machine financials and flags overdue plans.
- **`MaintenanceScheduler` (`Schedulable`)** — schedules the batch nightly at 02:00 IST.

```apex
public with sharing class MaintenanceBatch implements Database.Batchable<SObject> {
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([SELECT Id FROM Installed_Machine__c]);
    }
    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        Set<Id> machineIds = new Map<Id, SObject>(scope).keySet();
        MachineHealthService.assessLatestForMachines(machineIds);
        MachineFailureService.evaluate(machineIds);
        // ...
    }
}
```

**Figure E-4 — the batch completed in Apex Jobs**

![Batch completed](screenshots/part6/6.9-apex-jobs-batch-completed.jpg)

*Declared, not built:* no Queueable, no Platform Events, no callouts and no REST API. Nothing in the
build needed chaining or an external system; the QR code is generated from a public image
URL rather than by callout. See section 10.

#### E.5a What the services actually produced

The three screenshots below are the *results* of the Apex above, on real records — the
evidence that the health and failure services do what E.5 claims.

**Figure E-5 — `MachineHealthService` scored EQ-1009 Critical**

![EQ-1009 critical](screenshots/part6/6.6-EQ-1009-critical-health.jpg)

**Figure E-6 — `MachineFailureService` flagged EQ-1007 after its third breakdown**

![EQ-1007 quality review flag](screenshots/part6/6.8-EQ-1007-quality-review-flag.jpg)

**Figure E-7 — and opened the Quality Review case for the whole model**

![Quality review case](screenshots/part6/6.7-quality-review-case-EQ-1007.jpg)

The flag and the case are written by `MachineFailureService.evaluate()`, which is `without
sharing` on purpose: the failure count must see every breakdown case on the machine, not only
the ones the running user may read. It writes one checkbox and one case and returns nothing
to the UI, which is the narrow, defensible reason to widen sharing.

#### E.6 Governor limits

Salesforce is multi-tenant: one database and one application-server pool serve every
customer, so each transaction gets a fixed ration. The limits are not a nuisance — they are
what stops one tenant starving the others.

| | Synchronous | Asynchronous |
|---|---|---|
| SOQL queries | 100 | 200 |
| DML statements | 150 | 150 |
| CPU time | 10,000 ms | 60,000 ms |
| Heap | 6 MB | 12 MB |

**This build's batch size is the default 200.** That is deliberate: the per-chunk work is
four service calls over a small set of machines, well inside the synchronous ration, so there
is no reason to reduce it. The heaviest anonymous script measured uses **7 SOQL of 100** and
0 of the 10,000 CPU-milliseconds.

#### E.7 UML class diagram

**[`UML-Apex-Classes.md`](UML-Apex-Classes.md)** — a Mermaid class diagram of every Apex
class, with the inheritance, the trigger-to-handler dispatch, the handler-to-service calls and
the batch, plus a short reading guide.

The two things it is meant to make obvious at a glance: the three triggers contain no logic at
all (each is one line calling its handler), and no service is called from only one place —
`MachineHealthService` and `MachineFailureService` are each reached both from a trigger and
from `MaintenanceBatch`, which is why the nightly run is not a second implementation of
anything.

---

### Epic F — Testing and Analytical Problem Solving (6 marks)

**User stories covered:** US-56 to US-60.

#### F.1 Test data factory and test classes

**`TestDataFactory.cls`** builds accounts, models, machines, parts, readings and visits so no
test depends on org data. **Fifteen test classes, 87 assertions plus two setup methods — 89 test runs, all passing.**

- **Positive:** `AMCPricingServiceTest` asserts the pricing tier and fee for a machine under
  two years old.
- **Negative:** `InventoryServiceTest` asserts the stock block throws when quantity exceeds
  what is available.
- **Bulk (200):** `AMCPricingServiceTest` prices 200 machines in one transaction;
  `InventoryServiceTest` inserts 200 usage records and asserts the ledger.
- **Security, under `System.runAs`:** `SecurityModelTest` — four tests, below.

##### The security model, asserted rather than described

Epic C claims that a Service Engineer can open the machine they are sent to but cannot see
what it cost or what the customer pays to have it maintained. Until `SecurityModelTest.cls`
existed, that claim was only ever checked by hand — by logging in as a persona and looking,
which proves it on the day and proves nothing the morning after someone edits a permission
set. Every assertion in the class runs inside `System.runAs`, so a careless edit now breaks
the build instead of leaking money figures to the field.

**What is actually being tested, and why it is not a plain SOQL query.** Apex runs in system
mode by default, so `[SELECT Id FROM AMC_Contract__c]` would happily hand an engineer every
contract in the org and prove nothing at all. The tests therefore go through the describe
layer (`Schema.sObjectType.X.isAccessible()`, `fields.getMap().get(f).getDescribe()`) and
through **`WITH USER_MODE`**, which makes a query obey the running user's permissions. Those
are the mechanisms the LWC controllers and the Flows actually rely on, so those are the ones
worth asserting.

| Test | What it pins down |
|---|---|
| `engineerCannotReadAMCContracts` | `AMC_Contract__c` is not accessible to an engineer, and a `WITH USER_MODE` query against it throws `System.QueryException` rather than returning rows |
| `engineerSeesTheMachineButNotWhatItCost` | The machine **is** accessible, is **not** updateable, and `Sale_Value__c`, `Profit__c` and `Total_AMC_Revenue__c` are all invisible |
| `salesExecutiveCanReadAMCContracts` | The control: the identical user-mode query that is refused for an engineer *runs* for Sales |
| `salesExecutiveCanReadTheAnnualFee` | Sales reads `Annual_Fee__c`, the figure the renewal Opportunity is priced from — see the C.3 story below |

**Three findings came out of writing it**, and the third changed the org.

> **The sharing rule does not widen object access, and nothing had checked that.**
> `Machines_To_Engineers` grants **Edit** on the machine, which it must: `Service_Visit__c`
> and `Machine_Reading__c` are Master-Detail children and inherit the parent's record access,
> so an engineer who could only Read the machine could not log a visit against it. The rule's
> own description says as much. What no one had verified is that the *object* permission stays
> read-only, so the engineer still cannot edit the machine itself. Record-level access must
> not widen object-level access; `Assert.isFalse(...isUpdateable())` is now the thing that
> says so.

> **A control test that asserts a row count asserts the wrong thing.** The first version of
> `salesExecutiveCanReadAMCContracts` expected one row and got zero. That is correct
> behaviour: `AMC_Contract__c` is Private, the `AMC_To_Sales` rule shares to the Sales
> Executive **role**, and a test user created by `TestDataFactory` has no role. Object access
> said yes; record access said nothing-for-you. Asserting a row count would have been
> asserting the test user's rolelessness. The assertion that carries meaning is that the
> query **is permitted at all** — because for the engineer the identical statement throws.

> **A test that pins a defect is how a decision gets made.** The control query would not
> compile with `Annual_Fee__c` in it: Sales could not read the fee the renewal Opportunity is
> priced from, while the Manager and the Executive could. Rather than quietly widen a money
> field from inside a test, the broken state was asserted by a test named
> `..._underReview`. The project owner granted the read; the pin failed by name in the next
> run; and it was replaced by `salesExecutiveCanReadTheAnnualFee`, which guards the decision
> from the other side. Full story and the org read-back in **C.3**.

**`@TestSetup` is load-bearing here.** Both persona users are created in the setup method on
purpose: a permission set assigned in the same transaction as the `runAs` is not reliably in
force. Setup data is committed before any test method runs, so by the time `runAs` executes
the assignment is real. `TestDataFactory.createUser` already wrapped the User and
`PermissionSetAssignment` inserts in their own `System.runAs` block to dodge
`MIXED_DML_OPERATION` — it had simply never been called by a single test until now.

#### F.2 Test results and code coverage

**Overall org coverage 96%** against a required 85%. 89 test runs, 100% pass rate.
Full transcript: [`docs/test-runs/2026-12-04-RunLocalTests.txt`](test-runs/2026-12-04-RunLocalTests.txt)
(the earlier 78-test run is kept at
[`2026-12-03-RunLocalTests.txt`](test-runs/2026-12-03-RunLocalTests.txt)).

**Figure F-0 — every test class green, `SecurityModelTest` among them**

![All test classes passed](screenshots/part10/10.2-security-tests-all-classes-passed.jpg)

The count moved from 78 to 83 because Salesforce counts a `@TestSetup` method as a test run:
four new assertions plus `SecurityModelTest.setUp`. Coverage stayed at 96%, and that is the
honest reading — `SecurityModelTest` asserts permissions rather than exercising Apex, so it
covers no new lines and no coverage gain should be claimed for it.

| Class | Coverage |
|---|---|
| `CaseTrigger` | 100% |
| `MachineTimelineController` | 100% |
| `MachineLookupController` | 100% |
| `MachineHealthController` | 95% |
| `EngineerAssignmentController` | 94% |
| `SparePartsController` | 86% |
| `TriggerHandler` | 76% |

Two classes sit below 90% and both are explainable: `TriggerHandler`'s uncovered lines are
trigger contexts no trigger in this project uses, and `SparePartsController`'s are a `catch`
that only fires if the SOQL itself fails. **Every class is above the 75% minimum.**

**Figure F-1 — org-wide code coverage**

![Code coverage 96%](screenshots/part10/10.1-org-code-coverage-96-percent.jpg)

> **A note for the evaluator.** Lightning Setup no longer shows a per-class coverage column
> on the Apex Classes page; the per-class figures above come from the CLI run, which is why
> the transcript is committed rather than a Setup screenshot.

#### F.3 Debug logs and Flow debug

**No screenshots captured.** Debug logs were used throughout — every Flow routes its faults
into the `SF_Log_Flow_Fault` subflow, which emails the administrator the Flow name, record and
error, and the anonymous-Apex scripts in [`scripts/apex/`](../scripts/apex/) all write
`System.debug` output that was read back — but no trace flag, log inspector or Flow debug run
was photographed. See section 10.

#### F.4 Root-cause analysis

The build hit many real defects and each was diagnosed rather than worked around. Eight worth
presenting, in the template's format:

| # | Symptom | How found | Root cause | Fix | Prevention |
|---|---|---|---|---|---|
| 1 | Dashboard Metric: *"This report cannot be used as the source for this component"* | **By opening the dashboard for the first time.** Every prior check ran the reports through `Reports.ReportManager`, and both run perfectly standalone | The source reports were **Tabular**. A Metric needs a grand total, which only a Summary report has | Added a `groupingsDown` and switched to `<format>Summary</format>` | Running a report is not the same as viewing the component built on it |
| 2 | Approval process never fired | Writing the demo runsheet, then checking `ProcessInstance` | Entry criteria read `Quote.Discount`, a read-only roll-up of quote line items this project never creates — always 0 | Custom `Quote.Discount_Percent__c` | An unreachable criterion raises no error. Submit a record and watch it |
| 3 | SLA path fired on long-closed cases | A data reload | `RT_Case_After_SLA_Escalation` had **no entry criteria**, so re-saving re-entered the Flow | Entry condition `Status != Closed` | After-save Flows run on every save, including ones you did not make |
| 4 | Every report returned one blank row | Opening the first report | No `<timeFrameFilter>`, so the report defaulted to the current period | Added `timeFrameFilter` with `INTERVAL_CUSTOM` | Date-scoped reports need an explicit window |
| 5 | Report counts too high | Numbers did not match SOQL | Outer joins padded the rows | `<outerJoin>false</outerJoin>` on the child table | Cross-check every report against a direct query |
| 6 | Row-level formula: *"Source field is invalid or not supported"* | Building the first-time-fix report | The source was a **checkbox** | Added `First_Time_Fix_Num__c`, a 1/0 formula field | Report formulas need numbers, not booleans |
| 7 | Restock Task silently never appeared | The Flow reported success | A Task's `WhatId` requires **Allow Activities** on the target object | Enabled Allow Activities on `Spare_Part__c` | A Flow succeeding is not the same as its action succeeding |
| 8 | Permission set deploy: *"Variable does not exist: tmpVar1"* | Deploy failure | The set granted only **custom** fields; standard fields on Case, Account and Opportunity are permissionable too | Granted the standard fields | — |

The order-of-execution step matters in #3: the escalation is an **after-save** Flow, so it
runs after validation and assignment rules, on every save — which is precisely why a reload
re-triggered it.

---

### Epic G — Web UI, Lightning Web Components and MVC (6 marks)

**User stories covered:** US-61 to US-68. **Six LWC bundles**, five placed on pages and one in
the utility bar.

#### G.1 Components and where they sit

| Component | Who uses it | Where |
|---|---|---|
| `machineTimeline` | Service Engineer, Manager | Machine record page, Timeline tab |
| `machineHealthDashboard` | Engineer, Manager | Machine record page, Health tab |
| `machineQrCode` | Everyone | Machine record page, Details |
| `engineerAssignmentBoard` | Service Manager | Service Control Room tab |
| `sparePartsInventory` | Inventory Manager | Inventory Desk tab |
| `machineScanner` | Everyone | **Utility bar**, app-wide |

**Figure G-1 — the record page with the LWC tabs and the QR code**

![Record page tabs and QR](screenshots/part7/7.1-record-page-tabs-and-qr.jpg)

**Figure G-2 — the machine timeline**

![Machine timeline](screenshots/part7/7.2-machine-timeline-EQ-1001.jpg)

**Figure G-3 — the Service Control Room tab**

![Service control room](screenshots/part7/7.9-service-control-room-tab-in-app.jpg)

#### G.2 JavaScript, template and CSS

The standard shape, using `@wire` for reactive reads and imperative Apex for actions:

```js
import { LightningElement, api, wire } from 'lwc';
import getTimeline from '@salesforce/apex/MachineTimelineController.getTimeline';

export default class MachineTimeline extends LightningElement {
    @api recordId;
    @wire(getTimeline, { machineId: '$recordId' })
    timeline;   // { data, error } — the template renders all three states from this
}
```

`@api recordId` is populated by the record page; the `'$recordId'` binding makes the wire
re-fire when it changes. Apex controllers are `@AuraEnabled(cacheable=true)` for reads, which
is what lets the platform cache them and `refreshApex` invalidate them.

#### G.3 Loading, empty and error states

Every component renders all three. The health component is the clearest example: a spinner
while the wire resolves, a "no readings yet" state when a machine has none, and a friendly
message on error rather than a raw exception.

**Figure G-4 — healthy state**

![Machine health healthy](screenshots/part7/7.3-machine-health-healthy.jpg)

**Figure G-5 — the filtered low-stock state**

![Low stock filter](screenshots/part7/7.7-low-stock-filter.jpg)

#### G.4 Action with toast and refresh

`sparePartsInventory` has a Restock action, and `machineHealthDashboard` has Simulate Normal
and Simulate Abnormal. Each calls imperative Apex, raises a `ShowToastEvent`, and calls
`refreshApex` so the number on screen changes without a page reload.

**Figure G-6 — simulate abnormal: the score drops to Critical and a case appears**

![Simulate abnormal](screenshots/part7/7.4-simulate-abnormal-critical.jpg)

**Figure G-7 — the inventory desk, and the badge after restocking**

![Spare parts inventory](screenshots/part7/7.6-spare-parts-inventory.jpg)

![After restock](screenshots/part7/7.8-after-restock-badge-1.jpg)

**Figure G-8 — the engineer assignment board, ranked**

![Assignment board](screenshots/part7/7.5-engineer-assignment-board-ranked.jpg)

The board ranks engineers on a weighted score: **40% skill, 30% availability, 20% location,
10% workload**. Every recommendation carries its reason, so a manager can defend the choice.

#### G.5 MVC mapping

| Layer | Files | Role |
|---|---|---|
| **Model** | `Installed_Machine__c`, `Machine_Reading__c`, `Case` and the service classes | The data and the rules that govern it |
| **View** | `.html` templates and `.css` in each bundle | What the user sees; no business logic |
| **Controller** | `MachineTimelineController`, `MachineHealthController`, `SparePartsController`, `EngineerAssignmentController`, `MachineLookupController` | `@AuraEnabled` methods marshalling between the two |

The controllers deliberately contain **no business logic** — they delegate to the service
classes, which is why the services are independently testable and why controller coverage is
high without the controller tests doing the heavy lifting.

---

### Epic H — Custom Reporting and Analytics (5 marks)

**User stories covered:** US-69 to US-75.

#### H.1 Custom report types and reports

**Five custom report types**, each joining a machine to one of its children:
`Machines_with_AMC_Contracts`, `Machines_with_Cases`, `Machines_with_Health`,
`Machines_with_Service_Visits`, `Service_Visits_with_Parts`.

**Seventeen reports** (the brief asked for nine), each answering a stated business question:

| Report | Business question | Format |
|---|---|---|
| `Total_Installed_Machines` | How many machines are in the field? | Summary |
| `Upcoming_Warranty_Expiries` | Which warranties lapse next? | Summary |
| `AMC_Renewals_Due_Next_90_Days` | What must sales chase this quarter? | Summary |
| `AMC_Revenue_by_Region` | Where does service revenue come from? | Summary |
| `AMC_Renewal_Rate` | Are we keeping contracts? | Summary |
| `Open_Service_Cases_by_Priority` | What needs attention today? | Summary |
| `SLA_Breaches_4_Hour_Escalations` | Where are we failing the SLA? | Summary |
| `Machine_Failures_by_Model` | Which model fails most? | Summary |
| `Repeat_Failure_Machines` | Which machines keep breaking? | Summary |
| `Quality_Reviews_by_Model` | Which models triggered a review? | Summary |
| `Machine_Risk_Tiers` | How is the fleet distributed by risk? | Summary + bucket |
| `Machine_Profitability_Revenue_vs_Cost` | Which machines actually make money? | Summary |
| `Engineer_Performance_and_First_Time_Fix_Rate` | Who fixes it first time? | Summary |
| `Spare_Parts_Consumption_and_Low_Stock` | What are we running out of? | Tabular |
| `Service_Demand_Region_by_Priority` | Where is the urgent work concentrated? | **Matrix** |
| `Machine_Service_History_Joined` | What is this machine's whole history? | **Joined** |

Thirteen summary, one tabular, one matrix, one joined.

**The matrix answers a question a summary report cannot.** `Open_Service_Cases_by_Priority`
already says *how much* work there is. It cannot say *where*, because a summary report groups
in one direction only — adding Region underneath Priority gives a nested list, not a
comparison. The matrix puts Region down and Priority across, so one row reads as a sentence:
Maharashtra has four High-priority cases against Gujarat's and Rajasthan's two each, out of
seven, four and four. That is a staffing decision, and it is invisible in a list.

Region is a **formula field** (`TEXT(Customer__r.Region__c)`). SOQL refuses to `GROUP BY` a
formula — this project hit that exact error while checking the data. The report engine groups
on it without complaint, which is a real reason to reach for a report rather than an
aggregate query.

**Figure H-1 — the matrix report**

![Matrix report](screenshots/part9/9.6-matrix-report-region-by-priority.jpg)

**The joined report puts three report types on one page.** `Machines_with_Cases`,
`Machines_with_Service_Visits` and `Machines_with_AMC_Contracts` all share `Installed_Machine__c`,
which is what makes them joinable, and the blocks are grouped across by **Machine Code**. The
result is the machine-history view the Timeline tab gives for one machine, but for the whole
fleet at once: EQ-1007's four cases sit on the same row band as its visits and its contract.

**Figure H-2 — the joined report, Cases block**

![Joined report](screenshots/part9/9.7-joined-report-cases-block.jpg)

**Figure H-3 — two blocks side by side**

Scrolling right brings the Service Visits block alongside the Cases block, still aligned on
the same machine. EQ-1009's three cases and its visit SV-00004 line up on one band.

![Joined report two blocks](screenshots/part9/9.8-joined-report-two-blocks-side-by-side.jpg)

> **A finding, and a trap worth knowing.** The matrix report deployed cleanly, was Active, and
> returned **nothing**. No error. A `Report` deployed without an explicit `<timeFrameFilter>`
> does not get "All Time" — it silently defaults to **Current FQ** on whatever date column the
> report type offers, here the machine's Commissioning Date. Fifteen records became zero. The
> fix is to state the filter:
>
> ```xml
> <timeFrameFilter>
>     <dateColumn>Installed_Machine__c$Commissioning_Date__c</dateColumn>
>     <interval>INTERVAL_CUSTOM</interval>
> </timeFrameFilter>
> ```
>
> Salesforce's own report builder warns about this in the empty-preview message — "Set the
> Commissioning Date filter to All Time" — but a metadata deploy says nothing at all. The same
> default bites every block of a joined report separately, along with a **Show Me: My installed
> machines** scope filter: six filters to change by hand for three blocks.

**Figure H-4 — Open Service Cases by Priority**

![Open cases by priority](screenshots/part9/9.4-report-open-cases-by-priority.jpg)

**Figure H-5 — AMC Revenue by Region**

![AMC revenue by region](screenshots/part9/9.5-report-amc-revenue-by-region.jpg)

#### H.2 Bucket fields, summary formulas, folder sharing

- **Bucket field:** `BucketField_Risk_Tier` on `Machine_Risk_Tiers`, grouping health scores
  into readable tiers rather than showing raw numbers.
- **Summary formulas:** two reports carry them, including the first-time-fix percentage,
  which is why `First_Time_Fix_Num__c` had to exist.
- **Folder:** all fourteen live in the `EquipCare_360` folder, shared to the manager and
  executive groups.

**One cross filter.** `Uncovered Machines - No AMC` answers a question a plain filter cannot:
*which machines have no AMC contract at all?* The absence of a related record is not a value
on the machine, so there is no field to filter on — only a cross filter expresses it.

**Figure H-10 — ten machines with no contract, cross-checked against SOQL**

![Cross filter](screenshots/part9/9.10-cross-filter-uncovered-machines.jpg)

Ten rows: Gujarat 6, Maharashtra 2, Rajasthan 2. `SELECT COUNT() FROM Installed_Machine__c
WHERE Id NOT IN (SELECT Installed_Machine__c FROM AMC_Contract__c)` also returns 10. It is
also a genuinely useful report rather than a feature demonstration — those ten machines are
the renewal pipeline nobody has called yet.

> **The metadata for a cross filter is undiscoverable by guessing.** Three deploys were
> rejected or silently ignored. `<primaryTableColumn>Installed_Machine__c</primaryTableColumn>`
> fails with "no CustomField named Installed_Machine__c"; `Installed_Machine__c.Id` **deploys
> successfully and is then dropped** — the report runs, returns all 20 rows, and
> `crossFilters` comes back `[]` from the Analytics API. The real value is the literal token
> **`CUST_ID`**:
>
> ```xml
> <crossFilters>
>     <operation>without</operation>
>     <primaryTableColumn>CUST_ID</primaryTableColumn>
>     <relatedTable>AMC_Contract__c</relatedTable>
>     <relatedTableJoinColumn>Installed_Machine__c</relatedTableJoinColumn>
> </crossFilters>
> ```
>
> Same lesson as the joined report in H.1: build it in the report builder, retrieve it, and
> read what Salesforce actually writes. A deploy reporting Succeeded is not the same as the
> org doing what you asked.

*Not built:* **report subscriptions.** A subscription emails a report on a schedule, and this
org has one active user besides the administrator — there is nobody to subscribe. Declared
rather than demonstrated.

#### H.3 Dashboard

**EquipCare 360 Executive Dashboard — nine components:**

| Type | Count | Why that chart |
|---|---|---|
| Metric | 5 | A single number the board reads at a glance: installed machines, revenue, renewals due, SLA breaches, repeat failures |
| Donut | 2 | Part-to-whole — case priority mix and risk-tier distribution, where the proportion matters more than the absolute |
| Bar | 1 | Ranking by model — horizontal, because model names are long |
| Column | 1 | Revenue by region — few categories, compared by height |

**Two filters**, Region and Machine Model, deployed as metadata. Dashboard filters map
**positionally**: the Nth `dashboardFilterColumns` on a component matches the Nth
`dashboardFilters` on the dashboard, so a component that cannot carry a filter simply has
fewer entries and the filter skips it.

**Figure H-6 — the dashboard, all regions**

![Dashboard all regions](screenshots/part9/9.1-executive-dashboard-all-regions.jpg)

**Figure H-7 — the Region filter**

![Region filter options](screenshots/part9/9.2-region-filter-options.jpg)

**Figure H-8 — the same dashboard filtered to Gujarat**

![Dashboard Gujarat](screenshots/part9/9.3-dashboard-filtered-gujarat.jpg)

The filtered view is the proof: every component narrows together, and the 8 Gujarat machines
were cross-checked against `SELECT COUNT() FROM Installed_Machine__c WHERE Region__c =
'Gujarat'`, which also returns 8.

#### H.4 Dynamic dashboards

This section used to read *"Not built. The dashboard runs as a fixed user."* **That was
wrong**, and finding out why is the useful part.

The Executive Dashboard has carried `<dashboardType>LoggedInUser</dashboardType>` since it was
built. What made it look fixed is that the file *also* carries a `<runningUser>` element,
two hundred lines further down:

```xml
<dashboardType>LoggedInUser</dashboardType>   <!-- line 44  -->
...
<runningUser>23p61a67f2...@agentforce.com</runningUser>   <!-- line 260 -->
```

Salesforce writes `runningUser` on retrieve whether or not it is in force; when
`dashboardType` is `LoggedInUser` it is simply ignored. Reading the tail of the file and not
the head produced a confident, false claim in this document — and the claim survived because
nobody opened the dashboard and read its own header back. The org had been saying so the whole
time:

> *As of 03-Dec-2026, 7:52 pm · **Viewing as PRATHURU MANASWINI***

**A second dashboard, where running as the viewer is the whole point.**
`EquipCare_360_My_Service_View` was built on 4 December 2026 as a deliberately dynamic
dashboard: three components — a Metric of machines the viewer can see, a bar chart of their
open cases by priority, and a table of repeat-failure machines — each scoped by the viewer's
own sharing rather than by a filter.

**Figure H-9 — the dynamic dashboard, running as the logged-in user**

![Dynamic dashboard](screenshots/part9/9.9-dynamic-dashboard-as-admin.jpg)

The header is the evidence: **"Viewing as PRATHURU MANASWINI"**, not a fixed running user.
Twenty machines, six High / two Medium / one Low open case, one repeat-failure machine in
Maharashtra.

*Not captured, and deliberately so:* **the same dashboard under a second user.** Not for want
of trying — the reason is worth recording rather than hiding:

| | |
|---|---|
| Salesforce licences | **4 of 4 used** |
| Active persona users | Karan Malhotra (Service Manager) only |
| Engineer personas | all deactivated to free seats |

A second screenshot therefore needs a user to be deactivated first, which is a change to the
org's accounts rather than a documentation task. **That was put to the project owner and
declined**, which is the right call: the evidence it would add is weak, and the cost is a
working persona. A Manager-versus-admin pair would prove nothing anyway, which is measurable
rather than assumed:

```
SELECT RecordId, HasReadAccess FROM UserRecordAccess
WHERE UserId = '005...' (Karan Malhotra) AND RecordId IN (every machine)

→ 20 of 20 readable, 20 of 20 editable
```

The Service Manager sees the entire fleet, so his dashboard and the administrator's would show
the same 20. The comparison that would actually demonstrate the mechanism is **engineer versus
manager**, because `Machines_To_Engineers` shares only the machines an engineer is allocated —
and that is exactly the pair whose users are deactivated. The mechanism itself is proved
instead by `SecurityModelTest` in F.1, which asserts the engineer's narrower access in Apex,
under `System.runAs`, without needing a licence seat at all.

---

### Epic I — Documentation, Presentation and Communication (5 marks)

#### I.1 Solution design document

Thirteen part write-ups in [`docs/`](.), Part 0 through Part 12, each with its own findings
section. They contain the **ERD** ([`ERD-EquipCare360.md`](ERD-EquipCare360.md)), the
**security matrix** ([Part 8](PART-08-Security.md), Step 8.4), the **automation inventory**
([Part 5](PART-05-Automation.md)) and the **Flow versus Apex decisions** (Part 5 and
[Part 6](PART-06-Apex.md)).

**The Flow versus Apex rule used throughout:** Flow for anything an administrator should be
able to change — field stamping, routing, scheduled renewals; Apex where the logic needs
loops, aggregation, or several objects in one transaction — pricing, health scoring, engineer
ranking, stock. Where a Flow needed Apex logic it calls an invocable method rather than
reimplementing it.

#### I.2 Git repository and README

Repository: `https://github.com/Manaswini9421/Salesforce-project`, with a README mapping all
thirteen parts, and one commit per part carrying its findings in the message.

*Not done:* **the Apex test run in a second org.** All 89 tests pass in the development org;
they have not been run anywhere else. See section 10.

#### I.3 Demo video

**Not yet recorded.** The script, timings and reset procedure are complete and rehearsable:

- [`DEMO-RUNSHEET.md`](DEMO-RUNSHEET.md) — twelve scenes, real elapsed times, per-scene
  fallbacks, shelf-life warnings
- [`demo-teleprompter.html`](demo-teleprompter.html) — the same runsheet as a page with a
  running clock and drift against plan
- [`scripts/apex/demo_prepare.apex`](../scripts/apex/demo_prepare.apex) and
  [`demo_reset.apex`](../scripts/apex/demo_reset.apex) — one-time setup and the per-run reset

Timestamps for the nine required steps map to the runsheet as follows:

| Step | Runsheet scene | At |
|---|---|---|
| Introduction | Open | 0:00 |
| App overview | Machine 360 | 0:45 |
| User interface | Warranty to AMC | 2:00 |
| Automation | Discount → Approval → Routing | 3:15–5:30 |
| Debugging | Repeat failure, then fire it live | 7:00–7:45 |
| Highlights | Health, Parts | 9:00–10:15 |
| Security | Security | 11:00 |
| Reports and dashboards | Close | 11:45 |
| Conclusion | Close | 12:30 |

**Confirm the required length with your trainer** — the guidelines say 5 to 10 minutes and
the project document says 15 to 20. This runsheet is timed at **12:30**.

#### I.4 Technical questions

**Multi-tenancy and governor limits.** One database and one application-server pool serve
every Salesforce customer, so each transaction gets a fixed ration — 100 SOQL, 150 DML,
10,000 ms CPU. The limits exist so one tenant cannot starve another. This build stays inside
them by bulkifying every service method and moving the nightly fleet-wide work into a batch,
where each chunk of 200 gets fresh limits.

**Key relationship choice.** `Machine_Reading__c` is Master-Detail to `Installed_Machine__c`
because a reading has no meaning without its machine, must inherit its sharing and is rolled
up; `AMC_Contract__c` is a Lookup because a contract has a commercial life of its own and
must survive the machine being re-pointed. The junction `Service_Part_Usage__c` has two
masters and carries the cost at time of use, so history stays accurate when prices move.

**Where Flow was chosen over Apex.** Field stamping, case routing, SLA escalation and the
90-day renewals are all Flow, because an administrator should be able to change a threshold
or a routing rule without a deployment. Pricing, health scoring, engineer ranking and stock
adjustment are Apex, because they need loops, aggregates and multi-object transactions that
Flow handles badly.

**How the security layers work.** Four layers, narrowest last: org-wide defaults close
everything (Private on the four commercial objects); the role hierarchy opens access upward;
sharing rules open specific slices sideways to groups; permission sets grant object and field
access additively — and field-level security hides the financial fields from engineers even
on records they can open.

**One bug fixed.** The dashboard's Metric components showed *"This report cannot be used as
the source for this component"*. Both source reports were **Tabular**, and a Metric needs a
grand total, which only a Summary report has. Fixed by adding a grouping and switching the
format. It was found only by opening the dashboard — every earlier check ran the reports
through `Reports.ReportManager`, where both run perfectly.

---

## 5. Testing

**Testing approach.** Four layers, each proving something the others cannot. **Apex tests**
(78, 96% coverage) prove the service logic, including negative paths and 200-record bulk
behaviour. **Scripted org tests** in [`scripts/apex/`](../scripts/apex/) exercise the Flows,
the approval and the triggers against real data and print what they found. **Login As** proves
the security model on screen for all five personas, cross-checked independently by querying
`UserRecordAccess`. **Data verification** re-reads every documented count out of the org
rather than trusting the loader. Testing was performed as the System Administrator and as all
five persona users.

### Test cases

| ID | Feature | Input | Expected | Result | Evidence |
|---|---|---|---|---|---|
| T-01 | Machine creation from Closed Won | Set an Opportunity to Closed Won | Machine created with an `EQ-nnnn` code, linked back; no duplicate on re-save | Pass | `scripts/apex/test_flow1_closed_won.apex` |
| T-02 | Validation rules | Save a machine with a bad code, a contract ending before it starts, a negative stock figure | Each save blocked with its message | Pass | `scripts/apex/test_validation_rules.apex`; Figures D-1, D-2 |
| T-03 | Case routing to queue | Create a Case | Owner becomes `Unassigned_Service_Cases` | Pass | Figure B-8 |
| T-04 | SLA escalation | Leave a case unassigned 4 hours | Escalates; an assigned case does not | Pass (both directions) | Part 5 |
| T-05 | Stock ledger | Record part usage | Transaction written, stock reduced, low-stock alert fires | Pass | `scripts/apex/test_flow4_stock.apex`; Figures G-7 |
| T-06 | Quote discount approval | Discount Percent 12, submit | Status → Needs Review, locked, routed to the manager; approve → Approved | Pass | Figures D-11 to D-14; `part5_prove_approval.apex` transcript |
| T-06a | Screen flow intake | Launch **Log a Breakdown** on EQ-1020, pick "Abnormal noise", "Stopped", describe it | Case created, Type Breakdown, Priority **High** derived from severity, owner = Unassigned Service Cases queue, machine and account stamped | Pass | Case 00001056; Figures D-15 to D-17 |
| T-07 | AMC pricing | Price a machine under 2 years old | 6% of the **model's base price**, plus ₹5,000 per repeat breakdown | Pass | `part6_test_pricing.apex`; Figure D-10 |
| T-08 | Health scoring | Simulate an abnormal reading | Score falls to Critical, preventive case raised | Pass | Figures G-6, E-5 |
| T-09 | Repeat failure | Third breakdown inside 90 days | Machine flagged, Quality Review case opened | Pass | Figures E-6, E-7 |
| T-10 | Engineer assignment | Press Assign on the board | Highest-scoring available engineer allocated, with reason | Pass | Figure G-8 |
| T-11 | Nightly batch | Run `MaintenanceBatch` | Completes; health, failures, financials and plans refreshed | Pass | Figure E-4 |
| T-12 | Security — engineer | Login As the engineer | Own cases only; no AMC tab; financial fields hidden | Pass | Figures C-5, C-6, C-3 |
| T-13 | Security — sales | Login As Ananya Rao | AMC readable; machine record denied | Pass | Figures C-9, C-10 |
| T-14 | Security — inventory | Login As Divya Menon | Full CRUD on parts; machine denied | Pass | Figures C-13, C-14 |
| T-15 | Security — executive | Login As Rohan Gupta | Read everywhere, edit nowhere | Pass | Figure C-15 |
| T-15a | Matrix report | Run Service Demand - Region by Priority | 3 regions down, 3 priorities across, 15 records; Maharashtra 4 High | Pass | Figure H-1 |
| T-15b | Joined report | Run Machine Service History (Joined) | Three blocks grouped across by machine code, each returning rows | Pass | Figures H-2, H-3 |
| T-16 | Dashboard filter | Filter to Gujarat | Every component narrows; count matches SOQL (8) | Pass | Figures H-6, H-8 |
| T-17 | Bulk, 200 records | Price 200 machines; insert 200 usages | 200 results; ledger correct; no limit breach | Pass | `AMCPricingServiceTest`, `InventoryServiceTest` |
| T-24 | Trigger bypass and guard | Bypass `CaseTriggerHandler`, insert three breakdowns on one machine, lift the bypass | No Quality Review raised while bypassed; `clearBypass` restores it | Pass (2 tests) | `TriggerHandlerTest`; E.3 |
| T-20 | Record type stamping | Insert Cases of Type Breakdown, Electrical, Preventive Maintenance, Quality Review with no RecordTypeId | Each stamped with the matching record type; a conflicting RecordTypeId is corrected | Pass (4 tests) | `CaseRecordTypesTest` |
| T-21 | SLA applies to breakdowns only | Inspect `SLA_Breached__c` by record type | 3 genuine breaches, all Breakdown; the 4 false ones on scheduled work cleared | Pass | B.2; `fix_false_sla_breaches.apex` |
| T-22 | Duplicate machine blocked | Insert a machine reusing an existing serial number | `DUPLICATES_DETECTED`, insert refused with the rule's message | Pass | B.6; `test_duplicate_rule.apex` |
| T-23 | Lookup filter | Required filter on `Case.Installed_Machine__c` | Machine must match the case's account, or the account must be blank; all 89 tests still pass | Pass | A.3 |
| T-19 | Dynamic dashboard | Open **My Service View** | Header reads "Viewing as <the current user>"; components scoped by the viewer's own sharing, not by a filter | Pass | Figure H-9 |
| T-18 | Security in Apex, under `System.runAs` | Run as a Service Engineer and as a Sales Executive | Engineer: AMC Contract not accessible and a `WITH USER_MODE` query throws; machine readable but **not** updateable; `Sale_Value__c`, `Profit__c`, `Total_AMC_Revenue__c` invisible. Sales: the identical query is permitted, and `Annual_Fee__c` is readable | Pass (4 tests) | `SecurityModelTest`; Figure F-0; F.1 |

> **Format note.** The template asks for a paired *T-nn input* and *T-nn output* screenshot
> under each row. The evidence above is a mixture of figures, committed script transcripts
> and test assertions rather than paired before/after screenshots. Re-shooting the set in
> that exact format is listed in section 10.

**Apex tests and UAT.** Overall coverage **96%**; lowest class `TriggerHandler` at **76%**
(above the 75% minimum). Figure F-1 and
[the full transcript](test-runs/2026-12-03-RunLocalTests.txt) are the evidence. The
**200-record bulk test passes** in two separate test classes (T-17). A 10-case UAT script
with video timestamps does not yet exist, because the demo video has not been recorded — the
twelve-scene runsheet in [`DEMO-RUNSHEET.md`](DEMO-RUNSHEET.md) is the basis for it.

---

## 6. Advantages and Disadvantages

**Advantages**

- **One record tells the whole story.** Opening `EQ-1001` shows the customer, the warranty
  countdown, the contract, every fault, every part fitted, the current health score and a QR
  label, on one page. Before this, that answer needed three systems and a phone call.
- **The business can change the rules without a developer.** Failure thresholds, the 90-day
  renewal window and the SLA clock live in Custom Metadata and Flow. An administrator edits a
  threshold in Setup; nothing is deployed.
- **Every assignment can be defended.** The board scores engineers 40/30/20/10 on skill,
  availability, location and workload, and shows the reason for each recommendation — so a
  manager can explain to a customer why that engineer was sent.
- **Security is provable, not asserted.** Sixteen Login As screenshots plus independent
  `UserRecordAccess` queries mean each row of the access matrix was demonstrated twice.

**Disadvantages and limitations**

- **IoT readings are simulated.** There is no physical sensor; a button inserts a reading.
  *Handled by* routing it through the same service a real integration would call, so swapping
  in a Platform Event changes the source and nothing else.
- **"Predictive" maintenance is rule-based, not machine learning.** It is predictive in the
  sense of acting before failure, not of learning from history. *Handled by* saying so
  plainly rather than overselling it.
- **The Developer Edition licence ceiling shapes the demo.** Four Salesforce licences, three
  permanently used. The five personas cannot be active together, which is why the approval
  demo has the administrator submit and Karan approve. *Handled by* a rotation script and by
  documenting the constraint instead of hiding it.
- **A Flow race is possible on the last unit of a part.** Two simultaneous usages could both
  pass the stock check. *Handled by* noting it; the fix in production is a row lock or moving
  the check into the Apex stock service.
- **The QR image comes from a public service**, so the machine code leaves the org in an
  image URL. Production would bundle a QR library as a static resource.
- **Several template milestones were never built** — record types, duplicate
  rules, matrix and joined reports, UML, the demo video. Section 10 lists them all rather
  than leaving an evaluator to discover them.

---

## 7. Future Scope

- **Replace the simulated readings with a real IoT feed** over Platform Events, so the
  existing health-scoring path runs unchanged on live telemetry.
- **Predictive scoring that learns**, using Einstein or an external model over the accumulated
  reading and failure history, instead of fixed thresholds.
- **A customer portal** on Experience Cloud: log a fault, watch the engineer's ETA, approve a
  quote and see the machine's service history without phoning anyone.
- **Field-service scheduling and route optimisation**, so the assignment board proposes not
  just who but when and in what order.
- **Payment and messaging integration** — collect AMC renewal payments in-flow, and send
  WhatsApp or SMS updates when an engineer is dispatched.

---

## 8. Conclusion

EquipCare 360 is a working Salesforce application that follows an industrial machine through
its entire life: twelve custom objects, eleven Flows, an approval process, nineteen production Apex
classes, three triggers, a nightly batch, six Lightning Web Components, seven permission sets,
seventeen reports and a nine-component executive dashboard, all deployed and all verified
against real data. For the business it closes the gap between selling a machine and servicing it — renewals
are raised automatically, faults reach a qualified engineer with the SLA clock enforced, stock
falls as parts are fitted, and a failing machine is flagged before the customer complains.

What the build actually taught me is narrower and more useful than the feature list.
**Deploying a component is not the same as exercising it.** Two of the worst defects in this
project — an approval process that could never fire and two dashboard components that could
never render — were both deployed, active, and completely silent about being broken. Neither
was found by a test. Both were found by *looking at the thing a user would look at*. That
habit, and the discipline of reading every number back out of the org instead of trusting
what I thought I had built, is the part I will carry into a Salesforce Developer role.

The project has been tested — 89 Apex test runs at 96% coverage, twenty-four end-to-end test cases,
and the security model proved persona by persona — and documented in thirteen part write-ups
plus this document. Section 10 states honestly what remains undone.

---

## 9. Appendix

**A. Object and field dictionary**

Seventeen objects carry custom fields. Full definitions:
[`force-app/main/default/objects`](../force-app/main/default/objects).

| Object | Custom fields | Object | Custom fields |
|---|---|---|---|
| `Installed_Machine__c` | 18 | `Machine_Reading__c` | 5 |
| `Service_Visit__c` | 10 | `Machine_Health__c` | 5 |
| `Engineer_Allocation__c` | 9 | `Inventory_Transaction__c` | 5 |
| `AMC_Contract__c` | 9 | `Machine_Model__c` | 4 |
| `Machine_Threshold__mdt` | 7 | `Quote` | 3 |
| `Spare_Part__c` | 6 | `Opportunity` | 3 |
| `Engineer_Skill__c` | 6 | `Case` | 3 |
| `Service_Part_Usage__c` | 5 | `Account` | 2 |
| `Maintenance_Plan__c` | 5 | | |

**B. Full-size ERD** — [`ERD-EquipCare360.md`](ERD-EquipCare360.md) and Figure 3-1.

**C. Code listings and validation rule formulas** —
[`force-app/main/default/classes`](../force-app/main/default/classes) (Apex),
[`flows`](../force-app/main/default/flows) (Flows), and each object's `validationRules`
folder.

**D. Demo video link and UAT timestamps** — not yet recorded. Script and timings:
[`DEMO-RUNSHEET.md`](DEMO-RUNSHEET.md).

**E. References** — Salesforce Developer Documentation (Apex Developer Guide, Lightning Web
Components Developer Guide, SOQL and SOSL Reference, Metadata API Developer Guide); Trailhead
modules on Data Modeling, Data Security, Flow Builder, Apex Testing and Lightning Web
Components; Salesforce Help on approval processes, report types and dashboard filters.

---

## 10. Gap register — read this before submitting

Everything in this document that the org does **not** contain, in one place, so nothing is
discovered by an evaluator first. Ordered by marks at risk.

### Closed: Epic D now has its evidence (12 marks)

Part 5 was built without photographing anything, which left the largest epic by marks as the
thinnest by evidence. All nine missing figures were captured in the org on **4 December 2026**
and are Figures D-1 to D-14: the Flows list with all ten active, three Flow Builder canvases,
the fault handler, the approval process in Setup, a Quote submitted at 12% and approved, its
approval history, and a validation rule refusing a save.

Two things were fixed rather than photographed while capturing them:

- The **Approval History related list was missing from the Quote layout**. It is now on the
  layout; see Figure D-14.
- The gap list said to capture "a record in `SF_Log_Flow_Fault`". There is no such object —
  `SF_Log_Flow_Fault` is a reusable **subflow** that emails the administrator. The claim was
  corrected in D.2 and F.3.

### Closed: F.1 `System.runAs` tests

Written on 4 December 2026 as `SecurityModelTest.cls` — four tests, all under `System.runAs`,
covering the Service Engineer and the Sales Executive. The suite is now 83 runs at 96%
coverage. See F.1 for what each one pins down, and Figure F-0.

Writing them turned up three things the hand-checks had missed: the **C.2 access matrix was
wrong** about the Manager and `AMC_Contract__c` (now corrected); nothing had ever verified
that the `Machines_To_Engineers` sharing rule's Edit grant **does not** widen the engineer's
object-level access (it does not, and a test now says so); and the `Annual_Fee__c` field-level
security defect, closed below.

### Closed: record types, Path, duplicate rules and a lookup filter — and the bug underneath them

Four register rows closed on 4 December 2026, and the first one was not the paperwork exercise
it looked like.

**B.2 Record types.** The register's own suggested fix was *"declare: no process in this build
forks by record type."* Checking whether that was true is what found the defect.
`RT_Case_After_SLA_Escalation` fired on every Case with a machine, so preventive-maintenance
work the nightly batch raised at 2am was escalated on the same four-hour clock as a
customer-down breakdown. **Four of the seven SLA breaches in this org were false** — the
breach report and the dashboard component had been overstating by more than double. Three Case
record types now carry the distinction in their support processes, the flow filters on record
type, and the historic flags are cleared. See B.2.

A second trap came with it: a before-insert trigger never sees a null `RecordTypeId`, because
the platform has already filled in the running user's default. The obvious guard stamps
nothing and every Case takes the admin's default — correct-looking nine times in fifteen. See
B.2 again, and `CaseRecordTypesTest`.

**B.3 Path**, on the Breakdown record type, four steps with real guidance text. Deploying it
turned out to be three things rather than one: the `PathAssistant`, the component in the
record page header, and the org-wide setting. Two of the three fail silently.

**B.6 Duplicate and matching rules** on `Installed_Machine__c`, blocking on serial number,
proved by a script that tries it. Needed two deploys, because matching rules activate
asynchronously.

**A.3 One lookup filter** on `Case.Installed_Machine__c` — the machine must belong to the
case's account. Required rather than optional, so it binds Apex and the API too; all tests
still pass, which is how that was checked rather than hoped.

### Closed: H.4 dynamic dashboard — and the gap that was never a gap

This register listed *"H.4 Dynamic dashboard — Not built"*. It was built. The Executive
Dashboard has had `<dashboardType>LoggedInUser</dashboardType>` all along; the file also
carries a `<runningUser>` element two hundred lines lower, which Salesforce writes on retrieve
and ignores when the type is `LoggedInUser`. Reading the tail of a file instead of the head
produced a false "not built" that then propagated into H.4 and into this register, and it
survived because nobody opened the dashboard and read its own header, which says
**"Viewing as ..."** in plain language. Worse, [Part 9](PART-09-Reports-Dashboard.md) had it
right the whole time — its own checklist reads *"Executive Dashboard with nine components,
run as the logged-in user."* The summary document contradicted the part write-up it was
summarising, and nothing caught it because nothing compares the two.

That is the same lesson this project keeps learning from the other direction. Deploying a
component is not the same as exercising it — and reading the source is not the same as reading
the org.

A second dashboard was built anyway, on 4 December 2026, because the Executive Dashboard being
dynamic is arguably a design accident rather than a decision:
`EquipCare_360_My_Service_View`, three components, each scoped by the viewer's own sharing.
See H.4 and Figure H-9.

**Accepted, not outstanding:** the same dashboard photographed under a *second* user will not
be captured. All four Salesforce licences are in use, every engineer persona is deactivated,
and the only other active user is the Service Manager — who reads all 20 of 20 machines, so
his view and the administrator's would be identical. The pair that would demonstrate anything
is engineer versus manager, and freeing that seat means deactivating a working persona. Put to
the project owner on 4 December 2026 and declined, on the grounds that the evidence is weak
and the cost is real. The underlying access difference is asserted instead by
`SecurityModelTest` in F.1, under `System.runAs`, which needs no licence seat — a better proof
than a screenshot in any case, because it runs again every build.

### Closed: `Annual_Fee__c` is now readable by Sales

Found by the tests above, decided by the project owner, closed on 4 December 2026.
`EquipCare_Sales_Executive` had `readable=false` on `AMC_Contract__c.Annual_Fee__c` while the
Manager and the Executive both had it `true` — and Sales already read the same figure
downstream on the renewal Opportunity priced from that fee. It now has `readable=true`,
`editable=false`: Sales reads the fee to price a renewal, and does not set it.

The pinning test `salesExecutiveCannotReadTheAnnualFee_underReview` failed by name once the
read was granted, which is what it was written to do, and has been replaced by
`salesExecutiveCanReadTheAnnualFee`. Narrative, the failure transcript and the org read-back
are in C.3; the finding itself is in F.1.

### Closed: H.1 matrix and joined reports

Both built on 4 December 2026 and both return data — see H.1 and Figures H-1 to H-3.
`Service_Demand_Region_by_Priority` is a matrix, Region down by Priority across;
`Machine_Service_History_Joined` is a three-block joined report on the shared
`Installed_Machine__c` object, grouped across blocks by machine code.

The joined report was built in the report builder rather than hand-written, because the
`MultiBlock` metadata shape is not what it looks like: blocks are `<block>` elements with a
`blockId` of `B0`/`B1`/`B2` and a `joinTable` naming the shared object, not the `<reportBlocks>`
the name suggests. It was retrieved into source afterwards, so the repository has it.

### Closed: D.3 screen flow (was the largest "never built" item)

`SCR_Log_Breakdown` was built, deployed, activated and run end to end on 4 December 2026 —
see D.3 and Figures D-15 to D-17. It is reachable from the **Log a Breakdown** quick action on
any Installed Machine, and the Case it creates lands in the Unassigned Service Cases queue
like any other, so it inherits the existing SLA and repeat-failure automation rather than
sitting beside it.

This also removes the weakest argument in the document: that LWC did the screen flow's job.
Both now exist, and they do different things — the components read and act on existing data,
the screen flow guides someone through creating it.

### Closed: the last seven build items

All closed on 4 December 2026. Each links to the section that carries the detail.

| Milestone | What was built | Where |
|---|---|---|
| E.7 UML class diagram | Mermaid class diagram of every Apex class, with a reading guide | [`UML-Apex-Classes.md`](UML-Apex-Classes.md), E.7 |
| E.3 Recursion guard / trigger switch | Per-handler-per-context guard on update; an Apex bypass and a `Bypass_Triggers` custom permission | E.3, `TriggerHandlerTest` |
| D.1 Validation bypass permission | `Bypass_Validation` on `Breakdown_Needs_Machine`, held only by `Data_Load_Admin` | D.1 |
| C.2 Permission set groups | `EquipCare_Service_Desk` groups the three service-desk sets | C.2 |
| H.2 Cross filter | `Uncovered Machines - No AMC` — 10 rows, SOQL-matched | H.2, Figure H-10 |
| B.6 Storage Usage | Setup screenshot: 370 KB of 5 MB, 7% | B.6, Figure B-9 |
| C.6 Field history tracking | Case History related list showing a tracked Record Type change | C.6, Figure C-16 |

**The cross filter was the one that bit.** `<primaryTableColumn>Installed_Machine__c.Id</...>`
**deploys successfully and is then silently dropped** — the report runs and returns every row.
The value Salesforce actually wants is the literal token `CUST_ID`, which no amount of reading
the field names would have produced. Found the same way as the joined report: build it in the
UI, retrieve it, read what the org wrote. See H.2.

### Declared, not built — and why

These are template milestones this build does not contain. Each is a decision with a reason,
not an omission.

| Milestone | Why not |
|---|---|
| C.5 Teams and manual sharing | Both grant access **per record, by hand**. Every access rule here is categorical — by region, by persona, by object — so four sharing rules cover it, and unlike a manual share they are testable. |
| E.5 Queueable, Platform Events, callouts | Nothing in scope needs them. There is no external system to call, no cross-transaction handoff, and the one long-running job is a Batchable, which is the right tool for 200-record chunks. |
| H.2 Report subscriptions | A subscription emails a report on a schedule. This org has one active user besides the administrator; there is nobody to subscribe. |
| B.2 Record types beyond Case | Account, Opportunity and the custom objects do not fork. Case did, and that is where they are. |

### Evidence not captured, with the reason

| Needed | Why it is not here |
|---|---|
| B.5 Data loading screenshot | The load is real and the failed-row file is committed; it was simply never photographed, and the data cannot be re-loaded into an org that already holds it without first deleting it. |
| F.3 Debug logs / Flow debug | Logs were used throughout the build — the transcripts in `scripts/apex/` are the output. A trace-flag screenshot was never taken. |
| I.2 Second-org test run | Needs a second Developer Edition org, which is a sign-up rather than a build step. All 89 tests pass here. |
| H.4 Dashboard under a second user | All four Salesforce licences are in use; see the H.4 entry above for the full reason and the measurement behind it. |
| Section 5 paired T-nn screenshots | Evidence exists as figures and Apex transcripts rather than paired input/output shots. |

### Outstanding regardless

- **Demo video** — not recorded. Script, timings and reset are ready in
  [`DEMO-RUNSHEET.md`](DEMO-RUNSHEET.md), and the presentation script is in
  [`PRESENTATION-SCRIPT.md`](PRESENTATION-SCRIPT.md).
- **Personal details** — learner name and ID, batch, trainer, submission date at the top of
  this document.
- **Project title** — confirm with your trainer whether EquipCare 360 is accepted, since the
  template lists four other names.

### Shelf life

Two demo scenes depend on dates. **EQ-1005's older breakdown leaves the 90-day window on
1 January 2027**, after which the live repeat-failure reveal stops firing. The reset script
warns when `EQ-1005 breakdowns/90d` reports 1 instead of 2. Regenerate the sample data if you
are demonstrating after that date.
