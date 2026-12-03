/**
 * MachineHealthController: the snapshot behind the health ring, and the demo simulator.
 */
@IsTest
private class MachineHealthControllerTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('CNC Machine');
        TestDataFactory.createMachines(1, a.Id, model.Id);
    }

    @IsTest
    static void theSnapshotCarriesTheReadingTheScoreAndTheLimits() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        insert TestDataFactory.buildReadings(m.Id, 1,
            TestDataFactory.NORMAL_TEMPERATURE, TestDataFactory.NORMAL_VIBRATION);

        Test.startTest();
        MachineHealthController.HealthSnapshot s = MachineHealthController.getHealth(m.Id);
        Test.stopTest();

        Assert.areEqual(m.Id, s.machineId, 'The snapshot is for the machine asked about');
        Assert.areEqual('CNC Machine', s.machineType, 'and names its type');
        Assert.areEqual(TestDataFactory.NORMAL_TEMPERATURE, s.temperature, 'It carries the latest reading');
        Assert.isNotNull(s.healthScore, 'and the score behind the ring');
        Assert.isNotNull(s.maxTemperature,
            'and the limits, so the component can draw the reading against them');
        Assert.areEqual('Healthy', s.healthStatus, 'A normal reading is Healthy');
    }

    @IsTest
    static void aMachineWithNoReadingsStillReturnsASnapshot() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        MachineHealthController.HealthSnapshot s = MachineHealthController.getHealth(m.Id);
        Test.stopTest();

        Assert.isNotNull(s, 'A brand new machine must not break the record page');
        Assert.isNull(s.temperature, 'There is simply no reading to show yet');
    }

    @IsTest
    static void askingForTheHealthOfSomethingThatIsNotAMachineIsReported() {
        Test.startTest();
        try {
            MachineHealthController.getHealth([SELECT Id FROM Account LIMIT 1].Id);
            Assert.fail('There is no machine behind that id');
        } catch (AuraHandledException e) {
            // The record page shows an error panel, not a stack trace.
        }
        Test.stopTest();
    }

    @IsTest
    static void simulatingAnAbnormalReadingDrivesTheWholeChain() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        MachineHealthController.simulateReading(m.Id, 'Abnormal');
        Test.stopTest();

        Machine_Reading__c r = [SELECT Temperature__c, Vibration__c, Operating_Hours__c
                                FROM Machine_Reading__c WHERE Installed_Machine__c = :m.Id];
        Assert.areEqual(80.5, r.Temperature__c, '115% of the 70 C limit for a CNC machine');
        Assert.areEqual(1000, r.Operating_Hours__c, 'The first simulated reading starts the hour count');
        Assert.areEqual('Critical', [SELECT Health_Status__c FROM Installed_Machine__c
                                     WHERE Id = :m.Id].Health_Status__c,
                        'The trigger, the service and the status all ran off one button');
        Assert.areEqual(1, [SELECT COUNT() FROM Case
                            WHERE Type = 'Preventive Maintenance' AND Installed_Machine__c = :m.Id],
                        'and a preventive case was raised');
    }

    @IsTest
    static void theOtherTwoScenariosStayInsideTheLimits() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        MachineHealthController.simulateReading(m.Id, 'Normal');
        MachineHealthController.simulateReading(m.Id, 'Warning');
        Test.stopTest();

        List<Machine_Reading__c> readings = [SELECT Temperature__c, Operating_Hours__c
                                             FROM Machine_Reading__c
                                             WHERE Installed_Machine__c = :m.Id
                                             ORDER BY Operating_Hours__c ASC];
        Assert.areEqual(2, readings.size(), 'Each press of the button writes one reading');
        Assert.areEqual(42, readings[0].Temperature__c, '60% of the 70 C limit');
        Assert.areEqual(63, readings[1].Temperature__c, '90% of the 70 C limit');
        Assert.areEqual(1008, readings[1].Operating_Hours__c,
                        'Each simulated reading advances the hours by a shift');
    }

    @IsTest
    static void simulatingOnSomethingThatIsNotAMachineIsReportedNotThrownRaw() {
        // Every machine type in the org has a threshold row - the picklist is restricted to
        // the five that do - so the reachable failure here is a bad record id.
        Id notAMachine = [SELECT Id FROM Account LIMIT 1].Id;

        Test.startTest();
        try {
            MachineHealthController.simulateReading(notAMachine, 'Normal');
            Assert.fail('There is no machine behind that id');
        } catch (AuraHandledException e) {
            // The component shows the message as a toast rather than a stack trace.
        }
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Machine_Reading__c],
                        'and no half-made reading is left behind');
    }
}
