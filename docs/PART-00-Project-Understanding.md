# Part 0 — Project Understanding (EquipCare 360)

> Source: `EquipCare 360 — Complete Step-by-Step Build Guide.pdf` (147 pages, Dec 2 2026, Vikranth Sai)
>
> Status: **COMPLETE.** Part 0 is a read-and-understand part — it makes no org changes and has no Checkpoint box of its own (the first Checkpoint in the guide belongs to Part 1). This file is the written proof of understanding.

---

## 1. What the product is

**EquipCare 360** is a single Salesforce app that follows one industrial machine through its entire life:

> sold → installed → under warranty → under an AMC (Annual Maintenance Contract) → broken down → repaired with spare parts → monitored so it breaks less often.

Every step in the guide exists to support that one story. The final demo tells it with **one customer (Sunrise Manufacturing)** and **one machine (EQ-1001)**, for the fictional company **ABC Industrial Machines** — based in Ahmedabad, selling in **INR**.

## 2. The four layers (always built bottom-up)

| # | Layer | What it is | Contains |
|---|-------|-----------|----------|
| 1 | **Data** | The memory of the system. Nothing else can work until the places to store data exist. | Objects, fields, relationships |
| 2 | **Logic** | The brain. It reacts when data changes: a deal closes, a case sits unassigned, a sensor reading is too high. | Flows, Approval Process, Apex |
| 3 | **Interface** | What users see and click. It shows the data and calls the logic. | Lightning app, record pages, LWCs |
| 4 | **Control & insight** | Decides who sees what, shows management the numbers, proves everything works. | Security, reports, dashboards, tests |

Each layer needs the one below it to exist.

## 3. Why this build order

- **Schema before data.** You cannot load a CSV into an object that does not exist.
- **Data before automation.** Realistic records are needed to test every Flow and Apex class while writing it. Testing against an empty org hides bugs.
- **Flows before Apex.** Flows are faster to build and cover the simple rules. Apex is used only where Flow is weak: scoring, rolling 90-day counting, batch jobs.
- **Logic before LWCs.** An LWC is only a window onto logic. If the logic is not there yet, the window shows nothing.
- **Security late (Week 7), but designed early.** Security rules make testing harder (records disappear for users). Build and test as System Administrator first, then lock down and verify with **Login As**.
- **Tests alongside Apex, not at the end.** Write each Apex test the day you write the class. Leaving all tests to Week 8 is the most common reason the **90% coverage** target is missed.

## 4. Conventions to follow for the whole build

- **API names are typed exactly as written**, e.g. `Installed_Machine__c`. Apex, Flows and LWCs refer to them by API name, never by label.
- Every step in the guide has three parts: **What to do**, **Why**, and **Role** (what it contributes to the final system).
- **Commit to Git after every phase**, so a broken deployment can be rolled back.
- Build strictly in part order. Where a part says **Checkpoint**, stop and verify before moving on.

## 5. The 14 blueprint gaps and the fixes this guide uses

These are the additions that stop the original blueprint from stalling halfway. The project idea itself is unchanged.

| # | Gap in the blueprint | Why it would break | Fix used |
|---|---|---|---|
| 1 | `Case` has no link to a machine | The 3-failures rule, engineer matching, machine timeline and profitability all need "which machine is this case about" | Add lookup `Case.Installed_Machine__c` |
| 2 | `Opportunity` has no machine model | The "Opportunity Won" Flow cannot know which model was sold | Add lookup `Opportunity.Machine_Model__c` and use `Opportunity Type` values |
| 3 | `Account` has no Region; upserts need keys | Regional reports and CSV relationships to Accounts need an External ID | Add `Account.Region__c` and `Account.Account_Code__c` (External ID) |
| 4 | `Machine_Model__c` has no external key | CSV for Installed Machines cannot point to models by name safely | Add `Model_Code__c` (External ID) |
| 5 | Engineer availability is not stored anywhere | The 30% "Availability" score would have no input | Add `Engineer_Skill__c.Is_Available__c` |
| 6 | Renewal Flow looks for "exactly 90 days" | If the daily job fails one day, that renewal is missed forever; it can also create duplicates | Use "within 90 days AND not yet created" with checkbox `Renewal_Opp_Created__c` |
| 7 | `Total_Cost__c` formula reads the part price from another object | Roll-up summaries cannot reliably roll up cross-object formulas, and later price changes would rewrite history | Add `Unit_Cost_At_Use__c` copied at the time of use; formula uses same-object fields |
| 8 | `Machine_Code__c` must be unique but new machines are created by a Flow | Flow cannot invent the next EQ-number | Add auto-number `Machine_Seq__c`, then a Flow sets `Machine_Code__c` |
| 9 | "Unassigned for 4 hours" needs an unassigned state | Cases are owned by their creator by default, so "unassigned" never happens | Create Queue **Unassigned Service Cases** and set it as owner on new Cases |
| 10 | First-time-fix rate and SLA-breach reports have no source field | Reports 6 and 8 cannot be built | Add `Service_Visit__c.First_Time_Fix__c` and `Case.SLA_Breached__c` |
| 11 | Profitability needs revenue and cost per machine | Roll-ups cannot roll up other roll-ups | Machine-level fields filled by roll-up (labour) and by the nightly Batch (parts, AMC revenue) |
| 12 | Quotes without products cannot show an amount | Quote total comes from line items | Add `Quote.Proposed_Amount__c` for the AMC fee (keeps the demo simple) |
| 13 | Engineers are Salesforce Users, but Developer Edition has very few licences | You may not be able to create five engineer users | Licence check and workaround in Part 1 (Step 1.3) |
| 14 | Engineers can read machines but machines are Private | Visits are children of machines, so engineers could not see their own visits | Criteria-based sharing rule from machines to an Engineers group (Part 8) |

