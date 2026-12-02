// Step 7.10 - what the Restock button calls. It only writes an "In" Inventory Transaction;
// Flow 4 from Part 5 adds it to the part, so there is still one rule for stock.
Spare_Part__c p = [SELECT Id, Part_Code__c, Name, Available_Quantity__c, Reorder_Level__c
                   FROM Spare_Part__c WHERE Part_Code__c = 'SP-014'];
System.debug('Before: ' + p.Part_Code__c + ' ' + p.Name + ' stock ' + p.Available_Quantity__c
             + ' reorder ' + p.Reorder_Level__c);

SparePartsController.restockPart(p.Id, 20);

Spare_Part__c after = [SELECT Available_Quantity__c, Low_Stock__c FROM Spare_Part__c WHERE Id = :p.Id];
System.debug('After: stock ' + after.Available_Quantity__c + ', low stock flag ' + after.Low_Stock__c);
System.debug('Low stock parts now: ' + [SELECT COUNT() FROM Spare_Part__c WHERE Low_Stock__c = true]);
for (Inventory_Transaction__c t : [SELECT Name, Transaction_Type__c, Quantity__c, Transaction_Date__c
                                   FROM Inventory_Transaction__c WHERE Spare_Part__c = :p.Id
                                   ORDER BY CreatedDate DESC LIMIT 1]) {
    System.debug('Transaction ' + t.Name + ' ' + t.Transaction_Type__c + ' ' + t.Quantity__c + ' on ' + t.Transaction_Date__c);
}
