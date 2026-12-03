# Part 4 — Sample Dataset and Bulk Load

> Guide reference: Part 4, Steps 4.1–4.9 (Week 2, Days 4–7)
> Org: **orgfarm-b7bf90ecdb-dev-ed** · Data: [`data/`](../data) · Generator: [`scripts/data/make_equipcare_data.py`](../scripts/data/make_equipcare_data.py)
>
> This is the other half of **Evaluation Metric 2 (Data Management)**. The requirement is to demonstrate a **bulk upsert keyed on an External ID**, not records clicked in by hand.

---

## The dataset

The guide refers to an `equipcare_sample_data.zip` attached to the original chat. That attachment is not in this project, so the ten files were **generated from the guide's specification** instead — same counts, same story, same deliberately-chosen edge cases.

| File | Object | Rows |
|---|---|---|
| `01_accounts.csv` | Account | 10 |
| `02_contacts.csv` | Contact | 15 |
| `03_machine_models.csv` | Machine_Model__c | 5 |
| `04_spare_parts.csv` | Spare_Part__c | 20 |
| `05_installed_machines.csv` | Installed_Machine__c | 20 |
| `06_amc_contracts.csv` | AMC_Contract__c | 10 |
| `07_machine_readings.csv` | Machine_Reading__c | 30 |
| `08_cases.csv` | Case | 10 |
| `09_maintenance_plans.csv` | Maintenance_Plan__c | 10 |
| `10_engineer_skills_TEMPLATE.csv` | Engineer_Skill__c | 15 (awaiting User Ids) |

Ten Indian industrial customers across Gujarat, Maharashtra and Rajasthan, five ABC machine models, and twenty installed machines.

### Dates move with the demo

Every date is generated **relative to a reference day**, so the demo keeps working as time passes:

```powershell
python scripts/data/make_equipcare_data.py --today 2026-12-02 --out data
```

Re-run it with a new `--today` before a rehearsal and reload. Generated against 2 Dec 2026:

| Edge case | Why it is there |
|---|---|
| **EQ-1001** commissioned 1 Jan 2026, 12-month warranty → ends **31 Dec 2026, 29 days out** | The demo machine. Inside the 90-day renewal window, so the Flow has something to find. |
| **EQ-1002** 24-month warranty → ends in **70 days** | A second renewal candidate, to show the Flow is not a one-off. |
| AMC contracts at **30, 45, 60, 88** days | The four that fall inside the window. |
| AMC contract at **91 days** | Deliberately *just* outside, to prove the rule is exact rather than approximate. |
| One AMC already **expired** (−40 days), Status = Expired | Negative Days Remaining that must **not** be counted, because the Flow filters on Active. |
| **EQ-1007** three Breakdown Cases, **EQ-1005** two, **EQ-1001** one | Feeds the 3-failures-in-90-days rule in Part 6: one machine trips it, one is close, one is not. |
| **EQ-1004** final reading 102.5 °C (Air Compressor limit 95) | Trips a critical temperature in Part 6. |
| **EQ-1009** final reading 6.2 mm/s vibration (CNC limit 4.5) | Trips a critical vibration. |
| **EQ-1006** final reading 76.5 °C / 3.4 mm/s (Vacuum Dryer, 80 % of limit) | Sits in the warning band. |
| **SP-014 Vibration Sensor** (3 of 10) and **SP-019 Vacuum Gasket** (2 of 8) | The only two parts where `Low_Stock__c` is true. |

## How it was loaded, and why not Data Loader

The guide uses the **Data Loader** desktop app. Two things made the Salesforce CLI the better tool here:

1. **Data Loader cannot run on this machine.** It is a Java application, and Java is not installed (recorded as an open item since Part 1).
2. The CLI performs the *same operation* — `sf data upsert bulk` goes through the **Bulk API** with an External ID, which is exactly what the evaluation asks to see. It also produces the same success and error files.

```powershell
sf data upsert bulk --sobject Account --file data/01_accounts.csv --external-id Account_Code__c --wait 10
sf data import bulk --sobject Contact --file data/02_contacts.csv --wait 10
```

