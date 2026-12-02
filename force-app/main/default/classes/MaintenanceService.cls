/**
 * Nightly recalculation that roll-up summary fields cannot do:
 * parts cost and AMC revenue per machine, and the overdue flag on maintenance plans.
 */
public with sharing class MaintenanceService {

    // Parts cost and AMC revenue per machine (roll-ups cannot do these two).
    public static void refreshMachineFinancials(Set<Id> machineIds) {
        Map<Id, Decimal> partsCost = new Map<Id, Decimal>();
        for (AggregateResult ar : [SELECT Installed_Machine__c m, SUM(Parts_Cost__c) s
                                   FROM Service_Visit__c
                                   WHERE Installed_Machine__c IN :machineIds
                                   GROUP BY Installed_Machine__c]) {
            partsCost.put((Id) ar.get('m'), (Decimal) ar.get('s'));
        }

        Map<Id, Decimal> amcRevenue = new Map<Id, Decimal>();
        for (AggregateResult ar : [SELECT Installed_Machine__c m, SUM(Annual_Fee__c) s
                                   FROM AMC_Contract__c
                                   WHERE Installed_Machine__c IN :machineIds
                                     AND Status__c IN ('Active', 'Renewed', 'Expired')
                                   GROUP BY Installed_Machine__c]) {
            amcRevenue.put((Id) ar.get('m'), (Decimal) ar.get('s'));
        }

        List<Installed_Machine__c> updates = new List<Installed_Machine__c>();
        for (Id machineId : machineIds) {
            updates.add(new Installed_Machine__c(
                Id = machineId,
                Total_Parts_Cost__c = partsCost.containsKey(machineId) ? partsCost.get(machineId) : 0,
                Total_AMC_Revenue__c = amcRevenue.containsKey(machineId) ? amcRevenue.get(machineId) : 0));
        }
        SystemAccess.updateRecords(updates);
    }

    // Flag active plans whose next service date has passed; clear the flag when it no longer applies.
    public static void flagOverduePlans(Set<Id> machineIds) {
        List<Maintenance_Plan__c> changed = new List<Maintenance_Plan__c>();
        for (Maintenance_Plan__c p : [SELECT Id, Overdue__c, Next_Service_Date__c, Active__c
                                      FROM Maintenance_Plan__c
                                      WHERE Installed_Machine__c IN :machineIds]) {
            Boolean overdue = p.Active__c && p.Next_Service_Date__c != null
                              && p.Next_Service_Date__c < Date.today();
            if (p.Overdue__c != overdue) {
                p.Overdue__c = overdue;
                changed.add(p);
            }
        }
        SystemAccess.updateRecords(changed);
    }
}
