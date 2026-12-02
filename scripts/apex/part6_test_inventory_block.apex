// Step 6.13 extra - ServicePartUsageTrigger / InventoryService.validateStock.
// Everything happens inside a savepoint and is rolled back, so the Part 4 counts hold.
Savepoint sp = Database.setSavepoint();
try {
    Spare_Part__c p = [SELECT Id, Name, Part_Code__c, Available_Quantity__c FROM Spare_Part__c
                       WHERE Available_Quantity__c > 0 ORDER BY Available_Quantity__c ASC LIMIT 1];
    System.debug('Part ' + p.Part_Code__c + ' (' + p.Name + ') available ' + p.Available_Quantity__c);

    Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c WHERE Machine_Code__c = 'EQ-1001'];
    Service_Visit__c v = new Service_Visit__c(Installed_Machine__c = m.Id,
                                              Visit_Date__c = Datetime.now(),
                                              Visit_Status__c = 'Scheduled');
    insert v;

    // 1. Over-draw in a single line: must be blocked.
    try {
        insert new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id,
                                         Quantity_Used__c = p.Available_Quantity__c + 1);
        System.debug('FAIL: single over-draw was allowed');
    } catch (DmlException e) {
        System.debug('PASS single over-draw blocked: ' + e.getDmlMessage(0));
    }

    // 2. Two lines in one save that are fine apart but over stock together: must be blocked.
    //    This is the bulk-safety case a per-record check would miss.
    try {
        insert new List<Service_Part_Usage__c>{
            new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id, Quantity_Used__c = p.Available_Quantity__c),
            new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id, Quantity_Used__c = 1)
        };
        System.debug('FAIL: combined over-draw was allowed');
    } catch (DmlException e) {
        System.debug('PASS combined over-draw blocked: ' + e.getDmlMessage(0));
    }

    // 3. Within stock: must be allowed.
    try {
        insert new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id, Quantity_Used__c = 1);
        System.debug('PASS usage within stock allowed');
    } catch (DmlException e) {
        System.debug('FAIL: valid usage was blocked: ' + e.getDmlMessage(0));
    }
} finally {
    Database.rollback(sp);
    System.debug('Rolled back - nothing kept.');
}