> If your evaluator specifically wants to see **Data Loader itself**, install a JDK first, then re-run any one of the upserts through the GUI. The CSVs are already in the right shape — see the note on headers below.

### Relationship columns

Rather than mapping columns in a GUI, the CSV headers use the **`Relationship.ExternalIdField`** form, which the guide itself recommends as the fallback and which both Data Loader auto-match and the Bulk API understand:

| File | Header | Resolves to |
|---|---|---|
| Contacts, Cases | `Account.Account_Code__c` | the parent Account |
| Installed Machines | `Customer__r.Account_Code__c` | the Customer lookup |
| Installed Machines | `Machine_Model__r.Model_Code__c` | the Model lookup |
| AMC, Readings, Plans, Cases | `Installed_Machine__r.Machine_Code__c` | the machine, by business key |

No Salesforce Ids appear anywhere in the dataset — every relationship is resolved by business key, which is the whole point of the External ID design from Part 2.

## Load order and results

Parents first, because a child row whose parent does not exist yet simply fails.

| # | File | Object | Operation | Matched on | Result |
|---|---|---|---|---|---|
| 1 | `01_accounts.csv` | Account | **Upsert** | `Account_Code__c` | 10 ✅ |
| 2 | `03_machine_models.csv` | Machine_Model__c | **Upsert** | `Model_Code__c` | 5 ✅ |
| 3 | `04_spare_parts.csv` | Spare_Part__c | **Upsert** | `Part_Code__c` | 20 ✅ |
| 4 | `02_contacts.csv` | Contact | Insert | — | 15 ✅ |
| 5 | `05_installed_machines.csv` | Installed_Machine__c | **Upsert** | `Machine_Code__c` | 20 ✅ |
| 6 | `06_amc_contracts.csv` | AMC_Contract__c | Insert | — | 10 ✅ |
| 7 | `07_machine_readings.csv` | Machine_Reading__c | Insert | — | 30 ✅ |
| 8 | `09_maintenance_plans.csv` | Maintenance_Plan__c | Insert | — | 10 ✅ |
| 9 | Users + `10_engineer_skills.csv` | User, Engineer_Skill__c | Create, then Insert | — | 5 users + 15 skills ✅ |
| 10 | `08_cases.csv` | Case | Insert | — | 10 ✅ (without `CreatedDate`) |

**145 records loaded, 0 failures** on the final run.

### Two real failures on the way, both kept as evidence

Both error files are in [`data/load-results/`](../data/load-results) because the guide's Step 4.9 is about reading them.

**1. Accounts — all 10 rows rejected.**

```
FIELD_INTEGRITY_EXCEPTION: A country/territory must be specified before
specifying a state value for field: Billing State/Province
```

This org has **State and Country picklists enabled**, so `BillingState` is meaningless without `BillingCountry`. Fixed by adding a `BillingCountry` column of `India`. Worth knowing: the guide's CSV spec does not include that column, so anyone following it literally will hit this.

**2. Cases — all 10 rows rejected.**

```
INVALID_FIELD_FOR_INSERT_UPDATE: Unable to create/update fields: CreatedDate.
```

This is exactly what **Step 4.3** exists to prevent, and it is still outstanding — see below.

## Step 4.7 — Proof that the upsert works ✅

The ten-minute exercise the guide calls "the live evidence that External IDs work". A copy of the accounts file was edited to **rename one existing row** and **add one brand-new row**, then upserted:

```
BEFORE: accounts = 10;  ACC-001 name = Sunrise Manufacturing
        -> upsert 11 rows: Successful 11, Failed 0
AFTER : accounts = 11;  ACC-001 name = Sunrise Manufacturing Ltd
                        ACC-011     = Vindhya Engineering Works
```

Read that carefully: **eleven rows went in and the account count rose by exactly one.** The ten rows whose `Account_Code__c` already existed were *updated in place* — no duplicates — and only the unmatched row was created. That is the entire argument for External IDs, demonstrated on live data.

Then reverted — the canonical file was re-upserted (restoring the name) and ACC-011 deleted:

```
REVERTED: accounts = 10;  ACC-001 name = Sunrise Manufacturing
```

