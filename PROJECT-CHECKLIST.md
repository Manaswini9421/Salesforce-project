# EquipCare 360 — Master Build Checklist

Tracks progress against `EquipCare 360 — Complete Step-by-Step Build Guide.pdf`.
Tick a Part only when its **Checkpoint** in the guide passes.

---

## Part 0 — Read this first ✅ COMPLETE

Part 0 has no Checkpoint box in the guide; it is comprehension work. These are its real deliverables:

- [x] Full guide read and structure mapped (147 pages, Parts 0–12, all Steps indexed)
- [x] The product story understood: sold → installed → warranty → AMC → breakdown → repair with parts → monitored
- [x] The four layers understood (Data → Logic → Interface → Control & insight) and why you build bottom-up
- [x] The six build-order rules recorded (schema before data; data before automation; Flows before Apex; logic before LWCs; security late but designed early; tests alongside Apex)
- [x] Conventions recorded (exact API names; What/Why/Role; commit after every phase; stop at every Checkpoint)
- [x] All **14 blueprint gaps and their fixes** written down — these change the schema in Part 2, so they must be known before any object is created
- [x] Glossary of 22 terms captured
- [x] Written up at `docs/PART-00-Project-Understanding.md`
- [x] 8-week schedule and weekly gates noted

## Part 1 — Environment and app setup (Week 1, D1–2) ✅ COMPLETE

Write-up: `docs/PART-01-Environment-Setup.md` · Screenshots: `docs/screenshots/part1/`
Org: **orgfarm-b7bf90ecdb-dev-ed** (Developer Edition)
Repo: https://github.com/Manaswini9421/Salesforce-project

Checkpoint items from the guide:

- [x] Org currency INR, time zone India Standard Time — English (India) / Asia/Kolkata / INR
- [x] My Domain deployed — `orgfarm-b7bf90ecdb-dev-ed.develop.my.salesforce.com`
- [x] Licence count noted and the user plan chosen — **4 Salesforce licences, 2 free**; rotation plan recorded
- [x] `sf org list` shows the org; project pushed to GitHub
  - [x] `sf org list` shows alias `equipcare` as default
  - [x] Git identity set; Part 0 and Part 1 committed as separate phases
  - [x] Pushed to `Manaswini9421/Salesforce-project` on branch `main`
- [x] Quotes enabled — plus related list on all four Opportunity layouts
- [x] Queue and four Public Groups created — `Unassigned_Service_Cases` + 4 groups
- [x] "EquipCare 360" app opens from the App Launcher — 9 tabs in guide order

Also outstanding (not a checkpoint item, but needed by Part 6):

- [x] Install Java JDK 17 or 21 — **Microsoft OpenJDK 21.0.13.1 LTS**, installed to
  `C:\Program Files\Microsoft\jdk-21.0.13.103-hotspot` with
  `winget install --id Microsoft.OpenJDK.21`
- [x] Point `JAVA_HOME` at it — the installer set the **machine** variable, but the **user**
  variable still held the deleted Android Studio path, and a user variable wins. That was the
  real fault; both now agree.
- [x] Install the Salesforce Extension Pack in VS Code — `salesforce.salesforcedx-vscode`
  v68.16.0 and its 20 bundled extensions, including `-apex`, `-lwc`, `-soql` and `-core`
- [x] Apex language server **proved to start** — it answered an LSP `initialize` with its full
  capability set and scanned the system Apex types with no error (see Part 12, Step 12.5)

## Part 2 — Data model (Week 1, D3–7) ✅ COMPLETE

Write-up: `docs/PART-02-Data-Model.md` · ERD: `docs/ERD-EquipCare360.md` · Screenshots: `docs/screenshots/part2/`
Built as metadata source and deployed with `sf project deploy start`.

- [x] Two Global Value Sets (`Machine_Types`, `Regions`)
- [x] Account gains `Region__c` and `Account_Code__c` (External ID)
- [x] **12 custom objects** created — 86 custom fields on them
- [x] Every relationship matches Step 2.1; junction has Service Visit as the **first** master
- [x] Four roll-up summaries / dependent formulas (`Total_Labour_Cost__c`, `Parts_Cost__c`, `Total_Used__c`, `Profit__c`)
- [x] Case / Opportunity / Quote gain 10 fields; Case.Type and Opportunity.Type gain 6 picklist values
- [x] Five 🔒 financial fields restricted to System Administrator via deployed `Admin.profile`
- [x] `Machine_Threshold__mdt` with 7 fields and **5 records**, verified by SOQL
- [x] 12 custom tabs added to the EquipCare 360 app (21 tabs total)
- [x] ERD produced from the deployed metadata + Schema Builder capture
- [x] Allow Search on **all 12** objects — verified `searchable = true` for every one