## 6. Glossary (keep this open while you build)

| Term | Plain meaning |
|---|---|
| **Object** | A table. "Account" is an object. Each row is a record. |
| **Field** | A column on that table. |
| **API name** | The exact technical name code uses. Custom things end in `__c`, custom metadata in `__mdt`. |
| **Lookup** | A loose link from one record to another. The child can exist alone and has its own owner and sharing. |
| **Master-Detail** | A strong parent-child link. The child cannot exist without the parent, is deleted with it, inherits its sharing, and allows roll-up summaries on the parent. |
| **Junction object** | A child with two Master-Detail parents; it makes a many-to-many link (here, visits and parts). |
| **External ID** | A field marked as a unique business key, so CSV loads can match records by it (upsert) instead of by Salesforce Id. |
| **Upsert** | Update if the key exists, insert if not. Makes data loads safely repeatable. |
| **Formula field** | A read-only field calculated on the fly from other fields. Stores nothing. |
| **Roll-up summary** | A field on a Master that sums, counts or finds min/max of its Detail records. |
| **Validation rule** | A formula that blocks saving a record when it evaluates to TRUE. |
| **Flow** | Point-and-click automation. Record-triggered, scheduled or screen types exist. |
| **Fault path** | The branch a Flow follows when an element fails, so you can log or notify instead of showing a raw error. |
| **Apex** | Salesforce's Java-like programming language. |
| **Trigger / Handler** | A trigger runs on record events. The handler pattern keeps the trigger tiny and moves logic into a class. |
| **Bulkification** | Writing code to handle 200 records at once, with no queries or DML inside loops, to stay within governor limits. |
| **Governor limits** | Hard per-transaction limits (for example 100 SOQL queries) Salesforce enforces on shared servers. |
| **SOQL / DML** | Queries (read) and inserts/updates/deletes (write) in Apex. |
| **Custom Metadata Type** | An admin-editable settings table that ships with the app and can be read from code without using SOQL limits. |
| **LWC** | Lightning Web Component: HTML, JavaScript and CSS files that build a custom UI piece. |
| **LDS** | Lightning Data Service: built-in caching layer that lets components read and write records without Apex. |
| **OWD** | Org-Wide Defaults: the baseline record access, which sharing can only open up, never tighten. |
| **Permission Set** | A bundle of permissions you add to a user on top of their Profile. |
| **Sandbox vs Org** | A sandbox is a copy for testing; here you work directly in a Developer Edition org. |

## 7. Map of the whole build (so Part 0 knows where it is going)

| Part | Subject | Week |
|---|---|---|
| 0 | Read this first — project, build order, fixes, glossary | W1 D1 |
| 1 | Environment and app setup (org, My Domain, licences, tools, SFDX + Git, Quotes, Queue, Groups, App shell) | W1 D1–2 |
| 2 | Data model — 12 custom objects, relationships, Global Value Sets, Custom Metadata Type, ERD | W1 D3–7 |
| 3 | Validation rules, field history, page layouts, Dynamic Forms, list views, search layouts | W2 D1–3 |
| 4 | Sample dataset and Data Loader (load order, upsert proof, verification) | W2 D4–7 |
| 5 | Declarative automation — Flows and the Approval Process | W3–4 |
| 6 | Apex — trigger framework, health, failures, AMC pricing, engineer assignment, inventory, batch | W5 |
| 7 | Lightning Web Components — timeline, health dashboard, assignment board, inventory, QR + scanner | W6 |
| 8 | Multi-tier security — OWD, roles, sharing rules, profiles, permission sets, Login As evidence | W7 D1–5 |
| 9 | Reports (9) and the Executive Dashboard | W7 D6–7 |
| 10 | Testing strategy — TestDataFactory, test classes, 90% coverage | W8 D1–3 |
| 11 | Documentation, ERD / architecture diagrams, 12-minute demo script, viva preparation | W8 D4–5 |
| 12 | Eight-week schedule, troubleshooting, final pre-submission checklist | throughout |

## 8. Rules from Part 0 to carry into every later part

1. Type API names exactly; never rely on labels.
2. Build bottom-up; never skip ahead a layer.
3. Set org currency / locale / time zone **before** any data exists (Part 1).
4. Write the Apex test the same day as the Apex class.
5. Commit to Git after every phase.
6. Stop at every Checkpoint and verify before moving on.
