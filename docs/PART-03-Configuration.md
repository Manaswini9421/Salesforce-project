# Part 3 — Validation Rules, Layouts and Configuration

> Guide reference: Part 3, Steps 3.1–3.6 (Week 2, Days 1–3)
> Org: **orgfarm-b7bf90ecdb-dev-ed** · Screenshots: `docs/screenshots/part3/`
>
> This is **Evaluation Metric 2 (Solution Configuration)**. The objects exist; this part makes bad data impossible to save and good data easy to see.

---

## Step 3.1 — Validation rules ✅ all 8 built and tested

A validation rule blocks the save when its formula evaluates to **TRUE**, so you write the *bad* condition, not the good one.

| # | Object | Rule | Error condition | Shows on | Message |
|---|---|---|---|---|---|
| 1 | `AMC_Contract__c` | `End_Date_After_Start_Date` | `End_Date__c < Start_Date__c` | End Date | End Date cannot be before Start Date. |
| 2 | `Service_Part_Usage__c` | `Quantity_Must_Be_Positive` | `Quantity_Used__c <= 0` | Quantity Used | Quantity used must be greater than 0. |
| 3 | `Installed_Machine__c` | `Machine_Code_Format` | `AND(NOT(ISBLANK(Machine_Code__c)), NOT(REGEX(Machine_Code__c, "EQ-[0-9]{4,}")))` | Machine Code | Machine Code must look like EQ-1001. |
| 4 | `Machine_Reading__c` | `Reading_In_Valid_Range` | see below | top of page | Reading is outside the possible sensor range. |
| 5 | `Spare_Part__c` | `No_Negative_Stock` | `OR(Available_Quantity__c < 0, Reorder_Level__c < 0)` | Available Quantity | Stock and reorder level cannot be negative. |
| 6 | `Engineer_Skill__c` | `Skill_Level_1_to_5` | `OR(Skill_Level__c < 1, Skill_Level__c > 5)` | Skill Level | Skill level must be between 1 and 5. |
| 7 | `Service_Visit__c` | `Completed_Needs_Work_Notes` | `AND(ISPICKVAL(Visit_Status__c, "Completed"), ISBLANK(Work_Done__c))` | Work Done | Describe the work done before completing the visit. |
| 8 | `Case` | `Breakdown_Needs_Machine` | `AND(ISPICKVAL(Type, "Breakdown"), ISBLANK(Installed_Machine__c))` | Installed Machine | Select the machine that broke down. |

The sensor-range formula, which handles blanks safely so a partial reading is not rejected:

```
OR(
  AND(NOT(ISBLANK(Temperature__c)),  OR(Temperature__c < -50, Temperature__c > 300)),
  AND(NOT(ISBLANK(Vibration__c)),    OR(Vibration__c < 0, Vibration__c > 100)),
  AND(NOT(ISBLANK(Operating_Hours__c)), Operating_Hours__c < 0)
)
```

### Each rule tested once — the evidence

The guide says *"an untested rule is a rule that may be blocking all saves."* Rather than click eight bad records in by hand, [scripts/apex/test_validation_rules.apex](../scripts/apex/test_validation_rules.apex) creates valid parent records, attempts one deliberately bad save per rule, records the message Salesforce returned, then **rolls the whole transaction back** so nothing is left behind.

```
PASS  1 End_Date_After_Start_Date  -> End Date cannot be before Start Date.
PASS  2 Quantity_Must_Be_Positive  -> Quantity used must be greater than 0.
PASS  3 Machine_Code_Format        -> Machine Code must look like EQ-1001.
PASS  4 Reading_In_Valid_Range     -> Reading is outside the possible sensor range.
PASS  5 No_Negative_Stock          -> Stock and reorder level cannot be negative.
PASS  6 Skill_Level_1_to_5         -> Skill level must be between 1 and 5.
PASS  7 Completed_Needs_Work_Notes -> Describe the work done before completing the visit.
PASS  8 Breakdown_Needs_Machine    -> Select the machine that broke down.
PASS  9 good-path visit saved      -> valid record is not blocked
PASS 10 Warranty_End_Date__c       -> 2027-12-31 as expected
===== RESULT: 10 passed, 0 failed =====
Rolled back - no test data remains in the org.
```

