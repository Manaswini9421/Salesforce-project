trigger MachineReadingTrigger on Machine_Reading__c (after insert) {
    new MachineReadingTriggerHandler().run();
}