## Step 4.8 — Verification ✅ all six match

| Query | Expected | Actual |
|---|---|---|
| `SELECT COUNT() FROM Installed_Machine__c` | 20 | **20** ✅ |
| EQ-1001 Warranty End Date / Status | 2026-12-31, In Warranty | **2026-12-31, In Warranty** ✅ |
| AMCs with `Days_Remaining__c <= 90` and Active | 4 | **4** ✅ |
| Breakdown Cases on EQ-1007 | 3 | **3** ✅ |
| Spare Parts with `Low_Stock__c = true` | 2 | **2** ✅ |
| `SELECT COUNT() FROM Machine_Reading__c` | 30 | **30** ✅ |

The warranty and low-stock results are doing double duty: they also prove the **formula fields from Part 2 calculate correctly against real data**, including the cross-object formulas that reach through the model and customer lookups.

## Step 4.4 — Engineer users and skills ✅

Five engineer Users were created on the **Minimum Access - Salesforce** profile, with India locale and Asia/Kolkata time zone. Usernames follow the guide's pattern; all five activation emails route to one inbox using the `+alias` trick.

| Engineer | Username | Active |
|---|---|---|
| Manaswini Prathuru | `manaswini.prathuru@equipcare.manaswini.demo` | ✅ **yes** |
| Neha Joshi | `neha.joshi@equipcare.manaswini.demo` | deactivated |
| Vikram Singh | `vikram.singh@equipcare.manaswini.demo` | deactivated |
| Pooja Mehta | `pooja.mehta@equipcare.manaswini.demo` | deactivated |
| Sanjay Kulkarni | `sanjay.kulkarni@equipcare.manaswini.demo` | deactivated |

### The licence juggle, in practice

Part 1 found only **2 free Salesforce licences**, and five users were needed. The Step 1.3 workaround was applied literally: create a user, then deactivate it before creating the next, because deactivating returns the licence while leaving every lookup to that user intact.

End state: **3 of 4 licences used** (two System Administrators plus Manaswini Prathuru), leaving **one free** for rotating through the other personas in Part 8.

All five were added to the **Service Engineers** public group, so the Part 5 notification Flows have a stable recipient.

> ⚠️ **Carry this into Part 6.** Four of the five engineers are inactive. `EngineerAssignmentService` must therefore **not** filter on `Engineer__r.IsActive`, exactly as Step 1.3 warns. Say in the viva that production code would filter on it, and that it was left off only because of the Developer Edition licence ceiling.

### The skill matrix — 15 records

Three machine-type skills per engineer, which is what the weighted assignment in Part 6 scores against:

| Engineer | Skills (level) | Base region |
|---|---|---|
| Manaswini Prathuru | Air Compressor (5), Industrial Pump (4), Vacuum Dryer (3) | Gujarat |
| Neha Joshi | CNC Machine (5), Hydraulic Press (4), Air Compressor (3) | Maharashtra |
| Vikram Singh | Hydraulic Press (5), Industrial Pump (4), CNC Machine (3) | Rajasthan |
| Pooja Mehta | Vacuum Dryer (5), **Air Compressor (4) — unavailable**, CNC Machine (2) | Gujarat |
| Sanjay Kulkarni | Industrial Pump (5), Vacuum Dryer (4), Hydraulic Press (3) | Maharashtra |

Pooja Mehta's Air Compressor row has `Is_Available__c = false` on purpose: without it, the 30 % availability dimension of the scoring has nothing to exclude and the demo cannot show it working.

The skills loaded cleanly, which incidentally re-proves the Part 3 validation rule — `Skill_Level_1_to_5` accepted every value because they are all inside 1–5.

---

## Checkpoint — end of Part 4

| Guide checkpoint item | Status |
|---|---|
| All 10 files loaded in the order of Step 4.2; each success file reviewed | ✅ 10 of 10 |
| Verification queries in Step 4.8 match | ✅ 6 of 6 |
| Five engineer Users exist (or fewer, with the licence workaround) and their skill records are loaded | ✅ 5 users, 15 skills |
| Upsert proof done once | ✅ |
| Commit the CSV folder to `data/` in Git | ✅ |