Check 9 matters as much as 1–8: it proves the rules block bad data **without** blocking good data.

Re-run it any time with:

```powershell
sf apex run --file scripts/apex/test_validation_rules.apex
```

> ⚠️ **Behaviour worth knowing.** Rule 6 fires when Skill Level is **blank**, because a blank number is treated as zero and `0 < 1` is true. That makes Skill Level effectively mandatory on `Engineer_Skill__c`, which suits the Part 6 scoring maths. It is the guide's formula as written — just be ready for the question.

> **Deliberately not built:** a rule forbidding a future Commissioning Date. The demo story commissions EQ-1001 on 1 Jan 2027, and the Flows are tested against dates relative to today, so such a rule would break both.

Evidence: `step-3.1-validation-rule-installed-machine.jpg`

## Step 3.2 — Field history tracking ✅

Set in the object metadata during Part 2 and confirmed here. `enableHistory` is on for six objects, with these fields tracked:

| Object | Tracked fields |
|---|---|
| `Installed_Machine__c` | Health Status, Quality Review Flag, Commissioning Date, Customer |
| `AMC_Contract__c` | Status, End Date, Annual Fee |
| `Service_Visit__c` | Visit Status |
| `Spare_Part__c` | Available Quantity |
| `Machine_Health__c` | Health Score, Risk Level |
| `Engineer_Allocation__c` | Status |

History answers *"who changed the health status or the stock, and when"* — the question an auditor or evaluator asks. It is also what lets the demo show the Quality Flag changing live via the History related list. Salesforce allows up to 20 tracked fields per object; the most used here is four.

## Step 3.3 — Page layouts and compact layout ✅

**Installed Machine Layout**, rebuilt with the guide's three sections plus a system section:

| Section | Fields |
|---|---|
| Machine Details | Machine Number, Machine Code, Serial Number, Customer, Machine Model, Machine Type |
| Warranty and Health | Commissioning Date, Warranty End Date, Warranty Status, Health Status, Quality Review Flag |
| Financials 🔒 | Sale Value, Total Labour Cost, Total Parts Cost, Total AMC Revenue, Profit |
| System Information | Owner, Machine Sequence, Region, Warranty Renewal Opp Created, Created By, Last Modified By |

**Related lists:** Service Visits, AMC Contracts, Machine Readings, Maintenance Plans, Machine Health Records, Cases. The Cases list exists only because of the `Case.Installed_Machine__c` lookup added as blueprint fix #1.

**Compact layout** `Installed_Machine_Compact` — Machine Code, Customer, Health Status, Warranty Status — assigned as the object default, so it drives the highlights panel and mobile.

**Case Layout** gained a *Machine and SLA* section: Installed Machine, Machine Model, SLA Breached.
**Service Visit Layout** rebuilt with *Visit Details* and *Work and Cost* sections, plus Part Usages and Inventory Transactions related lists.

> 📌 **Two metadata gotchas, for the viva.** In Layout XML a related list is referenced as `ChildObject.ForeignKeyField` (`Service_Visit__c.Installed_Machine__c`), **not** by the relationship name. And the second master-detail field of a junction (`Service_Part_Usage__c.Spare_Part__c`) is rejected as a column in the related list shown on the *other* master — so the Part Usages list on a Service Visit shows quantity and cost but not the part name. One click in the UI adds it if you want it.

Evidence: `step-3.3a-record-page-machine-details.jpg`, `step-3.3b-record-page-warranty-financials.jpg`, `step-3.3c-record-page-related-lists.jpg`

## Step 3.4 — Dynamic Forms ⚠️ NOT DONE — needs about five minutes of your clicks

**This is the one part of Part 3 that is not finished, and it is a graded feature.** Read this before the demo.

What is already in place, and is exactly what the migration wizard consumes:
- the Installed Machine page layout, with the three correctly-named sections;
- the compact layout driving the highlights panel.

Why it stopped: the Lightning App Builder repeatedly froze the browser in this environment, and authoring the FlexiPage by hand needs the `flexipage:fieldSection` **facet** naming convention, which is not documented in the guide and which I was not willing to guess at and leave you with a page that half-works. An empty page I created while investigating was deleted again, so the org is clean — the Installed Machine record currently uses the Salesforce default page, which renders the page-layout sections above.

