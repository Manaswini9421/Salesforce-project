# Part 9 — Reports and the Executive Dashboard

**Goal (guide):** turn the collected data into reports and one dashboard. Evaluation
metric **8**, and the dashboard is the finale of the demo.

Generators: `scripts/metadata/gen_part9_reporttypes.py`, `gen_part9_reports.py`
Source: `force-app/main/default/reportTypes/`, `reports/EquipCare_360/`, `dashboards/EquipCare_360/`

---

## Step 9.1 — Custom Report Types ✅

| CRT | Base | Child | Used by |
|---|---|---|---|
| `Machines_with_AMC_Contracts` | Installed Machine | AMC Contract | AMC revenue, renewals, renewal rate |
| `Machines_with_Cases` | Installed Machine | Case | Failures by model, SLA breaches |
| `Machines_with_Service_Visits` | Installed Machine | Service Visit | Engineer performance |
| `Service_Visits_with_Parts` | Service Visit | Service Part Usage | Spare-parts consumption |
| `Machines_with_Health` | Installed Machine | Machine Health | Risk tiers |

All five use an **inner** join, not the outer join the guide suggests — see finding 4.

Both folders (`EquipCare 360` for reports and for dashboards) are deployed as metadata with
`folderShares` giving **Executives** and **Service Managers** Viewer access. Service
Engineers are deliberately not shared in, which is what the Part 8 Login As test expects.

## Step 9.2–9.4 — Fourteen reports ✅

Every one was run through the Analytics API after deployment; these are real counts, not
assumptions.

| Report | Rows | Notes |
|---|---|---|
| Total Installed Machines | **20** | Matches the Part 4 checkpoint |
| Upcoming Warranty Expiries | **4** | EQ-1017, EQ-1003, EQ-1001, EQ-1002 |
| AMC Revenue by Region | 9 | Active + Renewed, across all three regions |
| AMC Renewals Due (Next 90 Days) | 5 | Active contracts ending inside 90 days |
| AMC Renewal Rate | 6 | Summary formula, grouped by region |
| Machine Failures by Model | **7** | Six loaded breakdowns plus the EQ-1009 one raised in Part 7 |
| Open Service Cases by Priority | **8** | Matches the open Case count exactly; rebuilt on `Machines_with_Cases__c` so the filters reach it (finding 6) |
| Engineer Performance and First-Time Fix | 0 | Correct: no visit is `Completed` yet |
| Spare-Parts Consumption and Low Stock | 0 | Correct: the Part 7 part-usage test was rolled back |
| SLA Breaches (4-Hour Escalations) | **7** | Exactly the seven breached Cases |
| Machine Profitability (Revenue vs Cost) | **20** | Every machine |
| Machine Risk Tiers | **10** | Critical / Warning / Healthy, one per health record |
| Quality Reviews by Model | **1** | ABC PrecisionCNC 200 |
| Repeat-Failure Machines | **1** | EQ-1007 |

The two zeros are the data telling the truth, not a broken report: nothing has reached
`Completed` and the spare-part usage from the Part 7 test was deliberately reverted. Both
fill in as soon as the demo runs a visit through.

**Step 9.3 techniques, both present.** *First-Time Fix %* on the engineer report and
*Renewal Rate %* on AMC Renewal Rate are summary formulas over a 1/0 column, and
*Risk Tier* on the risk report is a bucket field with the same bands the Apex uses
(Critical 0–40, Warning 41–70, Healthy 71–100), so the report, the Health dashboard and
`MachineHealthService` all agree.

## Step 9.5 — The Executive Dashboard ✅

Nine components in three columns, each driven by one report: four metrics (Total Installed
Machines, AMC Renewals Due, Open Cases, Repeat-Failure Machines, SLA Breaches), a column
chart for AMC revenue by region, a bar chart for failures by model, and donuts for open
cases by priority and machine risk tiers. `dashboardType` is **LoggedInUser**, so each
viewer sees only the records their permissions allow and the security model stays honest.

Both **Region** and **Machine Model** filters are in the metadata and deployed — see
finding 6 for what it took. Selecting a region re-runs all nine components.

---

## Findings

