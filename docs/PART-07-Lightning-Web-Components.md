# Part 7 — Lightning Web Components

**Goal (guide):** build the screens people actually use — a machine timeline, a live health
dashboard with a Simulate IoT Reading button, an engineer assignment board, a spare-parts
inventory view, and QR identification. This is evaluation metric **7 (Web UI and MVC)**.

Org: `orgfarm-b7bf90ecdb-dev-ed` · alias `equipcare` · API 62.0
Source: `force-app/main/default/lwc/` and `force-app/main/default/classes/`
Screenshots: `docs/screenshots/part7/`

---

## The MVC answer for the viva

| MVC part | Where it lives | What it does |
|---|---|---|
| **Model** | Salesforce objects, read and written by an Apex class | The data and the rules |
| **Controller** | The component's `.js`, plus a thin `@AuraEnabled` Apex controller | Reacts to clicks, calls Apex, holds state |
| **View** | The `.html` (and `.css`) | Shows the state; contains no business logic |

A fourth file, `.js-meta.xml`, tells Salesforce where the component may be placed.

Patterns every component here uses: `@wire` for read-only data (cached, re-renders when
inputs change); **imperative** Apex for anything that writes, because a wire cannot;
Lightning Data Service (`getRecord`) in the QR component so it needs no Apex at all;
`lightning-spinner` while waiting; `ShowToastEvent` so failures are never silent; and
`refreshApex` after a change.

---

## What was built

**Five Apex controllers**, each a thin wrapper that validates input, calls a Part 6 service,
and converts any error into an `AuraHandledException`:

| Controller | For | Notes |
|---|---|---|
| `MachineTimelineController` | machineTimeline | Hides AMC rows from users who cannot read AMC Contracts |
| `MachineHealthController` | machineHealthDashboard | `getHealth` cacheable; `simulateReading` imperative because it writes |
| `EngineerAssignmentController` | engineerAssignmentBoard | `getRecommendations` is **not** cacheable — it stores allocation rows |
| `SparePartsController` | sparePartsInventory | Uses `Security.stripInaccessible` so a missing field degrades instead of throwing |
| `MachineLookupController` | machineScanner | Upper-cases the input, so `eq-1001` works |

**Six component bundles** (the guide counts the QR pair as one component):

`machineTimeline` · `machineHealthDashboard` · `engineerAssignmentBoard` ·
`sparePartsInventory` · `machineQrCode` · `machineScanner`

Plus the `QR_Server` **CSP Trusted Site** for `https://api.qrserver.com`, deployed as
metadata rather than clicked in Setup.

---

## Where they are placed (Step 7.9)

| Page | Contains |
|---|---|
| **Installed Machine record page** | A **Details / Timeline / Health** tabset in the main region, and `machineQrCode` in the right sidebar |
| **Service Control Room** (App Page + tab) | `machineScanner`, then `engineerAssignmentBoard` |
| **Inventory Desk** (App Page + tab) | `sparePartsInventory` |
| Utility bar | **Placed** — `Scan Machine`, `utility:search` (finding 3) |

The Part 3 record page had no tabs; the four field sections were moved into a **Details**
tab so the two new tabs sit beside them rather than below the fields.

---

## Step 7.10 — every test

| Component | Test | Result |
|---|---|---|
| `machineTimeline` | Open EQ-1001 | **Pass.** Warranty ends 31 Dec 2026 badged *Upcoming*, breakdown Case 00001031 on 02 Dec 2026, commissioned 01 Jan 2026 — newest first |
| `machineHealthDashboard` | Press **Abnormal** on EQ-1001 | **Pass.** Toast *Reading logged*, ring turned red, header chip flipped **Healthy → Critical**, score 25, reason *Temperature 109.2 vs limit 95.0; Vibration 8.16 vs limit 7.1*, and Preventive Maintenance Case **00001044** created |
| | Press **Normal** | **Pass.** Back to Healthy, score 78, risk Low |
| `engineerAssignmentBoard` | Breakdown Case on EQ-1009, open the board | **Pass.** Case 00001045 listed; selecting it ranked **Vikram Singh 84.0, Neha Joshi 80.0, Manaswini Prathuru 48.0** and stored three `Engineer_Allocation__c` rows |
| | Press **Assign** | **Pass, with a caveat** — see finding 7. Assigning the top-ranked engineer fails because that user is deactivated. Assigning the active engineer sets the Case to **Working**, owner **Manaswini Prathuru**, marks the other two allocations *Rejected*, and creates visit **SV-00004** scheduled for tomorrow 10:00 IST |
| `sparePartsInventory` | Toggle **Low stock only** | **Pass.** Only SP-019 *Vacuum Gasket* (2 of 8) and SP-014 *Vibration Sensor* (3 of 10) show, both red |
| | Restock SP-014 by 20 | **Pass.** Stock 3 → 23 via an `In` transaction (IT-00005), low-stock flag cleared, badge fell **2 → 1** |
| `machineQrCode` | Open any machine | **Pass.** QR image renders on the record page — the CSP Trusted Site is working |
| `machineScanner` | Type `eq-1001`, press Enter | **Pass.** Navigated to EQ-1001; the Apex upper-cased the input |
| | Type `EQ-9999` | **Pass.** No navigation; the lookup refuses an unknown code |

