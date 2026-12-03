/**
 * MachineLookupController: turns a typed or scanned machine code into a record id.
 */
@IsTest
private class MachineLookupControllerTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('CNC Machine');
        TestDataFactory.createMachines(1, a.Id, model.Id);
    }

    @IsTest
    static void aKnownCodeResolvesToTheMachine() {
        Installed_Machine__c m = [SELECT Id, Machine_Code__c FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        Id found = MachineLookupController.findByCode(m.Machine_Code__c);
        Test.stopTest();

        Assert.areEqual(m.Id, found, 'The scanner should land on the machine it scanned');
    }

    @IsTest
    static void caseAndStraySpacesDoNotMatter() {
        Installed_Machine__c m = [SELECT Id, Machine_Code__c FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        Id found = MachineLookupController.findByCode('  ' + m.Machine_Code__c.toLowerCase() + ' ');
        Test.stopTest();

        Assert.areEqual(m.Id, found,
            'An engineer typing on a phone should not have to get the case exactly right');
    }

    @IsTest
    static void anEmptyBoxAsksForACode() {
        Test.startTest();
        for (String input : new List<String>{ null, '', '   ' }) {
            try {
                MachineLookupController.findByCode(input);
                Assert.fail('A blank code should be refused');
            } catch (AuraHandledException e) {
                // Shown as a toast.
            }
        }
        Test.stopTest();
    }

    @IsTest
    static void anUnknownCodeSaysSo() {
        Test.startTest();
        try {
            MachineLookupController.findByCode('EQ-NOPE');
            Assert.fail('There is no machine with that code');
        } catch (AuraHandledException e) {
            // Shown as a toast.
        }
        Test.stopTest();
    }
}