**145 records loaded in total, 0 failures on the final run.**

### Step 4.3 — back-dated Cases (completed 3 December 2026)

**Step 4.3 — back-dated Cases.** The ten Cases loaded without their `CreatedDate`, so they all show as created today. Every checkpoint number is unaffected, but the Part 6 demo is weaker: with real dates, one Case falls *outside* the 90-day window and proves the rolling count is exact rather than just counting everything.

To fix it:

1. Setup → **User Interface** → tick **"Enable 'Set Audit Fields upon Record Creation' and 'Update Records with Inactive Owners' User Permissions"** → Save.
2. Setup → Permission Sets → New → `Data Load Admin` → System Permissions → tick **Set Audit Fields upon Record Creation** → Save → Manage Assignments → add yourself.
3. Delete the ten Cases and reload the canonical file, which still carries the dates:

```powershell
sf data query -q "SELECT Id FROM Case" -r csv > cases.csv
sf data delete bulk --sobject Case --file cases.csv --wait 10
sf data import bulk --sobject Case --file data/08_cases.csv --wait 10
```

The blocker was that the org preference in step 1 is **not exposed as deployable metadata**. That was confirmed rather than assumed: `Settings:UserInterface` retrieves 22 keys and none of them is this one, and deploying a permission set containing `CreateAuditFields` fails with **"Unknown user permission: CreateAuditFields"** until the preference is ticked. The permission does not exist in the org before then.

**What was actually done.** The preference was ticked in Setup, `Data_Load_Admin.permissionset` deployed and assigned, the ten loaded Cases deleted (matched on subject, so the Cases that Apex and the Flows had created since were left alone), and `data/08_cases.csv` reloaded — **10 of 10, 0 failures**. The permission set was then **unassigned**: the ability to forge `CreatedDate` is not something to leave switched on, and Part 8's whole argument is least privilege. It stays in the repo to re-assign for the next load.

The dates are now real:

| Created | Case | Machine | Type |
|---|---|---|---|
| 18 Sep 2026 | 00001046 | EQ-1007 | Breakdown |
| 03 Oct 2026 | 00001049 | EQ-1005 | Breakdown |
| 08 Oct 2026 | 00001052 | EQ-1003 | Preventive Maintenance |
| 23 Oct 2026 | 00001047 | EQ-1007 | Breakdown |
| 02 Nov 2026 | 00001051 | EQ-1001 | Breakdown |
| 07 Nov 2026 | 00001053 | EQ-1006 | Preventive Maintenance |
| 12 Nov 2026 | 00001050 | EQ-1005 | Breakdown |
| 20 Nov 2026 | 00001048 | EQ-1007 | Breakdown |
| 24 Nov 2026 | 00001054 | EQ-1010 | Preventive Maintenance |
| 27 Nov 2026 | 00001055 | EQ-1009 | Mechanical |

Re-running `MachineFailureService.evaluate` against those real dates gives **EQ-1007 three breakdowns in 90 days (flagged), EQ-1005 two (not flagged), EQ-1001 one (not flagged)** — the same verdicts as before, but for the first time the rolling window is doing real work instead of counting records that were all created the same morning. All the Part 4 checkpoint numbers still hold: 20 machines, 10 AMC contracts, 30 readings, 2 low-stock parts.

### A defect the reload exposed

Reloading put every Case through Flow 3, which had **no entry criteria at all** — it queued any new Case with a machine, including the six loaded as already `Closed`. Six closed Cases landed in the live Unassigned Service Cases queue, and because their `CreatedDate` is weeks in the past the 4-hour SLA scheduled path fired immediately and marked them breached.

Flow 3 now carries `Status != Closed` on its start element, and the six rows were repaired (`scripts/apex/part4_step43_fix_closed_cases.apex`). The seven genuinely open, genuinely old unassigned Cases are left flagged as breached, because that is true.

**The general lesson:** a record-triggered Flow written for live data behaves differently when a data load replays history through it. Any Flow that routes, escalates or notifies on create needs an entry condition that excludes records loaded in a terminal state.