## Part 3 — Validation rules, layouts, Dynamic Forms (Week 2, D1–3) ✅ COMPLETE

Write-up: `docs/PART-03-Configuration.md` · Screenshots: `docs/screenshots/part3/`

- [x] All 8 validation rules active, each tested once (10/10 checks passed)
- [x] Field history tracking confirmed on 6 objects
- [x] Installed Machine, Case and Service Visit page layouts rebuilt
- [x] Compact layout assigned (highlights panel)
- [x] Five list views created
- [x] Search layouts for Installed Machine and Spare Part
- [x] Test machine created, Warranty End Date verified as 31 Dec 2027, then deleted
- [x] **Dynamic Forms pages for Installed Machine and Case**, with component visibility rules, activated as the record view
- [x] Remove the EQ-9001 checkpoint record before Part 4 (`scripts/apex/checkpoint_test_machine_cleanup.apex`)
- [x] *Part 7:* Timeline and Health tabs added to the Installed Machine page

## Part 4 — Sample dataset and bulk load (Week 2, D4–7) ✅ COMPLETE

Write-up: `docs/PART-04-Sample-Data.md` · Data: `data/` · Generator: `scripts/data/make_equipcare_data.py`

- [x] Ten CSV files generated from the guide's spec, with dates relative to a reference day
- [x] All 10 files loaded in order — **145 records, 0 failures**
- [x] Five engineer Users created (Manaswini Prathuru active, four deactivated to free licences) and added to the Service Engineers group
- [x] 15 Engineer_Skill__c records loaded, three per engineer
- [x] All relationships resolved by External ID, no Salesforce Ids in the dataset
- [x] Upsert proof: 11 rows in, account count 10 → 11, existing row updated not duplicated
- [x] All six Step 4.8 verification queries match
- [x] Two genuine load failures captured in `data/load-results/` as troubleshooting evidence
- [x] CSV folder committed to Git
- [x] **Step 4.3** — Set Audit Fields enabled, `Data_Load_Admin` deployed and assigned, 10 Cases reloaded with their real `CreatedDate`, permission set then unassigned
- [x] Flow 3 gained `Status != Closed` entry criteria — the reload exposed that it queued historical closed Cases
- [x] *Part 6 reminder:* do **not** filter on `Engineer__r.IsActive` in `EngineerAssignmentService` — four of the five engineers are inactive (honoured, and recorded as a comment in the class)
Verification numbers all match (20 / 4 / 3 / 2 / 30).

## Part 5 — Flows and the Approval Process (Weeks 3–4) ✅ COMPLETE

Write-up: `docs/PART-05-Automation.md` · Flows: `force-app/main/default/flows/`

- [x] Step 5.0 groundwork — custom label, 2 notification types, email folder + 2 templates + 2 alerts
- [x] `SF_Log_Flow_Fault` subflow, wired as the fault path of every element in every Flow
- [x] Flow 1 — Closed Won creates the machine, codes it, links back, raises a Task; **no duplicate on re-save**
- [x] Flow 2 — both scheduled renewal Flows active, cron registered for 02:00 IST
- [x] Flow 3 — new Cases land in the queue; unassigned escalates, assigned does not (**tested both ways**)
- [x] Flow 4 — price frozen, Out movement, stock reduced, restock Task raised
- [x] Approval Process — 10% entry criteria, manager approver, lock on submit
- [x] All 10 Flows verified Active by query
- [x] *Part 6:* add the Calculate AMC Price action to both renewal Flows
- [x] *Part 8:* Sales Executive's Manager set (Ananya Rao → Karan Malhotra) and all four groups populated — read back from the org
Closed-Won creates a machine; Case reaches the queue; unassigned Case escalates after 4 hours; part usage reduces stock.

## Part 6 — Apex (Week 5) ✅ COMPLETE

Write-up: `docs/PART-06-Apex.md` · Classes: `force-app/main/default/classes/` · Triggers: `force-app/main/default/triggers/`

