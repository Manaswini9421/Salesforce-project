public with sharing class CaseTriggerHandler extends TriggerHandler {

    protected override void afterInsert(List<SObject> newList) {
        Set<Id> machineIds = new Set<Id>();
        for (Case c : (List<Case>) newList) {
            if (c.Type == 'Breakdown' && c.Installed_Machine__c != null) {
                machineIds.add(c.Installed_Machine__c);
            }
        }
        MachineFailureService.evaluate(machineIds);
    }

    protected override void afterUpdate(List<SObject> newList, Map<Id, SObject> oldMap) {
        Set<Id> machineIds = new Set<Id>();
        for (Case c : (List<Case>) newList) {
            Case old = (Case) oldMap.get(c.Id);
            Boolean becameBreakdown = c.Type == 'Breakdown' && c.Installed_Machine__c != null
                && (old.Type != c.Type || old.Installed_Machine__c != c.Installed_Machine__c);
            if (becameBreakdown) { machineIds.add(c.Installed_Machine__c); }
        }
        MachineFailureService.evaluate(machineIds);
    }
}
