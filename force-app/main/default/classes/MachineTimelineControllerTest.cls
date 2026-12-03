/**
 * MachineTimelineController: one merged, newest-first history from five different places.
 */
@IsTest
private class MachineTimelineControllerTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('CNC Machine');
        List<Installed_Machine__c> machines = TestDataFactory.createMachines(1, a.Id, model.Id);
        Id machineId = machines[0].Id;

        TestDataFactory.createContract(machineId, 'Active', Date.today().addMonths(-3),
                                       Date.today().addMonths(9), 60000);
        TestDataFactory.createVisit(machineId, UserInfo.getUserId(), 'Completed');
        TestDataFactory.createBreakdownCases(1, a.Id, machineId);
    }

    @IsTest
    static void everySourceAppearsOnTheTimeline() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        List<MachineTimelineController.TimelineEvent> events =
            MachineTimelineController.getTimeline(m.Id);
        Test.stopTest();

        Set<String> categories = new Set<String>();
        for (MachineTimelineController.TimelineEvent e : events) { categories.add(e.category); }

        Assert.isTrue(categories.contains('Installation'), 'The commissioning date opens the timeline');
        Assert.isTrue(categories.contains('AMC'), 'The contract start and end both appear');
        Assert.isTrue(categories.contains('Service Visit'), 'Visits appear');
        Assert.isTrue(categories.contains('Breakdown'), 'Breakdown cases appear');
        Assert.isTrue(events.size() >= 5, 'Five sources, at least five entries, got ' + events.size());
    }

    @IsTest
    static void theTimelineComesBackNewestFirst() {
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];

        Test.startTest();
        List<MachineTimelineController.TimelineEvent> events =
            MachineTimelineController.getTimeline(m.Id);
        Test.stopTest();

        for (Integer i = 1; i < events.size(); i++) {
            Assert.isTrue(events[i - 1].eventDate >= events[i].eventDate,
                'Entry ' + i + ' is out of order: ' + events[i - 1].eventDate + ' then ' + events[i].eventDate);
        }
        Assert.isNotNull(events[0].iconName, 'Every entry carries an icon for the component to draw');
    }

    @IsTest
    static void anUnknownMachineSurfacesAReadableError() {
        Test.startTest();
        try {
            MachineTimelineController.getTimeline([SELECT Id FROM Account LIMIT 1].Id);
            Assert.fail('An id that is not a machine should not come back as an empty timeline');
        } catch (AuraHandledException e) {
            // The component shows a toast rather than a raw stack trace.
        }
        Test.stopTest();
    }
}
