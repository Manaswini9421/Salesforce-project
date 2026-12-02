/**
 * Controller for the machineScanner component. Resolves a machine code - typed or scanned
 * from a QR label - to a record id. The input is upper-cased so "eq-1001" also works.
 */
public with sharing class MachineLookupController {

    @AuraEnabled
    public static Id findByCode(String machineCode) {
        if (String.isBlank(machineCode)) {
            throw new AuraHandledException('Enter or scan a machine code.');
        }
        String code = machineCode.trim().toUpperCase();
        List<Installed_Machine__c> rows = [SELECT Id FROM Installed_Machine__c
                                           WHERE Machine_Code__c = :code WITH USER_MODE LIMIT 1];
        if (rows.isEmpty()) {
            throw new AuraHandledException('No machine found with code ' + code + '.');
        }
        return rows[0].Id;
    }
}
