# EquipCare 360 — Apex class diagram

The ERD in [`ERD-EquipCare360.md`](ERD-EquipCare360.md) shows the data. This shows the code:
which classes exist, which call which, and where the two rules the build follows are visible —
**one trigger per object**, and **no business logic inside a trigger**.

```mermaid
classDiagram
    direction TB

    class TriggerHandler {
        <<abstract>>
        -Set~String~ bypassed$
        -Map~String,Set~Id~~ processed$
        +run()
        +bypass(String)$
        +clearBypass(String)$
        +isBypassed(String) Boolean$
        -notYetProcessed(...) Boolean
        #beforeInsert(List)
        #beforeUpdate(List, Map)
        #afterInsert(List)
        #afterUpdate(List, Map)
    }

    class CaseTriggerHandler {
        #beforeInsert(List)
        #afterInsert(List)
        #afterUpdate(List, Map)
    }
    class MachineReadingTriggerHandler {
        #afterInsert(List)
    }
    class ServicePartUsageTriggerHandler {
        #afterInsert(List)
    }

    TriggerHandler <|-- CaseTriggerHandler
    TriggerHandler <|-- MachineReadingTriggerHandler
    TriggerHandler <|-- ServicePartUsageTriggerHandler

    class CaseTrigger {
        <<trigger>>
    }
    class MachineReadingTrigger {
        <<trigger>>
    }
    class ServicePartUsageTrigger {
        <<trigger>>
    }

    CaseTrigger ..> CaseTriggerHandler : new().run()
    MachineReadingTrigger ..> MachineReadingTriggerHandler : new().run()
    ServicePartUsageTrigger ..> ServicePartUsageTriggerHandler : new().run()

    class MachineFailureService {
        +evaluate(Set~Id~)$
    }
    class MachineHealthService {
        +score(List)$
        +raisePreventiveCases(...)$
    }
    class InventoryService {
        +applyUsage(List)$
    }
    class AMCPricingService {
        +price(List~Id~)$
    }
    class MaintenanceService {
        +refreshPlans(...)$
    }
    class EngineerAssignmentService {
        +rank(Id)$
        +assign(Id, Id)$
    }

    CaseTriggerHandler ..> MachineFailureService
    CaseTriggerHandler ..> CaseRecordTypes
    MachineReadingTriggerHandler ..> MachineHealthService
    ServicePartUsageTriggerHandler ..> InventoryService

    class CaseRecordTypes {
        +BREAKDOWN$ String
        +PREVENTIVE_MAINTENANCE$ String
        +QUALITY_REVIEW$ String
        +idFor(String) Id$
    }
    class MachineThresholdProvider {
        +forType(String)$
    }
    class SystemAccess {
        <<without sharing>>
        +insertRecords(List)$
        +updateRecords(List)$
    }

    MachineHealthService ..> MachineThresholdProvider
    MachineHealthService ..> SystemAccess
    MachineFailureService ..> SystemAccess

    class MaintenanceBatch {
        <<Batchable>>
        +start(Context)
        +execute(Context, List)
        +finish(Context)
    }
    class MaintenanceScheduler {
        <<Schedulable>>
        +execute(Context)
    }

    MaintenanceScheduler ..> MaintenanceBatch : Database.executeBatch
    MaintenanceBatch ..> MachineHealthService
    MaintenanceBatch ..> MachineFailureService
    MaintenanceBatch ..> MaintenanceService
    MaintenanceBatch ..> AMCPricingService

    class MachineHealthController {
        <<AuraEnabled>>
    }
    class MachineTimelineController {
        <<AuraEnabled>>
    }
    class EngineerAssignmentController {
        <<AuraEnabled>>
    }
    class SparePartsController {
        <<AuraEnabled>>
    }
    class MachineLookupController {
        <<AuraEnabled>>
    }

    MachineHealthController ..> MachineHealthService
    EngineerAssignmentController ..> EngineerAssignmentService
    SparePartsController ..> InventoryService
```

## How to read it

**The three triggers do nothing.** Each is one line — `new XTriggerHandler().run()`. All the
dispatch lives in `TriggerHandler`, written once. That is the *one trigger per object* rule:
Salesforce gives no guarantee about the order two triggers on the same object run in, so
having one means never needing that guarantee.

**Handlers decide, services do.** A handler's job is to work out *which* records are
interesting and hand them on. `CaseTriggerHandler.afterInsert` collects the machine ids of new
breakdowns and passes the set to `MachineFailureService.evaluate()`. The service does not know
it was called from a trigger, which is why `MaintenanceBatch` can call the same method nightly
without duplicating a line of it.

**`SystemAccess` is the deliberate exception.** Every other class is `with sharing`. This one
is `without sharing`, and it exists so that the two places that genuinely need to write a
record the running user cannot see — raising a preventive case against a machine an engineer
is not allowed to read — do so in one small, obvious, auditable class rather than by marking a
service `without sharing` and forgetting why.

**The batch is the same logic on a timer.** `MaintenanceScheduler` is a thin `Schedulable`
that starts `MaintenanceBatch`; the batch calls the same four services the UI does. Nothing in
the nightly run is a second implementation of anything.

**Controllers are a thin edge.** Each `@AuraEnabled` controller exists so an LWC has something
to call. They hold no rules — they marshal arguments and return wrappers — which is why they
sit at the bottom of the diagram with arrows pointing up into the services.
