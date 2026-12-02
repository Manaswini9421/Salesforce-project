public with sharing class ServicePartUsageTriggerHandler extends TriggerHandler {
    protected override void beforeInsert(List<SObject> newList) {
        InventoryService.validateStock((List<Service_Part_Usage__c>) newList);
    }
}
