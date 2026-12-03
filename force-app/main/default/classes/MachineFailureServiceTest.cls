/**
 * MachineFailureService and CaseTriggerHandler: three breakdowns inside the rolling
 * window flag the machine and open one Quality Review Case.
 */
@IsTest
private class MachineFailureServiceTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('CNC Machine');
        TestDataFactory.createMachines(1, a.Id, model.Id);
    }

    @IsTest
    static void thirdBreakdownFlagsTheMachine() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        TestDataFactory.createBreakdownCases(3, a.Id, m.Id);
        Test.stopTest();

        Assert.isTrue([SELECT Quality_Review_Flag__c FROM Installed_Machine__c
                       WHERE Id = :m.Id].Quality_Review_Flag__c,
                      'Three breakdowns inside the window must raise the flag');
        List<Case> reviews = [SELECT Id, Priority, Machine_Model__c, Description FROM Case
                              WHERE Type = 'Quality Review' AND Installed_Machine__c = :m.Id];
        Assert.areEqual(1, reviews.size(), 'Exactly one Quality Review Case');
        Assert.areEqual('High', reviews[0].Priority, 'A quality review is High priority');
        Assert.isNotNull(reviews[0].Machine_Model__c,
                         'The review must carry the model - that is how a batch defect becomes visible');
    }

    @IsTest
    static void twoBreakdownsDoNothing() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        TestDataFactory.createBreakdownCases(2, a.Id, m.Id);
        Test.stopTest();

        Assert.isFalse([SELECT Quality_Review_Flag__c FROM Installed_Machine__c
                        WHERE Id = :m.Id].Quality_Review_Flag__c,
                       'Two breakdowns are below the threshold');
        Assert.areEqual(0, [SELECT COUNT() FROM Case WHERE Type = 'Quality Review'],
                        'No review case below the threshold');
    }

    @IsTest
    static void fourthBreakdownDoesNotRaiseASecondReview() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        TestDataFactory.createBreakdownCases(3, a.Id, m.Id);

        Test.startTest();
        TestDataFactory.createBreakdownCases(1, a.Id, m.Id);
        Test.stopTest();

        Assert.areEqual(1, [SELECT COUNT() FROM Case
                            WHERE Type = 'Quality Review' AND Installed_Machine__c = :m.Id],
                        'The already-flagged guard must stop a second review case');
    }

    @IsTest
    static void nonBreakdownCasesAreIgnored() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        List<Case> cases = new List<Case>();
        for (Integer i = 0; i < 3; i++) {
            cases.add(new Case(Subject = 'Routine ' + i, Type = 'Preventive Maintenance',
                               Priority = 'Low', Origin = 'Web', Status = 'New',
                               AccountId = a.Id, Installed_Machine__c = m.Id));
        }
        insert cases;
        Test.stopTest();

        Assert.isFalse([SELECT Quality_Review_Flag__c FROM Installed_Machine__c
                        WHERE Id = :m.Id].Quality_Review_Flag__c,
                       'Only Breakdown cases count towards the failure rule');
    }

    @IsTest
    static void changingACaseToBreakdownIsCounted() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        TestDataFactory.createBreakdownCases(2, a.Id, m.Id);

        Case other = new Case(Subject = 'Started as mechanical', Type = 'Mechanical',
                              Priority = 'Medium', Origin = 'Phone', Status = 'New',
                              AccountId = a.Id, Installed_Machine__c = m.Id);
        insert other;

        Test.startTest();
        other.Type = 'Breakdown';
        update other;                      // exercises the afterUpdate path
        Test.stopTest();

        Assert.isTrue([SELECT Quality_Review_Flag__c FROM Installed_Machine__c
                       WHERE Id = :m.Id].Quality_Review_Flag__c,
                      'A case re-typed to Breakdown is the third and should flag the machine');
    }

    @IsTest
    static void emptyInputIsHandled() {
        Test.startTest();
        MachineFailureService.evaluate(null);
        MachineFailureService.evaluate(new Set<Id>());
        Test.stopTest();
        Assert.areEqual(0, [SELECT COUNT() FROM Case WHERE Type = 'Quality Review'],
                        'Nothing to evaluate means nothing happens');
    }

    @IsTest
    static void twoHundredMachinesEachWithThreeBreakdowns() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Machine_Model__c model = [SELECT Id FROM Machine_Model__c LIMIT 1];
        List<Installed_Machine__c> machines = TestDataFactory.createMachines(200, a.Id, model.Id);

        List<Case> cases = new List<Case>();
        for (Installed_Machine__c m : machines) {
            for (Integer i = 0; i < 3; i++) {
                cases.add(new Case(Subject = 'Bulk breakdown ' + i, Type = 'Breakdown',
                                   Priority = 'High', Origin = 'Phone', Status = 'New',
                                   AccountId = a.Id, Installed_Machine__c = m.Id));
            }
        }

        Test.startTest();
        insert cases;
        Test.stopTest();

        Assert.areEqual(200, [SELECT COUNT() FROM Installed_Machine__c
                              WHERE Id IN :machines AND Quality_Review_Flag__c = true],
                        'Every machine in the batch should be flagged, with no governor trouble');
    }
}