- [x] **14 classes and 3 triggers deploy without errors** — 17/17 components, first attempt
- [x] One trigger per object, handler pattern, bulkified, `WITH USER_MODE` / `as user` throughout
- [x] Two deliberate `without sharing` classes (`SystemAccess`, `MachineFailureService`), each with its reason in a comment
- [x] No hard-coded thresholds — all limits read from `Machine_Threshold__mdt`
- [x] Step 6.12 catch-up batch run — all six expected results match (10 health records, EQ-1004/EQ-1009 Critical, EQ-1006 Warning, 2 preventive Cases, EQ-1007 flagged, EQ-1005 not)
- [x] Step 6.13 live reading test — EQ-1001 went Critical, score **15**, Preventive Case raised, then restored to Healthy/76
- [x] Step 6.13 ranked assignment — all five engineers scored; the location weight decides between two equally skilled engineers
- [x] Stock block tested, including the bulk case (two lines fine apart, blocked together)
- [x] Pricing verified — EQ-1001 at exactly **₹60,000**
- [x] Nightly job scheduled — `EquipCare Nightly Maintenance`, now genuinely 01:00 IST
- [x] `Calculate AMC Price` wired into both renewal Flows, feeding Opportunity `Amount`, Quote `Proposed_Amount__c` and `Renewal_Priority_Score__c`
- [x] Admin user moved to Asia/Kolkata / en_IN — Part 1 set the org default, but this user predated it
- [x] Both renewal Flows run end to end — 8 priced renewals, EQ-1001 Opportunity at **₹60,000**, all 4 contracts scored
- [x] `Proposed_Amount__c` and `Source_AMC__c` added to the Quote page layout (Part 3 never covered Quote)
- [x] Ten screenshots captured — `docs/screenshots/part6/`
Abnormal reading creates one Preventive Case; the 3rd breakdown flags the machine.

## Part 7 — Lightning Web Components (Week 6) ✅ COMPLETE

Write-up: `docs/PART-07-Lightning-Web-Components.md` · Components: `force-app/main/default/lwc/` · Screenshots: `docs/screenshots/part7/`

- [x] Five Apex controllers deployed
- [x] Six component bundles deployed — timeline, health dashboard, assignment board, inventory, QR code, scanner
- [x] `QR_Server` CSP Trusted Site deployed as metadata; the QR image renders
- [x] Installed Machine record page rebuilt with a **Details / Timeline / Health** tabset, QR in the sidebar
- [x] Two App Pages + tabs — Service Control Room, Inventory Desk — with profile tab visibility
- [x] **Every row in Step 7.10 passes** (see the write-up for the one caveat on Assign)
- [x] Simulate **Abnormal** drives EQ-1001 Healthy → Critical and raises a Preventive Case, live
- [x] Test side effects reverted — Part 4 numbers still hold (30 readings, 2 low-stock parts)
- [x] **Utility bar** — `machineScanner` deployed into the bar as **Scan Machine**, `utility:search`. The block was a missing `<type>decorator</type>` on the `label` and `icon` properties (Part 7, finding 3). Seen working: `7.10`–`7.12`
- [x] EquipCare 360 navigation — fixed; Service Control Room and Inventory Desk now appear as tabs in the app
Every row in Step 7.10 passes.

## Part 8 — Multi-tier security (Week 7, D1–5) ✅ COMPLETE

Write-up: `docs/PART-08-Security.md` · Generator: `scripts/metadata/gen_part8_permsets.py` · Screenshots: `docs/screenshots/part8/`

- [x] Org-Wide Defaults deployed as metadata — Private on Case, Opportunity, Installed Machine, AMC Contract, Engineer Allocation
- [x] Role hierarchy: Executive > Service Manager > Service Engineer, plus Sales Executive and Inventory Manager
- [x] All five engineers share **one** role — the mechanism behind "engineers cannot see each other's Cases"
- [x] **Three** sharing rules: machines to Service Engineers, AMCs to the Sales Executive role, and parts to Inventory Managers (the third is not in the guide — without it Restock cannot work)
- [x] **Five permission sets**, generated from the org's own field describe; no profile cloned
- [x] Matrix read back out of the org and it matches the guide's Step 8.4 table row for row
- [x] Financial fields readable by Service Manager and Executive only — verified by query
- [x] Nine users with role, permission set, group and Manager (closes the Part 5 carry-over)
- [x] Login Access Policies — Administrators Can Log in as Any User enabled
- [x] Login As: **Service Engineer** — all four rows pass, 4 screenshots
- [x] All five personas proved at **record level** with `UserRecordAccess`, rotating the one spare licence
- [x] Found and fixed: the Inventory Manager had CRUD on parts but only Read at record level, so Restock failed
- [x] *Screenshots* of all five Login As rows — `8.1`–`8.16`. Each persona cost a licence rotation and a fresh sign-in, because "Log out as" ends the session rather than returning the administrator to their own
- [x] Step 8.7 hardening — `Simulate_IoT_Readings` custom permission; the Simulate buttons no longer render for users who cannot press them
Login As table passes.

