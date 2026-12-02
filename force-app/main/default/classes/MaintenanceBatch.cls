/**
 * Why Batch Apex: a batch processes records in chunks of 200, each chunk in its own
 * transaction with fresh governor limits. A plain nightly loop over thousands of machines
 * would hit the limits.
 */
public with sharing class MaintenanceBatch implements Database.Batchable<SObject> {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([SELECT Id FROM Installed_Machine__c]);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        Set<Id> machineIds = new Map<Id, SObject>(scope).keySet();
        MachineHealthService.assessLatestForMachines(machineIds);
        MachineFailureService.evaluate(machineIds);
        MaintenanceService.refreshMachineFinancials(machineIds);
        MaintenanceService.flagOverduePlans(machineIds);
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('EquipCare nightly maintenance batch finished: ' + bc.getJobId());
    }
}
