# Part 1 — Environment and App Setup

> Guide reference: Part 1, Steps 1.1–1.8 (Week 1, Days 1–2)
> Org: **orgfarm-b7bf90ecdb-dev-ed** (Developer Edition) · Org ID `00Dg700000SdSXP` · Instance `USA1140`
> Screenshots: `docs/screenshots/part1/`

---

## Step 1.1 — Developer Edition org and Company Information ✅

The org was created from `developer.salesforce.com/signup`. **Note:** the signup form has changed since the guide was written — it no longer asks for a Username. It now collects First name, Last name, Job title, Company, Country/region, Work email and an agreement tick; Salesforce then emails a verification link where the password is set and the assigned username is shown.

Company Information was found in the US defaults the guide warns about, and changed to:

| Setting | Before | After |
|---|---|---|
| Default Locale | English (United States) | **English (India)** |
| Default Language | English | English (unchanged) |
| Default Time Zone | (GMT-08:00) Pacific Standard Time (America/Los_Angeles) | **(GMT+05:30) India Standard Time (Asia/Kolkata)** |
| Currency Locale | English (United States) - USD | **English (India) - INR** |

> ⚠️ When picking the time zone, Salesforce offers **two** entries labelled "(GMT+05:30) India Standard Time" — `Asia/Colombo` (Sri Lanka) and `Asia/Kolkata` (India). Kolkata is the correct one.

Evidence: `step-1.1-company-information-india-inr-ist.jpg`

**Not changed:** the Address Country is still "United States" and Organization Name is still the institute name. Neither is required by the guide and neither affects money, dates or the Flows.

## Step 1.2 — My Domain ✅

Already provisioned by Salesforce and in active use — the org is being accessed through it.

| Field | Value |
|---|---|
| Current My Domain URL | `orgfarm-b7bf90ecdb-dev-ed.develop.my.salesforce.com` (with partitioned enhanced domains) |
| My Domain Name | `orgfarm-b7bf90ecdb-dev-ed` |
| Domain Suffix | Standard (`*.my.salesforce.com`) |

New orgs no longer need a separate "Deploy to Users" step — My Domain is on from creation. This unblocks LWCs (Part 7), the Salesforce CLI login and the mobile app.

Evidence: `step-1.2-my-domain.jpg`

## Step 1.3 — Licence reality check ⚠️ IMPORTANT

This is the constraint the guide predicted in **blueprint gap #13**, and it is real in this org.

| Licence | Total | Used | **Remaining** |
|---|---|---|---|
| **Salesforce** | 4 | 2 | **2** |
| Salesforce Platform | 6 | 0 | 6 |
| Chatter Free | 5,000 | 1 | 4,999 |
| Analytics Cloud Integration User | 2 | 2 | 0 |

The two used Salesforce licences are held by:

| User | Alias | Profile |
|---|---|---|
| EPIC, OrgFarm | OEPIC | System Administrator |
| MANASWINI, PRATHURU | 23p | System Administrator |

### What this means for Part 8

The design wants ~9 persona users (5 Service Engineers + Service Manager, Inventory Manager, Sales Executive, Executive). **Only 2 Salesforce licences are free.** The Salesforce Platform licences cannot stand in for engineers, because the Platform licence excludes the standard CRM objects — including **Case**, which engineers must work in.

So the Step 1.3 workaround is **mandatory**, not optional:

1. Create persona users **one at a time**, and create each one's `Engineer_Skill__c` record (Part 4) immediately after.
2. **Deactivate** users not needed active for the demo (Setup → Users → untick Active). Deactivating frees the licence; lookups to inactive users stay intact.
3. Keep **one active user per persona you will log in as**. With 2 free licences, plan to rotate: activate the persona you are about to demo, deactivate the previous one.
4. In `EngineerAssignmentService` (Part 6), **do not filter on `Engineer__r.IsActive`**. Say in the viva that production code would filter on it and that it was left off only because of the Developer Edition licence limit.

Evidence: `step-1.3a-user-licenses.jpg`, `step-1.3b-all-users.jpg`

## Step 1.4 — Developer tools

| Tool | Status | Version / Path |
|---|---|---|
| Git | ✅ | 2.53.0.windows.2 |
| Node.js | ✅ | v24.14.0 (npm 11.9.0) |
| Salesforce CLI (`sf`) | ✅ | @salesforce/cli 2.128.5 |
| VS Code | ✅ | `C:\Users\manas\AppData\Local\Programs\Microsoft VS Code` |
| **Java JDK 17 or 21** | ❌ **MISSING** | — |
| Salesforce Extension Pack | not verified | install from VS Code → Extensions |
| Data Loader | not needed until Part 4 | Setup → Data Loader |

> ❌ **Java is not installed.** It is not needed for Part 1, 2, 3 or 4, but the **Apex language server in VS Code needs it from Part 6 onward** — without it you lose Apex syntax checking, go-to-definition and the debugger. Install any OpenJDK 17 or 21 build (for example Microsoft Build of OpenJDK or Eclipse Temurin) before Week 5, then restart VS Code.

## Step 1.5 — Source project and Git

The SFDX project was generated with `sf project generate --name equipcare360 --template standard` and its contents placed at the **root of this folder**, so the Salesforce source, the documentation and the screenshots live in one repository:

```
sfproject/
├── force-app/main/default/      ← Salesforce metadata lives here
├── config/project-scratch-def.json
├── scripts/{apex,soql}/
├── docs/                        ← Part write-ups + screenshots
├── PROJECT-CHECKLIST.md
├── sfdx-project.json
└── EquipCare 360 — Complete Step-by-Step Build Guide.pdf
```

