public with sharing class MachineReadingTriggerHandler extends TriggerHandler {
    protected override void afterInsert(List<SObject> newList) {
        MachineHealthService.assessReadings((List<Machine_Reading__c>) newList);
    }
}
