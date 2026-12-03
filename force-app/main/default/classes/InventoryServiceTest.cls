/**
 * InventoryService and ServicePartUsageTriggerHandler. The bulk-safety case is the point:
 * two lines that each fit but together exceed stock must both be blocked.
 */
@IsTest
private class InventoryServiceTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('CNC Machine');
        List<Installed_Machine__c> machines = TestDataFactory.createMachines(1, a.Id, model.Id);
        TestDataFactory.createVisit(machines[0].Id, UserInfo.getUserId(), 'Scheduled');
        TestDataFactory.createPart('TP-001', 20, 5, 1200);
    }

    @IsTest
    static void usageWithinStockIsAllowed() {
        Service_Visit__c v = [SELECT Id FROM Service_Visit__c LIMIT 1];
        Spare_Part__c p = [SELECT Id FROM Spare_Part__c LIMIT 1];

        Test.startTest();
        insert new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id,
                                         Quantity_Used__c = 5);
        Test.stopTest();

        Assert.areEqual(1, [SELECT COUNT() FROM Service_Part_Usage__c], 'The usage line should save');
    }

    @IsTest
    static void usageBeyondStockIsBlocked() {
        Service_Visit__c v = [SELECT Id FROM Service_Visit__c LIMIT 1];
        Spare_Part__c p = [SELECT Id FROM Spare_Part__c LIMIT 1];

        Test.startTest();
        String message = '';
        try {
            insert new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id,
                                             Quantity_Used__c = 999);
            Assert.fail('Drawing more than the shelf holds must be refused');
        } catch (DmlException e) {
            message = e.getDmlMessage(0);
        }
        Test.stopTest();

        Assert.isTrue(message.contains('Not enough stock'),
                      'The message should say what went wrong, got: ' + message);
        Assert.isTrue(message.contains('Inventory Manager'),
                      'and should say who can fix it');
    }

    @IsTest
    static void twoLinesThatFitApartButNotTogetherAreBlocked() {
        Service_Visit__c v = [SELECT Id FROM Service_Visit__c LIMIT 1];
        Spare_Part__c p = [SELECT Id FROM Spare_Part__c LIMIT 1];

        Test.startTest();
        Boolean blocked = false;
        try {
            // 15 and 10 are each under the 20 in stock; together they are 25.
            insert new List<Service_Part_Usage__c>{
                new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id, Quantity_Used__c = 15),
                new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id, Quantity_Used__c = 10)
            };
        } catch (DmlException e) {
            blocked = true;
        }
        Test.stopTest();

        Assert.isTrue(blocked,
            'The check totals the request per part across the whole save; a per-record check would let this through');
        Assert.areEqual(0, [SELECT COUNT() FROM Service_Part_Usage__c], 'Nothing should have saved');
    }

    @IsTest
    static void restockWritesAnInTransaction() {
        Spare_Part__c p = [SELECT Id FROM Spare_Part__c LIMIT 1];

        Test.startTest();
        InventoryService.restock(p.Id, 25);
        Test.stopTest();

        List<Inventory_Transaction__c> txns = [SELECT Quantity__c, Transaction_Type__c
                                               FROM Inventory_Transaction__c WHERE Spare_Part__c = :p.Id];
        Assert.areEqual(1, txns.size(), 'Restocking writes one ledger row');
        Assert.areEqual('In', txns[0].Transaction_Type__c, 'and it is an In movement');
        Assert.areEqual(25, txns[0].Quantity__c, 'for the quantity asked for');
    }

    @IsTest
    static void restockRefusesANonsenseQuantity() {
        Spare_Part__c p = [SELECT Id FROM Spare_Part__c LIMIT 1];

        Test.startTest();
        for (Integer qty : new List<Integer>{ 0, -5 }) {
            try {
                InventoryService.restock(p.Id, qty);
                Assert.fail('A quantity of ' + qty + ' should be refused');
            } catch (AuraHandledException e) {
                // expected
            }
        }
        try {
            InventoryService.restock(p.Id, null);
            Assert.fail('A null quantity should be refused');
        } catch (AuraHandledException e) {
            // expected
        }
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Inventory_Transaction__c], 'No ledger row for a refused restock');
    }

    @IsTest
    static void linesWithoutAPartOrQuantityAreSkipped() {
        Service_Visit__c v = [SELECT Id FROM Service_Visit__c LIMIT 1];
        Test.startTest();
        // validateStock should simply ignore rows it cannot judge rather than throwing.
        InventoryService.validateStock(new List<Service_Part_Usage__c>{
            new Service_Part_Usage__c(Service_Visit__c = v.Id)
        });
        Test.stopTest();
        Assert.areEqual(0, [SELECT COUNT() FROM Service_Part_Usage__c], 'Nothing inserted, nothing thrown');
    }

    @IsTest
    static void twoHundredUsageRowsAcrossTwoHundredParts() {
        Service_Visit__c v = [SELECT Id FROM Service_Visit__c LIMIT 1];

        List<Spare_Part__c> parts = new List<Spare_Part__c>();
        for (Integer i = 0; i < 200; i++) {
            parts.add(new Spare_Part__c(Name = 'Bulk Part ' + i, Part_Code__c = 'BP-' + i,
                                        Available_Quantity__c = 50, Reorder_Level__c = 5,
                                        Unit_Cost__c = 100));
        }
        insert parts;

        List<Service_Part_Usage__c> usages = new List<Service_Part_Usage__c>();
        for (Spare_Part__c p : parts) {
            usages.add(new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id,
                                                 Quantity_Used__c = 1));
        }

        Test.startTest();
        insert usages;
        Test.stopTest();

        Assert.areEqual(200, [SELECT COUNT() FROM Service_Part_Usage__c],
                        'The stock check must query once for the batch, not once per row');
    }
}