Git was initialised on branch `main` and the work committed as **two phase commits**, following the guide's "commit after every phase" rule:

| Commit | Contents |
|---|---|
| `Part 0: project understanding and build guide` | The build guide PDF and the Part 0 digest |
| `Part 1: SFDX project, org setup and evidence screenshots` | SFDX scaffold, Part 1 write-up, 14 screenshots, checklist |

These were rebased onto the repo's existing `Initial commit` (which held only a placeholder `README.md`) to keep a linear history, and the placeholder README was replaced with a real project README. Pushed to **https://github.com/Manaswini9421/Salesforce-project** on branch `main`.

Commit identity is repo-local (`git config user.name` / `user.email` set inside this repo only, not globally), so other repositories on this machine are unaffected.

The org was authorised with the CLI:

```powershell
sf org login web --alias equipcare --set-default --instance-url https://orgfarm-b7bf90ecdb-dev-ed.develop.my.salesforce.com
```

`sf org list` now shows:

| Alias | Username | Org Id | Status |
|---|---|---|---|
| `equipcare` 🍁 (default) | `23p61a67f2.3fe63d84ec0a@agentforce.com` | `00Dg700000SdSXPEA3` | Connected |

**The two commands used constantly from here on:**

```powershell
sf project retrieve start --metadata CustomObject:Installed_Machine__c
```

```powershell
sf project deploy start --source-dir force-app
```

The first pulls something built in Setup down into the project; the second pushes code up to the org.

## Step 1.6 — Standard features ✅

| Feature | Status |
|---|---|
| **Quotes** | ✅ Enabled. The Quotes related list was added to all four Opportunity page layouts (Marketing, Sales, Support, and the default Opportunity Layout). Confirmed: the setting page now reads "Disable Quotes", meaning Quotes is on. |
| Opportunity stage Closed Won | ✅ Standard, already present |
| **Custom Notifications** | ✅ Available at Setup → Notification Builder → Custom Notifications. The notification **types** are created in Part 5, not now. |
| Field History Tracking | Deferred — set per object in Part 3 |
| Dynamic Forms | ✅ Available by default |

Evidence: `step-1.6a-quotes-enabled.jpg`, `step-1.6b-quotes-related-list-layouts.jpg`, `step-1.6c-custom-notifications-available.jpg`

## Step 1.7 — Queue and Public Groups ✅

**Queue** — this is what gives the 4-hour SLA rule a definition of "unassigned": a Case whose owner is still this queue.

| Label | Queue Name (API) | Supported Objects | Members |
|---|---|---|---|
| Unassigned Service Cases | `Unassigned_Service_Cases` | Case | none (by design, for now) |

**Public Groups** — stable recipients for Flow notifications, so no user's name is ever hard-coded inside a Flow (a classic marking-down point). Members are added in Part 8.

| Label | Group Name (API) |
|---|---|
| Service Managers | `Service_Managers` |
| Inventory Managers | `Inventory_Managers` |
| Service Engineers | `Service_Engineers` |
| Executives | `Executives` |

Case assignment to the queue is handled by **Flow 3a in Part 5**, not by an assignment rule, so there is only one mechanism to maintain.

Evidence: `step-1.7a-queue-unassigned-service-cases.jpg`, `step-1.7b-public-groups.jpg`

## Step 1.8 — The "EquipCare 360" Lightning app ✅

| Setting | Value |
|---|---|
| App Name | EquipCare 360 |
| Developer Name (API) | `EquipCare_360` |
| Description | Equipment lifecycle CRM for ABC Industrial Machines |
| Navigation Style | Standard navigation |
| Supported Form Factors | Desktop and phone |
| Utility Items | none |
| User Profiles | System Administrator |

**Navigation items, in order:** Accounts · Contacts · Leads · Opportunities · Quotes · Cases · Tasks · Reports · Dashboards

The custom object tabs get added at the end of Part 2, once the objects exist.

Verified: the app opens from the App Launcher and all nine tabs render.

Evidence: `step-1.8a-new-lightning-app-details.jpg`, `step-1.8b-app-navigation-items.jpg`, `step-1.8c-app-user-profiles.jpg`, `step-1.8d-app-launcher.jpg`, `step-1.8e-equipcare360-app-open.jpg`

---

## Checkpoint — end of Part 1

| Guide checkpoint item | Status |
|---|---|
| Org currency INR, time zone India Standard Time | ✅ |
| My Domain deployed | ✅ |
| Licence count noted and the user plan chosen | ✅ (4 total / 2 free — rotation plan above) |
| `sf org list` shows the org; project pushed to GitHub | ✅ Alias `equipcare` is the **default** org; pushed to `Manaswini9421/Salesforce-project` |
| Quotes enabled | ✅ |
| Queue and four Public Groups created | ✅ |
| "EquipCare 360" app opens from the App Launcher | ✅ |

**All seven checkpoint items pass. Part 1 is complete and Part 2 can start.**

### Carried forward (not blocking Part 2)

1. **Install Java JDK 17 or 21** — needed by the Apex language server in VS Code from **Part 6** onward. Install any OpenJDK 17/21 build and restart VS Code.
2. **Verify the Salesforce Extension Pack** is installed in VS Code (Command Palette should offer `SFDX:` commands).
3. **Licence rotation plan** — only 2 Salesforce licences are free, so persona users in **Part 8** must be activated and deactivated in turn rather than all existing at once.
