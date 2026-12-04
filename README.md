# EquipCare 360

A Salesforce application that follows an industrial machine through its entire life:

> sold → installed → under warranty → under an AMC → broken down → repaired with spare parts → monitored so it breaks less often

Built for the fictional **ABC Industrial Machines** (Ahmedabad, trading in INR). The demo tells the story with one customer, *Sunrise Manufacturing*, and one machine, *EQ-1001*.

---

## Repository layout

```
.
├── force-app/main/default/   Salesforce metadata (objects, Apex, LWCs, Flows)
├── config/                   Scratch org definition
├── scripts/                  Throwaway Apex and SOQL
├── docs/
│   ├── PART-00-Project-Understanding.md   Project digest, 14 blueprint fixes, glossary
│   ├── PART-01-Environment-Setup.md       Org and tooling setup, with evidence
│   ├── PART-02..12-*.md                   One write-up per build phase, with findings
│   └── screenshots/                       Step-named screenshots for documentation
├── PROJECT-CHECKLIST.md      Master progress tracker across Parts 0-12
└── EquipCare 360 — Complete Step-by-Step Build Guide.pdf
```

## Progress

| Part | Subject | Status |
|---|---|---|
| 0 | Project understanding, build order, blueprint fixes | ✅ Complete |
| 1 | Environment and app setup | ✅ Complete |
| 2 | Data model — 12 custom objects, relationships, ERD | ✅ Complete |
| 3 | Validation rules, layouts, Dynamic Forms | ✅ Complete |
| 4 | Sample dataset and Data Loader | ✅ Complete |
| 5 | Flows and the Approval Process | ✅ Complete |
| 6 | Apex — triggers, services, batch jobs | ✅ Complete |
| 7 | Lightning Web Components | ✅ Complete |
| 8 | Multi-tier security model | ✅ Complete |
| 9 | Reports and the Executive Dashboard | ✅ Complete |
| 10 | Testing strategy — 78 tests, 96% coverage | ✅ Complete |
| 11 | Documentation, demo script, viva prep | ✅ Complete |
| 12 | Schedule, troubleshooting, final checklist | ✅ Complete |

**Submission document:** [docs/PROJECT-DOCUMENTATION.md](docs/PROJECT-DOCUMENTATION.md) — the
assessed write-up against the CRM Project Documentation Guidelines, all nine epics, 75
screenshots, and a gap register of what the org does not contain.

See [PROJECT-CHECKLIST.md](PROJECT-CHECKLIST.md) for the detailed checkpoint items, and
[docs/DEMO-RUNSHEET.md](docs/DEMO-RUNSHEET.md) to rehearse or give the demo — it has the
one-command reset, the timed scenes and what to do when something fails live.

## The architecture in four layers

Built bottom-up, because each layer needs the one below it:

1. **Data** — objects, fields, relationships. The memory of the system.
2. **Logic** — Flows, Approval Process, Apex. Reacts when data changes.
3. **Interface** — Lightning app, record pages, LWCs. What users see and click.
4. **Control and insight** — security, reports, dashboards, tests.

## Getting set up

Requires [Git](https://git-scm.com), [Node.js LTS](https://nodejs.org), [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli), [VS Code](https://code.visualstudio.com) with the Salesforce Extension Pack, and **Java JDK 17 or 21** (needed by the Apex language server from Part 6).

Authorise an org and set it as the default:

```powershell
sf org login web --alias equipcare --set-default
```

Confirm it is connected:

```powershell
sf org list
```

## The two commands used constantly

Pull something built in Setup down into this project:

```powershell
sf project retrieve start --metadata CustomObject:Installed_Machine__c
```

Push code up to the org:

```powershell
sf project deploy start --source-dir force-app
```

## Conventions

- **API names are typed exactly**, e.g. `Installed_Machine__c`. Apex, Flows and LWCs refer to them by API name, never by label.
- **Commit after every phase**, so a broken deployment can be rolled back.
- **Write each Apex test the same day as its class** — deferring tests is the usual reason the 90% coverage target is missed.
- **Stop at every Checkpoint** in the build guide and verify before moving on.

## Further reading

- [Salesforce Extensions Documentation](https://developer.salesforce.com/tools/vscode/)
- [Salesforce CLI Command Reference](https://developer.salesforce.com/docs/atlas.en-us.sfdx_cli_reference.meta/sfdx_cli_reference/cli_reference.htm)
- [Salesforce DX Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/sfdx_dev_intro.htm)
