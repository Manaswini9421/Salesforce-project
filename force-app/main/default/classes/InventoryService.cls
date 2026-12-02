/**
 * Stock validation and restock.
 *
 * Why a before insert trigger: addError on the record blocks the save and shows the
 * message on the Service Visit screen. The Restock Task is created by Flow 4 as soon as
 * stock first reaches the reorder level, which is before it can reach zero. (A Task
 * created inside a transaction that is then rolled back would disappear, so it is not
 * created here.)
 */
public with sharing class InventoryService {

    // before insert on Service_Part_Usage__c
    public static void validateStock(List<Service_Part_Usage__c> usages) {
        // Total requested per part across the whole batch (bulk safe).
        Map<Id, Decimal> requested = new Map<Id, Decimal>();
        for (Service_Part_Usage__c u : usages) {
            if (u.Spare_Part__c == null || u.Quantity_Used__c == null) { continue; }
            Decimal soFar = requested.containsKey(u.Spare_Part__c) ? requested.get(u.Spare_Part__c) : 0;
            requested.put(u.Spare_Part__c, soFar + u.Quantity_Used__c);
        }
        if (requested.isEmpty()) { return; }

        Map<Id, Spare_Part__c> parts = new Map<Id, Spare_Part__c>([
            SELECT Id, Name, Available_Quantity__c FROM Spare_Part__c
            WHERE Id IN :requested.keySet() WITH USER_MODE]);

        for (Service_Part_Usage__c u : usages) {
            Spare_Part__c p = parts.get(u.Spare_Part__c);
            if (p == null) { continue; }
            Decimal available = (p.Available_Quantity__c == null) ? 0 : p.Available_Quantity__c;
            if (requested.get(p.Id) > available) {
                u.addError('Not enough stock for ' + p.Name + ': requested ' + requested.get(p.Id)
                           + ', available ' + available + '. Ask the Inventory Manager to restock.');
            }
        }
    }

    // Used by the sparePartsInventory component: a restock is just an "In" transaction;
    // the stock Flow adds it to the part.
    public static void restock(Id partId, Integer quantity) {
        if (quantity == null || quantity <= 0) {
            throw new AuraHandledException('Quantity must be greater than zero.');
        }
        insert as user new Inventory_Transaction__c(
            Spare_Part__c = partId, Quantity__c = quantity,
            Transaction_Type__c = 'In', Transaction_Date__c = Date.today());
    }
}
