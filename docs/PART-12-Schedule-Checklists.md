# Part 12 — Schedule, troubleshooting and the final checklist

**Goal (guide):** the calendar, the symptom table, and the pre-submission checklist.

---

## Step 12.1 — The eight-week plan, and what actually happened

The guide's gate for each week is what mattered; the days were compressed because the
build was metadata-first rather than click-first.

| Week | Parts | Gate | Status |
|---|---|---|---|
| 1 | 0–2 | All 12 objects and fields exist; ERD matches | ✅ |
| 2 | 3–4 | Verification numbers match (20 / 4 / 3 / 2 / 30) | ✅ |
| 3 | 5 (first half) | Closed Won creates a machine; both 90-day Flows run; approval routes to the Manager | ✅ — **the approval claim was wrong until 3 Dec 2026**; it had never been submitted and could not be. Fixed and proved, see [the runsheet](DEMO-RUNSHEET.md) |
| 4 | 5 (second half) | A case reaches the queue; an unassigned case escalates after 4 hours; part usage reduces stock | ✅ |
| 5 | 6 | Abnormal reading creates one preventive case; the third breakdown flags the machine | ✅ |
| 6 | 7 | Every row in Step 7.10 passes | ✅ |
| 7 | 8–9 | Login As table passes; dashboard numbers match | ✅ all five personas photographed; dashboard seen on screen and filtered |
| 8 | 10–11 | 90% coverage; demo under 12 minutes | ✅ 96% coverage; runsheet written and timed at **12:30**, not yet rehearsed by a person |

**The one rule worth repeating:** never build Apex before the data and Flows exist. Part 6
assumed records that Part 4 had to load first, and Part 7's components assumed the Part 6
services.

## Step 12.2 — Working habits that prevented most problems

1. **Metadata first, browser second.** Every builder in the guide — object manager, Flow
   builder, report builder, dashboard editor — froze this machine's Chrome. Writing the
   XML and deploying with `sf project deploy start` was faster and left a diff to read.
2. **Deploy small.** Salesforce deployments are atomic: one bad field rolls back the whole
   push. Deploying one object at a time turned "something in these forty files is wrong"
   into a named error.
3. **Verify with data, not with belief.** Every Part 4 count, every Part 9 report row and
   every Part 10 assertion is a number that was actually read back out of the org.
4. **Commit at every checkpoint.** One commit per part, with the findings in the message.
5. **Never rename an API name after a Flow or Apex class uses it.** Search the whole
   project first.

## Step 12.3 — Troubleshooting by symptom

The guide's table, with the symptoms this build actually hit marked **★** and the real fix
written in.

