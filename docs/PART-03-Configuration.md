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

## Step 3.4 — Dynamic Forms ✅

Both Lightning record pages are built with **Dynamic Forms field sections**, carry **component visibility rules**, and are **activated** as the record view.

| Page | Object | Field sections |
|---|---|---|
| `Installed_Machine_Page` | `Installed_Machine__c` | Machine Details · Warranty and Health · **Quality Review** (conditional) · Financials |
| `Case_Record_Page` | `Case` | Case Details · **Breakdown Details** (conditional) · **SLA Alert** (conditional) · Description |

### Component visibility rules

| Page | Section | Appears only when |
|---|---|---|
| Installed Machine | Quality Review | `Quality_Review_Flag__c` **=** `true` — i.e. after `MachineFailureService` flags the machine in Part 6 |
| Case | Breakdown Details | `Type` **=** `Breakdown` |
| Case | SLA Alert | `SLA_Breached__c` **=** `true` — set by the 4-hour escalation Flow in Part 5 |

Both pages are assigned through `actionOverrides` on the object (`actionName` View, `type` Flexipage, `formFactor` Large), which makes them the **org default** record page. The guide asks for "App Default for the EquipCare 360 app"; org default is broader and achieves the same thing for the demo. If you want it scoped to the app specifically, open the page in App Builder → Activation → App Default.

### Verified, both ways

With `Quality_Review_Flag__c = true` the live record page shows a **Quality Review** heading. Setting the flag to `false` and reloading, the section is **gone** — the page then renders only Machine Details, Warranty and Health and Financials. Setting it back to `true` brings the section back. That is the visibility rule doing its job on real data, not a claim about the XML.

The page is visibly Dynamic Forms rather than the old page layout: it shows **Region** in the Machine Details column (which the page layout put in System Information), it has **no Machine Number field** (an auto-number name field is rejected as a field instance — the highlights panel shows it instead), and the related lists sit in the **sidebar** rather than under a Related tab.

Evidence: `step-3.4a-dynamic-forms-machine-details.jpg`

### What this cost, and the thing worth remembering

This took two failed routes before it worked, and the reason is a single undocumented detail.

**Lightning App Builder could not be used.** It froze the browser renderer every time the canvas loaded a record page — reproducibly, across two separate attempts and two fresh tabs. Nothing ever persisted.

**So the pages were authored as metadata**, and six deploys failed on the same wall:

```
The facet 2 is defined by a component in the FlexiPage but not actually used.
```

The cause: **`flexipage:fieldSection`'s `columns` property takes the NAME OF A FACET, not a number of columns.** Passing `<value>2</value>` makes Salesforce look for a facet literally named `2`, fail to find it, and emit that error — which is why the number in the message always matched whatever was passed to `columns`. That one misreading cost six deploys.

The real structure nests three levels deep:

```
main Region
  └─ flexipage:fieldSection      columns -> "Facet-<Section>-Columns"
       Facet-<Section>-Columns   (type Facet)
         └─ flexipage:column     body    -> "Facet-<Section>-Column1"
              Facet-<Section>-Column1  (type Facet)
                └─ fieldInstance ...
```

Other rules learned the hard way, all of which the generator now encodes:

- `uiBehavior` (`none` / `required` / `readonly`) belongs inside `fieldInstanceProperties`, **not** as a direct child of `fieldInstance`.
- A `fieldInstance` placed directly in the `main` region is rejected: *"The field isn't allowed in the main region."* Fields only live in facets.
- `Record.Name` cannot be a field instance on an auto-number object.
- `<type>facet</type>` on a property is invalid — `ComponentInstancePropertyTypeEnum` does not accept it. The property carries only `name` and `value`.
- Every facet name and every identifier must be unique across the file, and each facet must be referenced by exactly one component property.

Both pages are generated by [scripts/metadata/gen_part3_flexipages.py](../scripts/metadata/gen_part3_flexipages.py), so they can be rebuilt or extended without touching XML by hand.

> **Deferred to Part 7:** the guide also asks for a Tabs component with empty **Timeline** and **Health** tabs to host the LWCs. Those are added in Part 7 when the components exist — an empty tab now would only be something to delete later.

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
| Installed Machine and Case Lightning pages use Dynamic Forms and are activated for the app | ✅ Both built with field sections and visibility rules, activated as the record view |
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

EQ-9001 was recreated afterwards to verify the Dynamic Forms page against real data, so it is **still in the org**. Remove it before loading the Part 4 dataset:

```powershell
sf apex run --file scripts/apex/checkpoint_test_machine_cleanup.apex
```
