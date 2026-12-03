/**
 * MaintenanceService, and the nightly batch and scheduler that drive it.
 * These two figures cannot be roll-up summaries, which is the whole reason the class
 * exists, so they are worth asserting on directly.
 */
@IsTest
private class MaintenanceServiceTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('CNC Machine');
        TestDataFactory.createMachines(1, a.Id, model.Id);
    }

    @IsTest
    static void amcRevenueIsSummedAcrossContracts() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        TestDataFactory.createContract(m.Id, 'Active', Date.today().addMonths(-1),
                                       Date.today().addMonths(11), 60000);
        TestDataFactory.createContract(m.Id, 'Expired', Date.today().addYears(-2),
                                       Date.today().addYears(-1), 50000);
        // A draft contract is not revenue yet and must stay out of the total.
        TestDataFactory.createContract(m.Id, 'Draft', Date.today().addMonths(1),
                                       Date.today().addMonths(13), 70000);

        Test.startTest();
        MaintenanceService.refreshMachineFinancials(new Set<Id>{ m.Id });
        Test.stopTest();

        Assert.areEqual(110000, [SELECT Total_AMC_Revenue__c FROM Installed_Machine__c
                                 WHERE Id = :m.Id].Total_AMC_Revenue__c,
                        'Active and Expired count, Draft does not');
    }

    @IsTest
    static void aMachineWithNoHistoryIsZeroedNotLeftBlank() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        MaintenanceService.refreshMachineFinancials(new Set<Id>{ m.Id });
        Test.stopTest();

        Installed_Machine__c after = [SELECT Total_Parts_Cost__c, Total_AMC_Revenue__c
                                      FROM Installed_Machine__c WHERE Id = :m.Id];
        Assert.areEqual(0, after.Total_Parts_Cost__c, 'No visits means a zero, not a null');
        Assert.areEqual(0, after.Total_AMC_Revenue__c, 'and the same for revenue');
    }

    @IsTest
    static void partsCostFollowsTheVisitsOnTheMachine() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        Service_Visit__c v = TestDataFactory.createVisit(m.Id, UserInfo.getUserId(), 'Scheduled');
        Spare_Part__c p = TestDataFactory.createPart('MP-001', 50, 5, 1200);
        insert new Service_Part_Usage__c(Service_Visit__c = v.Id, Spare_Part__c = p.Id,
                                         Quantity_Used__c = 3);

        Test.startTest();
        MaintenanceService.refreshMachineFinancials(new Set<Id>{ m.Id });
        Test.stopTest();

        Assert.areEqual(3600, [SELECT Total_Parts_Cost__c FROM Installed_Machine__c
                               WHERE Id = :m.Id].Total_Parts_Cost__c,
                        'Three parts at 1,200 each roll up to the machine');
    }

    @IsTest
    static void overduePlansAreFlaggedAndUnflagged() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        Maintenance_Plan__c late = TestDataFactory.createPlan(m.Id, true, Date.today().addDays(-10));
        Maintenance_Plan__c soon = TestDataFactory.createPlan(m.Id, true, Date.today().addDays(10));
        Maintenance_Plan__c dormant = TestDataFactory.createPlan(m.Id, false, Date.today().addDays(-10));

        Test.startTest();
        MaintenanceService.flagOverduePlans(new Set<Id>{ m.Id });

        Assert.isTrue([SELECT Overdue__c FROM Maintenance_Plan__c WHERE Id = :late.Id].Overdue__c,
                      'A live plan past its date is overdue');
        Assert.isFalse([SELECT Overdue__c FROM Maintenance_Plan__c WHERE Id = :soon.Id].Overdue__c,
                       'A plan still in the future is not');
        Assert.isFalse([SELECT Overdue__c FROM Maintenance_Plan__c WHERE Id = :dormant.Id].Overdue__c,
                       'An inactive plan is never overdue');

        // The engineer does the service: the flag must clear on the next run.
        update new Maintenance_Plan__c(Id = late.Id, Next_Service_Date__c = Date.today().addMonths(3));
        MaintenanceService.flagOverduePlans(new Set<Id>{ m.Id });
        Test.stopTest();

        Assert.isFalse([SELECT Overdue__c FROM Maintenance_Plan__c WHERE Id = :late.Id].Overdue__c,
                       'Once the service is booked again the flag comes off');
    }

    @IsTest
    static void theNightlyBatchDoesAllFourJobsInOnePass() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        insert TestDataFactory.buildReadings(m.Id, 1,
            TestDataFactory.ABNORMAL_TEMPERATURE, TestDataFactory.ABNORMAL_VIBRATION);
        TestDataFactory.createContract(m.Id, 'Active', Date.today(), Date.today().addYears(1), 60000);
        Maintenance_Plan__c plan = TestDataFactory.createPlan(m.Id, true, Date.today().addDays(-30));

        Test.startTest();
        Database.executeBatch(new MaintenanceBatch(), 200);
        Test.stopTest();

        Installed_Machine__c after = [SELECT Total_AMC_Revenue__c, Health_Status__c
                                      FROM Installed_Machine__c WHERE Id = :m.Id];
        Assert.areEqual(60000, after.Total_AMC_Revenue__c, 'The batch refreshed the financials');
        Assert.areEqual('Critical', after.Health_Status__c, 'and re-assessed the health');
        Assert.isTrue([SELECT Overdue__c FROM Maintenance_Plan__c WHERE Id = :plan.Id].Overdue__c,
                      'and flagged the overdue plan');
    }

    @IsTest
    static void theSchedulerQueuesTheBatch() {
        Test.startTest();
        String jobId = System.schedule('EquipCare nightly test',
                                       '0 0 2 * * ?', new MaintenanceScheduler());
        Test.stopTest();

        CronTrigger ct = [SELECT CronExpression, TimesTriggered FROM CronTrigger WHERE Id = :jobId];
        Assert.areEqual('0 0 2 * * ?', ct.CronExpression, 'It is booked for two in the morning');
        Assert.areEqual(0, ct.TimesTriggered, 'and has not run yet at the moment it is scheduled');
    }
}