**1. A report with no `<timeFrameFilter>` quietly returns almost nothing.** This cost more
time than everything else in the part combined. The reports deployed cleanly, the columns
and groupings were right, and every one came back with a single blank row. A report
without an explicit time frame falls back to a standard date filter on the *current
period*. Adding

```xml
<timeFrameFilter>
    <dateColumn>Installed_Machine__c$Commissioning_Date__c</dateColumn>
    <interval>INTERVAL_CUSTOM</interval>
</timeFrameFilter>
```

turned one blank row into twenty grouped across three regions. **Nothing in the error
output points at this** — there is no error. Always emit a time frame.

**2. The technique that cracked it: let Salesforce write the XML.** After several rounds of
guessing at column syntax, the decisive move was to create one report through the
**Analytics REST API** (`POST /services/data/v62.0/analytics/reports`), move it into a
public folder, and `sf project retrieve` it. Salesforce's own file showed both the exact
column form and the `timeFrameFilter` my hand-written reports were missing. When metadata
syntax is uncertain, make the platform produce a specimen rather than guessing at it.

**3. Three different column-naming schemes live in one folder.** There is no single
convention:

| Report type | Column form | Example |
|---|---|---|
| Custom report type | `Object$Field`, children through the **relationship path** | `Installed_Machine__c.Cases__r$Type` |
| Standard auto-generated (`CustomEntity$…`) | `Object.Field` | `Installed_Machine__c.Machine_Code__c` |
| Standard Cases (`CaseList`) | bare legacy keys; custom fields qualified | `PRIORITY`, `Case.Machine_Model__c` |

And **formulas use a fourth form** — the canonical describe name, so the same file can
carry `Installed_Machine__c.AMC_Contracts__r$Status__c` as a column and
`AMC_Contract__c.Status__c` inside a row-level formula. The authoritative list for any type
is `GET /services/data/vXX/analytics/reportTypes/<type>`. A wrong column name usually
deploys without complaint and simply returns blanks.

**4. Outer joins make child filters meaningless.** With "A records may or may not have
related B", a filter on a child field is evaluated as *matches **or** the child is null*,
so every parent without a child comes through. Failures by Model returned 23 rows,
SLA Breaches 22, AMC Revenue 20 — all padded with machines that had no Case and no
contract. Switching the joins to **inner** gave 7, 7 and 9. The guide recommends outer
joins so a machine with no visits still appears; that is right for a machine-centric
report and wrong for every child-centric one. Machine Profitability was moved off the
joined type onto the machine alone, since all four financial figures already live on the
machine and the join could only ever drop rows.

**5. A row-level formula cannot read a checkbox.** The guide's
`IF(Service_Visit__c.First_Time_Fix__c, 1, 0)` fails with *"Source field First Time Fix is
invalid or not supported"*. The 1/0 conversion moved onto the object as a formula field,
`First_Time_Fix_Num__c`, and the summary formula sums that instead. Same result, one field
more.

**6. A dashboard filter cannot be deployed unless *every* component can be filtered.**
`dashboardFilterColumns` belongs on each **component**, not on the filter, and the mapping
is **positional**: the Nth `dashboardFilterColumns` on a component is the Nth
`dashboardFilters` on the dashboard. Salesforce rejects the whole dashboard with
*"Missing dashboardFilterColumn"* if a single component is short an entry — leaving one out
is not allowed, even at the end of the list.

Open Cases by Priority was built on the standard `CaseList` report type, which has no route
to the machine and therefore no Region or Machine Model field. **The dashboard editor is
happy with that mismatch — it simply marks the component "not affected by this filter" —
but the Metadata API is not.**

The fix was to rebuild that one report on `Machines_with_Cases__c`, the custom report type
the other case components already use. All eight open cases have a machine, so the inner
join changes nothing: the report still returns **8** (5 High, 2 Medium, 1 Low), verified by
running it through `Reports.ReportManager` after the deploy. With all nine components on a
machine-based report type, both filters deploy.

The column name differs by report type, which `scripts/metadata/add_dashboard_filters.py`
handles: a custom report type uses `Installed_Machine__c$Region__c`, a standard object
report uses `Installed_Machine__c.Region__c` — a dollar sign against a dot.

