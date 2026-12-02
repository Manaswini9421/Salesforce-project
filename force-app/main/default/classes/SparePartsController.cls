/**
 * Controller for the sparePartsInventory component.
 * Uses Security.stripInaccessible so a user without access to a field simply does not see
 * it, instead of the whole screen throwing. Restocking only inserts an "In" transaction;
 * the stock Flow from Part 5 adds it to the part, so there is still one rule for stock.
 */
public with sharing class SparePartsController {

    @AuraEnabled(cacheable=true)
    public static List<Spare_Part__c> getParts() {
        try {
            List<Spare_Part__c> parts = [SELECT Id, Name, Part_Code__c, Available_Quantity__c,
                                                Reorder_Level__c, Unit_Cost__c
                                         FROM Spare_Part__c ORDER BY Name LIMIT 200];
            SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, parts);
            return (List<Spare_Part__c>) decision.getRecords();
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void restockPart(Id partId, Integer quantity) {
        try {
            InventoryService.restock(partId, quantity);
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}
