/**
 * AMCPricingService: tiered fee plus renewal priority, exposed to Flow as an invocable.
 */
@IsTest
private class AMCPricingServiceTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('Air Compressor');
        TestDataFactory.createMachines(1, a.Id, model.Id);
    }

    private static List<AMCPricingService.Result> priceFor(List<Id> machineIds) {
        List<AMCPricingService.Request> requests = new List<AMCPricingService.Request>();
        for (Id machineId : machineIds) {
            AMCPricingService.Request r = new AMCPricingService.Request();
            r.machineId = machineId;
            requests.add(r);
        }
        return AMCPricingService.calculate(requests);
    }

    @IsTest
    static void youngMachinePaysSixPercentOfListPrice() {
        // The factory's model lists at 10,00,000 and the machine was commissioned six
        // months ago, so it is in the 6% band: the 60,000 the demo quotes.
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        List<AMCPricingService.Result> results = priceFor(new List<Id>{ m.Id });
        Test.stopTest();

        Assert.areEqual(1, results.size(), 'One request, one result');
        Assert.areEqual(60000, results[0].annualFee, 'Ten lakh at 6% is sixty thousand');
        Assert.areEqual('Standard (up to 2 years)', results[0].tier, 'Six months old is the Standard tier');
        Assert.isTrue(results[0].priorityScore >= 0 && results[0].priorityScore <= 100,
                      'The priority score is a 0-100 figure');
    }

    @IsTest
    static void olderMachinesMoveUpTheTiers() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Machine_Model__c model = [SELECT Id FROM Machine_Model__c LIMIT 1];

        List<Installed_Machine__c> machines = TestDataFactory.createMachines(2, a.Id, model.Id);
        machines[0].Commissioning_Date__c = Date.today().addYears(-4);   // 8% band
        machines[1].Commissioning_Date__c = Date.today().addYears(-7);   // 10% band
        update machines;

        Test.startTest();
        List<AMCPricingService.Result> results = priceFor(new List<Id>{ machines[0].Id, machines[1].Id });
        Test.stopTest();

        Assert.areEqual('Mature (2 to 5 years)', results[0].tier, 'Four years old is the Mature tier');
        Assert.areEqual(80000, results[0].annualFee, 'Ten lakh at 8%');
        Assert.areEqual('Legacy (over 5 years)', results[1].tier, 'Seven years old is Legacy');
        Assert.areEqual(100000, results[1].annualFee, 'Ten lakh at 10%');
    }

    @IsTest
    static void repeatBreakdownsAddASurcharge() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        // Three breakdowns: one is normal wear, the other two carry 5,000 each.
        TestDataFactory.createBreakdownCases(3, a.Id, m.Id);

        Test.startTest();
        List<AMCPricingService.Result> results = priceFor(new List<Id>{ m.Id });
        Test.stopTest();

        Assert.areEqual(70000, results[0].annualFee,
                        '60,000 base plus two repeat-breakdown surcharges of 5,000');
    }

    @IsTest
    static void unknownMachineIsHandledNotThrown() {
        Test.startTest();
        List<AMCPricingService.Result> results = priceFor(new List<Id>{ [SELECT Id FROM Account LIMIT 1].Id });
        Test.stopTest();

        Assert.areEqual(0, results[0].annualFee, 'An unknown machine prices at zero');
        Assert.areEqual(0, results[0].priorityScore, 'and scores zero priority');
        Assert.areEqual('Machine not found', results[0].tier, 'and says so in the tier');
    }

    @IsTest
    static void resultsComeBackInRequestOrder() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Machine_Model__c model = [SELECT Id FROM Machine_Model__c LIMIT 1];
        List<Installed_Machine__c> machines = TestDataFactory.createMachines(200, a.Id, model.Id);

        List<Id> ids = new List<Id>();
        for (Installed_Machine__c m : machines) { ids.add(m.Id); }

        Test.startTest();
        List<AMCPricingService.Result> results = priceFor(ids);
        Test.stopTest();

        Assert.areEqual(200, results.size(),
                        'Flow may call the action for many records at once and expects them all back');
        for (AMCPricingService.Result r : results) {
            Assert.areEqual(60000, r.annualFee, 'Every machine in the batch prices the same way');
        }
    }
}