The guide's expected low-stock pair is SP-007 and SP-014; this project's generated dataset
(Part 4) has SP-019 and SP-014. SP-014 matches, and the count of two is as specified.

**How the write actions were driven.** The `Assign` and `Restock` buttons live inside
`lightning-datatable`, whose row actions do not fire from synthetic mouse events, so those
two were exercised through their Apex entry points (`EngineerAssignmentController.assignEngineer`
and `SparePartsController.restockPart`) rather than by a scripted click. That is the same
code the buttons call. Everything else — the tabs, the Simulate buttons, the low-stock
toggle, the lookup box — was driven by clicking and typing in the browser.

All Step 7.10 side effects were then reverted (`scripts/apex/part7_test_cleanup.apex`):
SP-014 back to 3, the two simulated readings and Case 00001044 deleted, EQ-1001 re-scored
to Healthy. The Part 4 numbers hold: **30 readings, 2 low-stock parts**. The assignment on
Case 00001045 was deliberately kept as evidence.

---

## Findings and deviations

**1. The record-page tabset is `flexipage:tab`, with `body` and `title`.** Each tab is a
`componentInstance` of `flexipage:tab` carrying a `body` property naming its facet and a
`title` property holding the label; the tabs facet is then named by the `tabs` property of
a `flexipage:tabset` in the `main` region. Trying `flexipage:tab2` instead failed the
deploy with *"Facet Facet-detailsTab is not used anywhere in the Lightning page
definition"* — the same diagnostic that cost six deploys in Part 3. **A FlexiPage reports
a wrong property name as an unused facet, never as a bad property**, so when that error
appears the facet is fine and the property is wrong.

**2. A FlexiPage can render blank until the session reloads it.** The first deploy of the
tabset succeeded, and then the record page rendered completely empty — no header, no
sidebar. Nothing was wrong: opening it in a fresh browser tab showed the tabs correctly.
The same session-level caching hit the Quote layout in Part 6. **Do not conclude the
metadata is broken from a blank page; reload in a new tab first.**

**3. A utility bar item's label and icon are `decorator` properties, not component
properties.** This one took three attempts to see. Placing `machineScanner` on the utility
bar needs `label` and `icon` on the component instance, but setting them the ordinary way
gives *"Invalid property [label] in component [c:machineScanner]"*, and leaving them out
gives *"missing required decorator property [label]"*. Both messages are true at once,
which is what made it look unsolvable.

The answer is the optional `<type>` element on `componentInstanceProperties`. A property
with no `type` is a **pass-through** property and must be an `@api` field the component
declares; a property marked `decorator` is one the *utility bar* consumes — the label on
the button, the icon beside it. So:

```xml
<componentInstanceProperties>
    <name>label</name>
    <type>decorator</type>
    <value>Scan Machine</value>
</componentInstanceProperties>
```

Deployed and confirmed by retrieving the page back out of the org. Two caveats:

- `panelWidth` and `panelHeight` are **not** valid decorators here — *"Invalid decorator
  property panelHeight"*. Only `label` and `icon` are accepted, so the panel keeps its
  default size.
- The `label` property declared in the component's `lightning__UtilityBar` `targetConfig`,
  added during an earlier attempt, **cannot be removed** while the component sits on a
  Lightning page: *"You can't remove the property tag named 'label' … The component is in
  use on one or more Lightning pages"*. It stays, declared and harmless.

Seen working on 03-Dec-2026: `7.10-utility-bar-scan-machine-in-app.jpg` (the **Scan
Machine** button sitting in the bar on every page of the app),
`7.11-utility-bar-panel-open.jpg` (the panel open, *Find a machine* inside it) and
`7.12-utility-scanner-opens-EQ-1001.jpg` (typing `EQ-1001` in the panel and landing on the
machine record — the point of putting it in the bar: it works from wherever you are).

The component is also on the **Service Control Room** App Page, which the guide explicitly
allows ("it also works on an App Page for a projector demo"), so it is reachable two ways.