| Symptom | Cause | Fix |
|---|---|---|
| ★ Deploy succeeds, record page renders **completely blank** | Lightning session cache | Open a fresh browser tab. Nothing is wrong with the metadata. |
| ★ FlexiPage: "Facet … is not used anywhere" | A **wrong property name**, not a missing facet | The tab component is `flexipage:tab` with `body` + `title`. A FlexiPage reports a bad property as an unused facet. |
| ★ Utility bar: "missing required decorator property [label]" **and** "Invalid property [label]" | The property needs `<type>decorator</type>` | A decorator property is consumed by the utility bar; a pass-through one must be an `@api` field |
| ★ Apex deploy blocked: "allow deployments with Apex jobs" | A scheduled job is running | Deploy `DeploymentSettings.doesSkipAsyncApexValidation = true` |
| ★ Permission set: "Element fieldPermissions is duplicated" | Ordering | All `fieldPermissions` must be grouped **before** `objectPermissions` |
| ★ Permission set: "Invalid field permission field name BillingPostalCode" | Compound sub-field | Filter out anything with a `compoundFieldName` |
| ★ "Variable does not exist: tmpVar1" after a permission set deploy | The set granted only **custom** fields | Standard fields on Case, Account and Opportunity are permissionable too — grant them |
| ★ "Lightning Experience is not yet for you" | Missing user permission | Add `LightningExperienceUser` to the permission set |
| ★ New tabs say "Page doesn't exist" | A personalised navigation bar | `isNavPersonalizationDisabled=true` on the app, plus `tabVisibilities` on the profile, then a fresh login |
| ★ Every report returns **one blank row** | No `<timeFrameFilter>`, so the report defaults to the current period | Add `timeFrameFilter` with `INTERVAL_CUSTOM` and the date column |
| ★ Metric component: "This report cannot be used as the source for this component" | The report is **Tabular** | A Metric needs a grand total — give the report a grouping and `<format>Summary</format>` |
| ★ Report deploy: "You can't include groupings in the selected columns list" | The grouping field is also a `<columns>` entry | Remove it from the columns; it cannot appear twice |
| ★ An approval process is active but **nothing ever enters it** | The entry criteria read a field that can never hold the value | `Quote.Discount` is a read-only roll-up of QuoteLineItem discounts. With no line items it is always 0, so `> 10` never matched. Submit one record by hand and watch where it goes - an unreachable criterion reports no error |
| ★ A JDK is installed, yet the Apex language server still will not start | A **user** `JAVA_HOME` left over from an uninstalled tool | A user variable overrides the machine one the installer sets. Fix both, or pin `salesforcedx-vscode-apex.java.home` in `.vscode/settings.json` |
| ★ "Log out as …" ends the session instead of returning to the admin | The administrator session is not handed back in this browser | Expect one fresh sign-in per persona |
| ★ Report counts are too high | Outer joins pad the rows | Use `<outerJoin>false</outerJoin>` on the child table |
| ★ Row-level formula: "Source field is invalid or not supported" | It was a checkbox | Move the 1/0 into a formula field on the object (`First_Time_Fix_Num__c`) |
| ★ `INACTIVE_OWNER_OR_USER` on Assign | Four of five engineers are deactivated | `EngineerAssignmentService.AssignmentException` now explains it in a sentence the board can show |
| ★ Reload queued already-closed cases and fired the SLA path | Flow 3 had **no entry criteria** | Add `Status != Closed` |
| ★ `sf apex run` rejects a perfectly good script | PowerShell `Set-Content -Encoding utf8` writes a **BOM** | Write the file without a BOM |
| ★ "Variable does not exist: on" in anonymous Apex | `on` is a reserved word in Apex | Rename the variable |
| ★ `Trigger.isBefore` throws a null pointer in a test | Outside a trigger it is **null**, not `false` | Do not call `run()` from a test; the real triggers cover it |
| ★ `AuraHandledException` cannot be thrown from anonymous Apex | By design | Test the service, not the controller, from anonymous Apex |
| ★ `CreateAuditFields`: "Unknown user permission" | It is an **org preference**, not deployable metadata | Tick it in Setup first |
| Flow does not fire | Draft, or conditions not met | Activate; check entry conditions and the "Run when" setting |
| Flow fires but fields stay empty | After-save used for a same-record change | Use before-save |
| Apex deploy: "dependent class is invalid" | Wrong deploy order | Deploy dependencies first |
| LWC shows nothing | Meta file not exposed, or no data | Check `isExposed` and `targets`, then the data and the user's access |
| User cannot see a record | Sharing or object permission | Login As that user; check the Part 8 matrix |
| Data Loader rows fail | Parent not loaded, or key mismatch | Read the error file; reload in order |
| Scheduled job did not run | Not scheduled, or the running user is inactive | Reschedule with the cron from Part 6 |
| Dashboard blank | The Run As user lacks access | Share the folder; check report access |
| "User license limit" | Developer Edition has four, three taken | Create personas inactive and rotate |
| Everything slow after many tests | Leftover test data | Run the Step 11.5 reset |

## Step 12.4 — Final pre-submission checklist

### Data model and data
- [x] 12 custom objects with the right relationship types
- [x] Required fields, formulas and validation rules (Parts 2–3)
- [x] Sample data loaded and verified — 20 / 4 / 3 / 2 / 30

### Automation
- [x] Machine creation, two 90-day renewals, case routing, 4-hour escalation, stock ledger, quote approval all demonstrated
- [x] Fault handling visible — `SF_Log_Flow_Fault` with one forced failure shown