## Part 9 — Reports and Executive Dashboard (Week 7, D6–7) ✅ COMPLETE

Write-up: `docs/PART-09-Reports-Dashboard.md` · Generators: `scripts/metadata/gen_part9_*.py`

- [x] Five Custom Report Types, deployed as metadata
- [x] Report and dashboard folders shared with Executives and Service Managers, not engineers
- [x] **Fourteen reports**, every one run through the Analytics API and its row count checked
- [x] Both Step 9.3 techniques: First-Time Fix % and Renewal Rate % summary formulas, plus the Risk Tier bucket
- [x] Risk Tier bands match the Apex exactly (Critical 0–40, Warning 41–70, Healthy 71–100)
- [x] Executive Dashboard, nine components, run as the logged-in user
- [x] Numbers verified: 20 machines, 8 open Cases, 7 SLA breaches, 4 warranty expiries, 10 health records
- [x] Joins switched to inner — outer joins were padding the counts with parents that had no children
- [x] Region and Machine Model dashboard filters — **deployed as metadata** after all. Filter columns map positionally, so every component had to sit on a machine-based report type (finding 6)
- [x] Screenshots of the dashboard and reports — `9.1`–`9.5`, including the Region filter narrowing every component
- [x] **Two Metric components fixed**: `Total_Installed_Machines` and `Repeat_Failure_Machines` were Tabular, which a Metric cannot read. Found only by opening the dashboard (finding 8)
Dashboard numbers match the sample data.

## Part 10 — Testing strategy (Week 8, D1–3) ✅ COMPLETE

Write-up: `docs/PART-10-Testing.md` · Transcript: `docs/test-runs/2026-12-03-RunLocalTests.txt`

- [x] `TestDataFactory` — one factory for every object, with named constants for normal and abnormal readings
- [x] Twelve test classes covering the six services, the handler, the batch, the scheduler and all five controllers
- [x] **78 tests, 100% pass, 96% org-wide coverage** — above the guide's 90% target
- [x] Negative paths, bulk-200 and `System.runAs` all exercised
- [x] The worked example from the guide asserted by hand: 58.9 °C and 3.19 mm/s still score 78
- [x] Two classes below 90% on purpose, each with a written reason
90% coverage. **Met: 96%.**

## Part 11 — Documentation, demo script, viva (Week 8, D4–5) ✅ COMPLETE

Write-up: `docs/PART-11-Documentation-Demo.md`

- [x] Documentation pack indexed — thirteen part write-ups plus the ERD
- [x] One-page overview, automation catalogue (10 Flows, 1 approval, 14 Apex classes, 3 triggers)
- [x] Four-band architecture diagram
- [x] 12-minute demo script, with the reset checklist
- [x] Known limitations written down honestly
- [x] 18 viva questions and answers
- [ ] **Demo rehearsed twice from a clean reset, under 12 minutes** — needs a person, not a script

## Part 12 — Schedule, troubleshooting, final checklist ✅ COMPLETE

Write-up: `docs/PART-12-Schedule-Checklists.md`

- [x] Eight-week plan with every weekly gate marked against what actually happened
- [x] Working habits recorded — metadata first, deploy small, verify with data, commit at every checkpoint
- [x] Troubleshooting table, with the **20 symptoms this build actually hit** marked and the real fix written in
- [x] Final pre-submission checklist completed

### Everything still open, in the whole build

| Item | Who can close it |
|---|---|
| Rehearse the demo twice from a clean reset, under **12:30** | You — it needs a person, not a script. [DEMO-RUNSHEET.md](docs/DEMO-RUNSHEET.md) has the scenes, the one-command reset and a self-scoring sheet |

**Corrected 3 December 2026, while writing the runsheet:** the Quote discount approval
process had never been submitted once and, as built, could not be — its entry criteria
read `Quote.Discount`, a read-only roll-up of quote line items this project never creates,
so the field was always 0. Part 5 and Part 12's week-3 gate both claimed it worked. It now
reads a custom `Quote.Discount_Percent__c` and has been proved end to end.

Nothing else. Every Checkpoint in Parts 0–12 passes, and the toolchain is now complete:
JDK 21 installed, `JAVA_HOME` corrected, the Salesforce Extension Pack installed, and the
Apex language server observed starting.