**4. A new tab is invisible if the user has personalised the app navigation.** After
deploying both tabs into `CustomApplication EquipCare_360`, `/lightning/n/Service_Control_Room`
answered *"Page doesn't exist"* inside EquipCare 360 while working perfectly in the Sales
app. The app metadata was correct — the nav bar's `* More` marker showed this user had a
personalised 21-item navigation that predated the change. `isNavPersonalizationDisabled`
is now **true** for the app, which is the right setting for a demo whose navigation must
be predictable. **Confirmed fixed on the next login**: Service Control Room and Inventory
Desk now appear as tabs inside EquipCare 360 (`7.9-service-control-room-tab-in-app.jpg`).
The lingering personalisation only survives the session it was made in.

**5. Lightning Page tabs also need profile tab visibility.** Deploying the `CustomTab` and
adding it to the app is not enough — the tab defaults to Hidden on every profile.
`Admin.profile` gained `tabVisibilities` entries for `Service_Control_Room` and
`Inventory_Desk`. This is the Part 2 lesson repeating: **metadata deploys grant structure,
not permission.**

**6. `lightning-progress-ring` discards its slot content.** The guide puts the score inside
the ring as a child `<span>`. Inspecting the rendered element showed `value: 78` and
`innerHTML: ""` — the ring draws correctly but the number never appears. The score now sits
directly under the ring with a *health score* caption, which also reads better at a
distance during a demo.

**7. The Part 4 licence ceiling blocks assignment, not just ranking.** `Assign` on the
top-ranked engineer failed with **`INACTIVE_OWNER_OR_USER`**: four of the five engineers
are deactivated to stay inside the Developer Edition's four-licence limit, and Salesforce
refuses to make an inactive user a record owner. Ranking them is correct and deliberate —
without them the algorithm has one candidate and nothing to demonstrate — but only Manaswini
Patel can actually be assigned. `EngineerAssignmentService.assign` now checks `IsActive`
first and throws a sentence the board can show, instead of a raw DML error. **This is a
good thing to raise yourself in the viva:** it is a real constraint of the edition, the
ranking is unaffected, and the fix in a licensed org is simply to activate the user.

**8. `AuraHandledException` cannot be thrown outside a UI context.** Testing
`EngineerAssignmentController.assignEngineer` from anonymous Apex produced
*"System.LimitException: Can only throw this exception type from VisualForce or Aura
context"* — the controller caught the real error and died trying to re-throw it. The
genuine cause only appeared when the **service** was called directly. When a controller
goes quiet, test the service underneath it.

**9. A scheduled job blocks Apex deployment.** With `EquipCare Nightly Maintenance`
registered, every Apex class in the deploy was rejected with *"You can bypass this error by
allowing deployments with Apex jobs in the Deployment Settings page in Setup."* The
deployable form of that setting is
`DeploymentSettings.doesSkipAsyncApexValidation = true`, now committed under
`force-app/main/default/settings/`. The alternative — abort the job, deploy, reschedule —
would have to be repeated on every Apex deploy for the rest of the project.

**10. `CspTrustedSite` has no `isApplicableToScriptSrc`.** The field does not exist on the
object in this API version; including it fails with *"Element … invalid at this location"*.
The valid set is ConnectSrc, FontSrc, FrameSrc, ImgSrc, MediaSrc and StyleSrc. Only
`isApplicableToImgSrc` is true here, which is the least the QR image needs.

**An honest note about the QR code**, worth saying before an evaluator asks: the image
comes from a free public service, so the machine code leaves the org inside the image URL.
A machine code is not sensitive, but a production system would bundle a QR library as a
Static Resource and draw the code locally.

---

## Screenshots

| File | Shows |
|---|---|
| `7.1-record-page-tabs-and-qr.jpg` | Details / Timeline / Health tabs, QR code rendering in the sidebar |
| `7.2-machine-timeline-EQ-1001.jpg` | Timeline newest-first with the *Upcoming* badge |
| `7.3-machine-health-healthy.jpg` | Health dashboard, Healthy, with the Simulate buttons |
| `7.4-simulate-abnormal-critical.jpg` | After **Abnormal**: toast, red ring, header chip **Critical** |
| `7.5-engineer-assignment-board-ranked.jpg` | Ranked engineers with the full score breakdown |
| `7.6-spare-parts-inventory.jpg` | 20 parts, 2 low stock, rupee unit costs |
| `7.7-low-stock-filter.jpg` | Low stock only — SP-019 and SP-014 |
| `7.8-after-restock-badge-1.jpg` | Badge fallen to 1 low stock after the restock |

---

## Checkpoint — end of Part 7

- [x] Five Apex controllers and five components deployed (six bundles)
- [x] Components placed on the record page and two App Pages
- [x] **Utility bar** — `machineScanner` placed as a decorator-typed item (finding 3)
- [x] Every test in Step 7.10 passes, including the Abnormal reading test
- [x] Committed to Git
