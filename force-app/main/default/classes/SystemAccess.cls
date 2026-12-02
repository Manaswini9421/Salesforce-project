/**
 * WHY WITHOUT SHARING: calculated values (health records, quality flags, preventive cases)
 * must be written even when the user whose action caused them (for example a Service
 * Engineer who logs a reading) has no edit access to those records. Each method here is
 * narrow, takes ids or records prepared by a with-sharing caller, and never returns data
 * to the UI.
 */
public without sharing class SystemAccess {

    public static void insertRecords(List<SObject> records) {
        if (records != null && !records.isEmpty()) { insert records; }
    }

    public static void updateRecords(List<SObject> records) {
        if (records != null && !records.isEmpty()) { update records; }
    }

    // Which machines already have an open Case of this type (stops duplicate Cases).
    public static Set<Id> machinesWithOpenCase(Set<Id> machineIds, String caseType) {
        Set<Id> result = new Set<Id>();
        for (Case c : [SELECT Installed_Machine__c FROM Case
                       WHERE Installed_Machine__c IN :machineIds
                         AND Type = :caseType AND IsClosed = false]) {
            result.add(c.Installed_Machine__c);
        }
        return result;
    }

    // Existing health record per machine (there is one current record per machine).
    public static Map<Id, Machine_Health__c> healthByMachine(Set<Id> machineIds) {
        Map<Id, Machine_Health__c> result = new Map<Id, Machine_Health__c>();
        for (Machine_Health__c h : [SELECT Id, Installed_Machine__c FROM Machine_Health__c
                                    WHERE Installed_Machine__c IN :machineIds]) {
            result.put(h.Installed_Machine__c, h);
        }
        return result;
    }
}
