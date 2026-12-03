/**
 * MachineHealthService and MachineReadingTriggerHandler.
 * The CNC Machine thresholds are 70 C and 4.5 mm/s with a warning band at 80%, so 40/2 is
 * comfortably normal and 250/50 is far beyond any limit while still inside the sensor
 * validation rule.
 */
@IsTest
private class MachineHealthServiceTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('CNC Machine');
        TestDataFactory.createMachines(1, a.Id, model.Id);
    }

    @IsTest
    static void normalReadingGivesHealthyScore() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        insert TestDataFactory.buildReadings(m.Id, 1,
            TestDataFactory.NORMAL_TEMPERATURE, TestDataFactory.NORMAL_VIBRATION);
        Test.stopTest();

        Machine_Health__c h = [SELECT Health_Score__c, Risk_Level__c FROM Machine_Health__c
                               WHERE Installed_Machine__c = :m.Id];
        Assert.isTrue(h.Health_Score__c >= 71, 'A normal reading should score Healthy, got ' + h.Health_Score__c);
        Assert.areEqual('Low', h.Risk_Level__c, 'A healthy score is Low risk');
        Assert.areEqual('Healthy', [SELECT Health_Status__c FROM Installed_Machine__c
                                    WHERE Id = :m.Id].Health_Status__c,
                        'The machine status should follow the score');
        Assert.areEqual(0, [SELECT COUNT() FROM Case WHERE Type = 'Preventive Maintenance'],
                        'No preventive case for a healthy machine');
    }

    @IsTest
    static void abnormalReadingRaisesExactlyOneCase() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        insert TestDataFactory.buildReadings(m.Id, 1,
            TestDataFactory.ABNORMAL_TEMPERATURE, TestDataFactory.ABNORMAL_VIBRATION);
        insert TestDataFactory.buildReadings(m.Id, 1,
            TestDataFactory.ABNORMAL_TEMPERATURE, TestDataFactory.ABNORMAL_VIBRATION);
        Test.stopTest();

        Assert.areEqual(1, [SELECT COUNT() FROM Case
                            WHERE Type = 'Preventive Maintenance' AND Installed_Machine__c = :m.Id],
                        'The duplicate guard must stop a second open case');
        Assert.areEqual('Critical', [SELECT Health_Status__c FROM Installed_Machine__c
                                     WHERE Id = :m.Id].Health_Status__c,
                        'A reading past the limit is Critical');
        Machine_Health__c h = [SELECT Health_Score__c, Reason__c FROM Machine_Health__c
                               WHERE Installed_Machine__c = :m.Id];
        Assert.isTrue(h.Health_Score__c <= 40, 'Past the limit the score drops to 40 or below');
        Assert.isTrue(h.Reason__c.contains('Vibration'), 'The reason should name the breached sensor');
    }

    @IsTest
    static void theHealthRecordIsUpdatedNotDuplicated() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        insert TestDataFactory.buildReadings(m.Id, 1, 40, 2);
        insert TestDataFactory.buildReadings(m.Id, 1, 45, 2.5);
        Test.stopTest();

        Assert.areEqual(1, [SELECT COUNT() FROM Machine_Health__c WHERE Installed_Machine__c = :m.Id],
                        'There is one current health record per machine, updated in place');
    }

    @IsTest
    static void assessLatestForMachinesUsesTheNewestReading() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        // Oldest is abnormal, newest is normal; the batch path must take the newest.
        List<Machine_Reading__c> readings = TestDataFactory.buildReadings(m.Id, 1, 250, 50);
        readings[0].Reading_Timestamp__c = Datetime.now().addDays(-5);
        insert readings;

        List<Machine_Reading__c> newer = TestDataFactory.buildReadings(m.Id, 1, 40, 2);
        newer[0].Reading_Timestamp__c = Datetime.now();
        insert newer;

        Test.startTest();
        MachineHealthService.assessLatestForMachines(new Set<Id>{ m.Id });
        Test.stopTest();

        Machine_Health__c h = [SELECT Health_Score__c FROM Machine_Health__c
                               WHERE Installed_Machine__c = :m.Id];
        Assert.isTrue(h.Health_Score__c >= 71, 'The newest reading is the normal one, so the score is healthy');
    }

    @IsTest
    static void twoHundredMachinesAssessedInOneInsert() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        Machine_Model__c model = [SELECT Id FROM Machine_Model__c LIMIT 1];
        List<Installed_Machine__c> machines = TestDataFactory.createMachines(200, a.Id, model.Id);

        List<Machine_Reading__c> readings = new List<Machine_Reading__c>();
        for (Installed_Machine__c m : machines) {
            readings.addAll(TestDataFactory.buildReadings(m.Id, 1, 250, 50));
        }

        Test.startTest();
        insert readings;
        Test.stopTest();

        Assert.areEqual(200, [SELECT COUNT() FROM Machine_Health__c
                              WHERE Installed_Machine__c IN :machines],
                        'Every machine in the batch should be assessed');
    }

    @IsTest
    static void scoreIsPureArithmeticAndCanBeCheckedByHand() {
        // 58.9 C against a 95 limit is a ratio of 0.62, below the 0.8 warning band, so
        // 100 - (0.62 / 0.8 * 29) = 78. This is the worked example from the guide.
        Machine_Threshold__mdt t = MachineThresholdProvider.forType('Air Compressor');
        Machine_Reading__c r = new Machine_Reading__c(Temperature__c = 58.9, Vibration__c = 3.19);

        Test.startTest();
        MachineHealthService.HealthResult res = MachineHealthService.score(r, t);
        Test.stopTest();

        Assert.areEqual(78, res.score, 'The documented worked example should still score 78');
        Assert.areEqual('Healthy', res.status, '78 is Healthy');
        Assert.isFalse(res.needsPreventiveCase, '78 is above the preventive case threshold of 55');
    }
}
