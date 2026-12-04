# Part 10 — Apex Testing

**Goal (guide):** prove the automation with real Apex tests, reach above 90% coverage and
show that the logic holds in bulk. Evaluation metric **9**.

Source: `force-app/main/default/classes/*Test.cls`, `TestDataFactory.cls`

**Result: 78 tests, 100% pass, 96% org-wide coverage.**

> **Added 4 December 2026.** `SecurityModelTest.cls` brought the suite to **83 test runs**
> (four new assertions plus its `@TestSetup` method), still 100% pass and still 96% coverage —
> it asserts permissions under `System.runAs` rather than exercising Apex, so it covers no new
> lines. Transcript: [`test-runs/2026-12-04-RunLocalTests.txt`](test-runs/2026-12-04-RunLocalTests.txt).
> What it pins down, and the two defects writing it exposed, are in F.1 of the
> [project documentation](PROJECT-DOCUMENTATION.md).

```
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 30
```

---

## Step 10.1 — One factory for every test ✅

`TestDataFactory` builds accounts, models, machines, readings, breakdown cases, AMC
contracts, spare parts, visits, maintenance plans and engineer skills. A required field
changes in one place instead of a dozen.

Two things in it differ from the guide's version, both forced by this org:

| The guide | Here | Why |
|---|---|---|
| abnormal reading `500 °C / 50 mm/s` | `250 / 50` | `Machine_Reading__c :: Reading_In_Valid_Range` caps temperature at 300 and vibration at 100. The guide's 500 would be rejected by the org before the trigger ever saw it. |
| factory sets `Machine_Type__c` and `Region__c` | model and account decide them | Both are **formula** fields on `Installed_Machine__c`. They cannot be written, so `createMachines` takes a model id and the type follows from it. |

`createUser` wraps its DML in `System.runAs(current user)`. User DML and ordinary DML
cannot share a transaction, and this is the standard way out of `MIXED_DML_OPERATION`.

## Step 10.2 — Twelve test classes ✅

| Class | Tests | What it pins down |
|---|---|---|
| `MachineThresholdProviderTest` | 3 | Custom Metadata read without SOQL; unknown type returns null |
| `MachineHealthServiceTest` | 6 | Scoring, status, the duplicate-case guard, 200 machines in one insert |
| `MachineFailureServiceTest` | 7 | Three breakdowns flag the machine and open exactly one review |
| `AMCPricingServiceTest` | 5 | The three fee tiers, the repeat-breakdown surcharge, Flow bulk input |
| `InventoryServiceTest` | 7 | Stock validation, restock, and the two-line bulk trap |
| `EngineerAssignmentServiceTest` | 9 | The weighted ranking, stored allocations, one-click assign |
| `MaintenanceServiceTest` | 6 | Parts cost, AMC revenue, overdue plans, the nightly batch and its schedule |
| `TriggerHandlerTest` | 1 | A handler that overrides nothing pays for nothing |
| `MachineTimelineControllerTest` | 3 | Five sources merged, newest first |
| `MachineHealthControllerTest` | 5 | The snapshot behind the ring and the demo simulator |
| `EngineerAssignmentControllerTest` | 5 | The queue list and the two buttons |
| `SparePartsControllerTest` | 4 | The inventory list and the restock button |
| `MachineLookupControllerTest` | 4 | Scanned codes, case and spacing, the two refusals |

Three tests carry 200 records through the triggers — readings, cases and part usages — so
the "bulk safe" claim in Part 6 is tested rather than asserted.

The one that earns its place most is
`InventoryServiceTest.twoLinesThatFitApartButNotTogetherAreBlocked`: 15 and 10 units are
each under the 20 in stock, together they are 25. A per-record stock check passes this and
oversells the shelf. The batch-total check blocks it.

## Step 10.3 — Coverage ✅

| | |
|---|---|
| Tests run | **78** |
| Pass rate | **100%** |
| Org-wide coverage | **96%** |

Eighteen of the twenty-two classes and triggers are at 100%. Two sit below 90% and stay
there on purpose:

- **`TriggerHandler` 76%.** The four uncovered lines are the dispatch for *before update*,
  *before delete*, *after delete* and *after undelete*. No trigger in the project uses
  those contexts, so there is no honest way to reach them. The defaults themselves are
  covered by `TriggerHandlerTest`.
- **`SparePartsController` 86%.** The two uncovered lines are the `catch` around the parts
  query, which only fires if the SOQL itself fails.

### Evidence

The suite was re-run against the live org on 03-Dec-2026 and the full transcript is kept at
[docs/test-runs/2026-12-03-RunLocalTests.txt](test-runs/2026-12-03-RunLocalTests.txt) —
run id `707g700001GOx3d`, 78 tests, 100% pass, 96% org-wide coverage, 42.9 seconds.

`docs/screenshots/part10/10.1-org-code-coverage-96-percent.jpg` is Setup → Apex Classes
showing the org's own verdict: *"Your overall code coverage is currently 96%. To deploy
code to production, you must have at least 75%."* Lightning Setup no longer puts a
per-class coverage column in that list — the per-class figures come from the CLI
transcript above, which is why it is committed rather than screenshotted.

---

## Findings

1. **`Trigger.isBefore` is `null` outside a trigger, not `false`.** Calling
   `TriggerHandler.run()` from a test throws a null pointer on its first line. The method
   is only ever reached from a trigger, so the test was removed and a comment left in its
   place rather than padding the class with a `Trigger.isExecuting` guard that production
   does not need.

2. **A validation rule shaped a test.** `Breakdown_Needs_Machine` refuses a Breakdown case
   with no machine, so the "a case with no machine cannot be ranked" test uses
   `Type = 'Mechanical'` instead. The rule from Part 3 is doing its job.

3. **The queue routing from Part 5 shows up in the tests.** A new breakdown case is already
   sitting in the *Unassigned Service Cases* queue by the time the test looks at it — the
   Flow ran during `@TestSetup`. `theQueueListShowsWhatIsWaitingAndDropsWhatIsOwned` now
   asserts the real behaviour: the case is on the board until an engineer owns it.

4. **No user records are created.** This Developer Edition org has four Salesforce licences
   and three are taken. The assignment tests rank the running user and borrow an existing
   deactivated user from the org for the inactive-owner guard, so the suite never competes
   for a licence.

5. **Every machine type has a threshold.** `Machine_Types` is a restricted global value set
   of exactly the five types that have a `Machine_Threshold__mdt` row, so
   `simulateReading`'s "no threshold configured" branch cannot be reached through a real
   machine. The reachable failure there is a bad record id, which is what the test uses.

6. **The health score is pure arithmetic, so it can be checked by hand.**
   `scoreIsPureArithmeticAndCanBeCheckedByHand` asserts that 58.9 °C and 3.19 mm/s on an
   Air Compressor still score 78 — the worked example from the guide — by calling
   `MachineHealthService.score` directly with no DML at all.