### Apex and LWC
- [x] Six services, handlers, batch, scheduler, Custom Metadata thresholds
- [x] Five LWC components working on pages (six bundles; the sixth is the QR code)
- [x] `machineScanner` in the app's **utility bar**, deployed as metadata

### Security
- [x] OWD, roles, sharing rules, five permission sets
- [x] Login As evidence at record level for all five personas
- [x] Login As **screenshots for all five personas**, each costing a licence rotation and a fresh sign-in

### Analytics and testing
- [x] 17 reports (the guide asks for nine), including one matrix, one joined and one with a cross filter, and two dashboards — the Executive Dashboard's nine components and the dynamic My Service View
- [x] The dashboard's **Region** and **Machine Model** filters, deployed as metadata
- [x] Coverage above 90% — **96%**, 89 test runs (including four `System.runAs` security tests and four on Case record types), all passing; transcript and Setup screenshot committed
- [x] Dashboard and reports **opened and photographed**, filters shown narrowing the numbers

### Presentation
- [x] Documentation pack complete — thirteen part write-ups plus the ERD
- [x] Toolchain complete — JDK 21, `JAVA_HOME` corrected, Salesforce Extension Pack, Apex language server seen starting (Step 12.5)
- [x] Demo **runsheet** written, scenes corrected against the org, reset scripted — [DEMO-RUNSHEET.md](DEMO-RUNSHEET.md)
- [ ] Demo rehearsed twice from a clean reset, under 12:30
- [x] Limitations list and viva answers written
- [x] Git repository pushed, with a README

### Still open

| Item | Why it is open | Who can close it |
|---|---|---|
| Demo rehearsal | Needs a person, not a script | — |

The JDK is no longer on this list — see Step 12.5.

## Step 12.5 — The toolchain, finally completed

The one item that sat open from Part 0 to the end of the build. It never blocked a single
deploy or test run — the Salesforce CLI carries its own runtime — but without it the editor's
Apex language server could not start, so there was no go-to-definition, no inline errors and
no completion while writing 14 Apex classes.

**What was installed**

| Piece | Version | How |
|---|---|---|
| Microsoft Build of OpenJDK | 21.0.13.1 LTS | `winget install --id Microsoft.OpenJDK.21` |
| Salesforce Extension Pack | 68.16.0, 20 extensions | `code --install-extension salesforce.salesforcedx-vscode-expanded` |

**The finding worth keeping.** Installing the JDK was not enough on its own. The MSI set the
**machine** `JAVA_HOME` correctly, but a **user** `JAVA_HOME` left over from an uninstalled
Android Studio still pointed at `C:\Program Files\Android\Android Studio\jbr`, a folder that
no longer exists — and on Windows a user variable overrides the machine one. The JDK would
have looked installed and the language server would still have refused to start, which is a
confusing place to be. Both variables now agree, and the project also pins the path directly
in `.vscode/settings.json`:

```json
"salesforcedx-vscode-apex.java.home": "C:\\Program Files\\Microsoft\\jdk-21.0.13.103-hotspot"
```

so the editor does not depend on an environment variable being inherited correctly.

**Proof it works, rather than an assumption.** The language server was started by hand under
the new JDK and sent a real LSP `initialize` request. It replied with its full capability set
— `hoverProvider`, `definitionProvider`, `referencesProvider`, `documentSymbolProvider`,
`codeActionProvider`, `renameProvider`, completion on `.` — and the Apex Prelude Service
scanned the built-in and system Apex types with no error.

One note for anyone repeating this: a first probe that passed `workspaceFolders: null`
produced a Guice `ProvisionException` on `ApexIndexProvider`, which looks exactly like a
broken installation. It was the probe that was malformed, not the install. Sending a proper
workspace folder made the error disappear.

## Step 12.6 — A last word

The usual reason a project like this stalls is not difficulty but **gaps**: a step skipped,
a field misnamed, a permission forgotten. Every checkpoint in this repository was closed
with a number read back out of the org rather than an assumption — 20 machines, 7 report
rows, 78 passing tests, 96% coverage. What remains open is listed above honestly, which is
worth more in a viva than a checklist with everything ticked.