### What to click

1. Setup → Object Manager → **Installed Machine** → **Lightning Record Pages** → **New**.
2. **Record Page** → Next. Label `Installed Machine Page`, Object `Installed Machine` → Next.
3. Choose the **CLONE SALESFORCE DEFAULT PAGE** tab → **Grouped View Default** → Done.
   *(This matters: a blank template gives you empty regions with no Record Detail component, and then there is nothing to upgrade.)*
4. In the builder, click the **Record Detail** component, then **Upgrade Now** in its properties panel. Accept the default migration — your three layout sections become Field Sections.
5. Click the **Warranty and Health** field section → leave visibility unfiltered.
6. Add a field section for **Quality Review Flag** and set Component Visibility: `Quality_Review_Flag__c` **Equals** `True`. Now that section only appears on a flagged machine.
7. Add a **Tabs** component with: Details (the field sections), Related (related lists), and two empty tabs named **Timeline** and **Health** — Part 7 drops the LWCs into those.
8. **Save** → **Activation** → **Assign as App Default** for the EquipCare 360 app.
9. Repeat for **Case**: a *Breakdown Details* section visible when `Type = Breakdown`, and an *SLA Alert* section visible when `SLA_Breached__c = True`.

Then pull it into the repo so it is version-controlled:

```powershell
sf project retrieve start --metadata FlexiPage
```

## Step 3.5 — List views ✅ all five

| Object | View | Filter |
|---|---|---|
| `AMC_Contract__c` | AMC Expiring in 90 Days | Status = Active AND Days Remaining ≤ 90 |
| `Installed_Machine__c` | Machines At Risk | Health Status ≠ Healthy |
| `Installed_Machine__c` | Quality Flagged | Quality Review Flag = True |
| `Case` | Unassigned Cases | Owned by the **Unassigned Service Cases** queue |
| `Spare_Part__c` | Low Stock | Low Stock = True |

All are visible to all users and filter across all records.

> 📌 **Gotcha.** A checkbox filter in ListView metadata takes `1` or `0`, not `true`/`false` — `true` is rejected outright. And queue ownership is expressed as `filterScope = Queue` with the queue's API name, not as an Owner filter.

Evidence: `step-3.5-listview-machines-at-risk.jpg`

## Step 3.6 — Search layouts ✅

| Object | Extra columns in search results |
|---|---|
| `Installed_Machine__c` | Machine Code, Customer, Health Status |
| `Spare_Part__c` | Part Code, Available Quantity |

So typing `EQ-1001` into global search shows the machine and its key facts straight away — the desktop answer to QR scanning.

---

## Checkpoint — end of Part 3

| Guide checkpoint item | Status |
|---|---|
| All 8 validation rules active and each one tested once | ✅ 8/8 active, 10/10 checks passed |
| Create one test Installed Machine by hand and verify Warranty End Date, then delete it | ✅ EQ-9001 created, **Warranty End = 31 Dec 2027**, deleted afterwards |
| Installed Machine and Case Lightning pages use Dynamic Forms and are activated for the app | ❌ **Outstanding** — instructions in Step 3.4 above |
| Five list views exist | ✅ |
| Retrieve the metadata into your project and commit | ✅ |

### The warranty check in detail

Created `EQ-9001` with a 12-month model and commissioning date 1 Jan 2027:

| Field | Value | Why it matters |
|---|---|---|
| Warranty End Date | **31/12/2027** | `ADDMONTHS(1 Jan 2027, 12) - 1` — matches the demo script exactly |
| Warranty Status | In Warranty | Formula resolves against today |
| Machine Type | Air Compressor | Cross-object formula through the model lookup |
| Region | Gujarat | Cross-object formula through the customer lookup |
| Profit | **₹4,98,000.00** | 4,50,000 + 60,000 − 0 − 12,000 |
| Machine Sequence | 2002 | Auto-number started at 2001 as blueprint fix #8 requires |

The rupee symbol and the Indian digit grouping (4,98,000 rather than 498,000) confirm the Part 1 currency and locale settings are working end to end.

The record was deleted afterwards, along with its test account and model — the org holds **no data** going into Part 4.
