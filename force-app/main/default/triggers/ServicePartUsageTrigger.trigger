trigger ServicePartUsageTrigger on Service_Part_Usage__c (before insert) {
    new ServicePartUsageTriggerHandler().run();
}