**7. Small limits worth knowing.** A report **name** is capped at 40 characters (the
guide's "Engineer Performance and First-Time Fix Rate" is 43, so it is shortened here) and
a **description** at 255. A report's **file name becomes its API name**, so it carries no
spaces. A custom report type is referenced with a **`__c` suffix**
(`Machines_with_Cases__c`). Bucket ranges need explicit bounds — the first value takes only
`to`, the last only `from`. Metric dashboard components need indicator colours; chart
components need both `sortBy` and `chartAxisRange`.

**8. Two components were broken on screen and no test had ever noticed.** The dashboard
had only ever been checked by running its reports through `Reports.ReportManager`. The
first time it was actually *looked at*, the Fleet and Quality metrics showed an error
instead of a number:

> This report cannot be used as the source for this component. It is a summary or matrix
> report, add one or more groupings in the report.

`Total_Installed_Machines` and `Repeat_Failure_Machines` were `<format>Tabular</format>`.
A **Metric component cannot read a tabular report** — it needs a grand total, which only a
summary report has. Both reports ran perfectly on their own, which is why every earlier
check passed. Adding a `groupingsDown` on `Region__c` and switching the format to `Summary`
fixed both.

Deploying that raised a second error worth remembering:

> columns-field: You can't include groupings in the selected columns list

A field that is a grouping must be **removed from `<columns>`** — Salesforce will not let
it appear twice. After the fix the dashboard renders all nine components: 20 machines,
8 open cases, 1 repeat-failure machine, ₹370,000 of renewals due, 7 SLA breaches.

**The lesson is the general one:** running a report is not the same as viewing the
component built on it. A dashboard needs to be opened by a human at least once.

---

## Step 9.6 — Numbers against the sample data

| Check | Expected | Actual |
|---|---|---|
| Total Installed Machines | 20 | **20** ✅ |
| Open Cases | 8 | **8** ✅ |
| SLA breaches | 7 | **7** ✅ |
| Machines flagged for quality review | 1 (EQ-1007) | **1** ✅ |
| Warranty expiries in 90 days | 4 | **4** ✅ |
| Health records / risk tiers | 10 | **10** ✅ |

## Step 9.7 — Seen on screen, not just queried

The dashboard and both filters were finally opened in a browser on 03-Dec-2026. Screenshots
are in `docs/screenshots/part9/`:

| File | What it shows |
|---|---|
| `9.1-executive-dashboard-all-regions.jpg` | All nine components rendering: 20 / 8 / 1 / ₹370,000 / 7, plus both donuts and both bar charts |
| `9.2-region-filter-options.jpg` | The Region filter open, offering All / Gujarat / Maharashtra / Rajasthan |
| `9.3-dashboard-filtered-gujarat.jpg` | The same dashboard with Region = Gujarat |
| `9.4-report-open-cases-by-priority.jpg` | The rebuilt report, 8 records, High 5 / Medium 2 / Low 1 |
| `9.5-report-amc-revenue-by-region.jpg` | ₹6,45,000 over 9 contracts, split across the three regions |

**The filter demonstrably narrows the numbers**, which had been asserted but never seen:

| Component | All regions | Gujarat |
|---|---|---|
| Total Installed Machines | 20 | **8** |
| Open Cases | 8 | **1** |
| Repeat-Failure Machines | 1 | **0** |
| AMC Renewals Due | ₹370,000 | **₹155,000** |
| SLA Breaches | 7 | **1** |

The Gujarat figure of 8 was cross-checked with
`SELECT COUNT() FROM Installed_Machine__c WHERE Region__c = 'Gujarat'` — also 8.

## Checkpoint — end of Part 9

- [x] Five Custom Report Types created
- [x] Fourteen reports built and **verified by running them**, not assumed
- [x] Both Step 9.3 techniques present: two summary formulas and a bucket field
- [x] Executive Dashboard with nine components, run as the logged-in user
- [x] `My Service View` — a second, purpose-built dynamic dashboard (added 4 December 2026); see H.4
- [x] Folders shared with Executives and Service Managers, not with engineers
- [x] Region and Machine Model dashboard filters, deployed as metadata
