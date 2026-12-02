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
| 9 | Users + `10_engineer_skills.csv` | User, Engineer_Skill__c | Manual, then Insert | — | ⏳ see below |
| 10 | `08_cases.csv` | Case | Insert | — | 10 ✅ (without `CreatedDate`) |

**130 records loaded, 0 failures** on the final run.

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

---

## Checkpoint — end of Part 4

| Guide checkpoint item | Status |
|---|---|
| All 10 files loaded in the order of Step 4.2; each success file reviewed | ⚠️ 9 of 10 — engineer skills need Users first |
| Verification queries in Step 4.8 match | ✅ 6 of 6 |
| Five engineer Users exist and their skill records are loaded | ❌ Outstanding — needs your decision, see below |
| Upsert proof done once | ✅ |
| Commit the CSV folder to `data/` in Git | ✅ |

### Two things still open

**1. Step 4.3 — back-dated Cases.** The Cases loaded without their `CreatedDate`, so all ten currently show as created today. The counts are unaffected and every checkpoint query passes, but the Part 6 demo is weaker: with real dates, one Case sits *outside* the 90-day window and proves the rolling count is exact.

To fix, enable the setting and reload:

1. Setup → **User Interface** → tick **"Enable 'Set Audit Fields upon Record Creation' and 'Update Records with Inactive Owners' User Permissions"** → Save.
2. Setup → Permission Sets → New → `Data Load Admin` → System Permissions → tick **Set Audit Fields upon Record Creation** → Save → Manage Assignments → add yourself.
3. Delete the ten Cases and reload the canonical file, which still carries the dates:

```powershell
sf data query -q "SELECT Id FROM Case" -r csv > cases.csv
sf data delete bulk --sobject Case --file cases.csv --wait 10
sf data import bulk --sobject Case --file data/08_cases.csv --wait 10
```

This could not be done here because the org preference in step 1 is **not exposed as deployable metadata** — it exists only on that Setup page — and the browser was unusable at the time.

**2. Step 4.4 — the five engineer Users.** Creating `Rakesh Patel`, `Neha Joshi`, `Vikram Singh`, `Pooja Mehta` and `Sanjay Kulkarni` means creating five real user identities with usernames and email addresses, and Salesforce emails an activation link for each one. That is your call to make, not mine, so it is waiting on you — particularly the email address to use, since the guide's `yourname+rakesh@gmail.com` trick routes all five to one inbox.

Remember the **licence constraint from Part 1**: only 2 Salesforce licences are free. The Step 1.3 workaround is to create each user, create their skill records, then deactivate them before creating the next — deactivating frees the licence and leaves the lookups intact.

Once the Users exist, paste their Ids into `10_engineer_skills_TEMPLATE.csv`, save it as `10_engineer_skills.csv` and load:

```powershell
sf data import bulk --sobject Engineer_Skill__c --file data/10_engineer_skills.csv --wait 10
```

The template already carries the skill matrix: each engineer has three machine-type skills rated 1–5, a base region and an availability flag — the four inputs the weighted assignment in Part 6 scores on. Pooja Mehta's Air Compressor row is deliberately `Is_Available__c = false`, so the availability dimension has something to exclude.
