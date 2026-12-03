/**
 * SparePartsController: the inventory list and the restock button behind it.
 */
@IsTest
private class SparePartsControllerTest {

    @TestSetup
    static void setup() {
        TestDataFactory.createPart('SP-001', 40, 10, 1500);
        TestDataFactory.createPart('SP-002', 3, 10, 800);
    }

    @IsTest
    static void thePartsListComesBackSortedAndReadable() {
        Test.startTest();
        List<Spare_Part__c> parts = SparePartsController.getParts();
        Test.stopTest();

        Assert.areEqual(2, parts.size(), 'Both parts are listed');
        Assert.isTrue(parts[0].Name <= parts[1].Name, 'The list is sorted by name');
        Assert.isNotNull(parts[0].Available_Quantity__c,
                         'The quantity survives the field-level security strip');
        Assert.isNotNull(parts[0].Reorder_Level__c,
                         'and so does the reorder level the component colours the row by');
    }

    @IsTest
    static void restockingAddsStockAndWritesTheLedger() {
        Spare_Part__c low = [SELECT Id, Available_Quantity__c FROM Spare_Part__c
                             WHERE Part_Code__c = 'SP-002'];

        Test.startTest();
        SparePartsController.restockPart(low.Id, 50);
        Test.stopTest();

        Assert.areEqual(1, [SELECT COUNT() FROM Inventory_Transaction__c WHERE Spare_Part__c = :low.Id],
                        'One In movement is recorded');
        Assert.areEqual(53, [SELECT Available_Quantity__c FROM Spare_Part__c
                             WHERE Id = :low.Id].Available_Quantity__c,
                        'and the shelf count goes up by what was ordered');
    }

    @IsTest
    static void aBadQuantityIsRefusedWithAMessage() {
        Spare_Part__c p = [SELECT Id FROM Spare_Part__c LIMIT 1];

        Test.startTest();
        try {
            SparePartsController.restockPart(p.Id, -10);
            Assert.fail('A negative restock makes no sense');
        } catch (AuraHandledException e) {
            // Shown as a toast on the component.
        }
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Inventory_Transaction__c], 'and nothing is written');
    }

    @IsTest
    static void aDatabaseFailureIsAlsoTurnedIntoAToast() {
        Test.startTest();
        try {
            // No part: the ledger row has a required master-detail parent missing, so the
            // insert fails. The controller must still hand the component a message.
            SparePartsController.restockPart(null, 10);
            Assert.fail('A restock with no part cannot be saved');
        } catch (AuraHandledException e) {
            // Shown as a toast rather than a raw DML error.
        }
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Inventory_Transaction__c], 'and nothing is written');
    }
}
