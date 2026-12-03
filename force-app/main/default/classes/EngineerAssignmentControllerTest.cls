/**
 * EngineerAssignmentController: the queue list the board opens with, and the two buttons.
 */
@IsTest
private class EngineerAssignmentControllerTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('CNC Machine');
        List<Installed_Machine__c> machines = TestDataFactory.createMachines(1, a.Id, model.Id);
        TestDataFactory.createBreakdownCases(1, a.Id, machines[0].Id);
        TestDataFactory.createSkill(UserInfo.getUserId(), 'CNC Machine', 4, 'Gujarat');
    }

    @IsTest
    static void theQueueListShowsWhatIsWaitingAndDropsWhatIsOwned() {
        // Part 5 routes a new breakdown into the Unassigned Service Cases queue, so the
        // case the setup made is already on the board before anyone touches it.
        Case c = [SELECT Id, OwnerId FROM Case LIMIT 1];

        Test.startTest();
        List<EngineerAssignmentController.CaseRow> waiting =
            EngineerAssignmentController.getUnassignedCases();

        c.OwnerId = UserInfo.getUserId();
        update c;
        List<EngineerAssignmentController.CaseRow> afterTakingIt =
            EngineerAssignmentController.getUnassignedCases();
        Test.stopTest();

        Assert.areEqual(1, waiting.size(), 'The queued breakdown is on the board');
        EngineerAssignmentController.CaseRow row = waiting[0];
        Assert.areEqual(c.Id, row.caseId, 'The row points back at the case');
        Assert.isNotNull(row.caseNumber, 'and shows its number');
        Assert.isNotNull(row.machineCode, 'the machine it is about');
        Assert.isNotNull(row.accountName, 'and the customer');

        Assert.areEqual(0, afterTakingIt.size(),
                        'Once an engineer owns it, it leaves the board for everyone else');
    }

    @IsTest
    static void theRecommendButtonReturnsAndStoresTheTopThree() {
        Case c = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        List<EngineerAssignmentService.Recommendation> top =
            EngineerAssignmentController.getRecommendations(c.Id);
        Test.stopTest();

        Assert.isTrue(top.size() <= 3, 'The board shows at most three candidates');
        Assert.isFalse(top.isEmpty(), 'and at least the one engineer with a matching skill');
        Assert.areEqual(top.size(), [SELECT COUNT() FROM Engineer_Allocation__c WHERE Case__c = :c.Id],
                        'Each shown candidate is stored as an allocation row');
    }

    @IsTest
    static void theAssignButtonHandsTheCaseOver() {
        Case c = [SELECT Id FROM Case LIMIT 1];
        EngineerAssignmentController.getRecommendations(c.Id);

        Test.startTest();
        EngineerAssignmentController.assignEngineer(c.Id, UserInfo.getUserId());
        Test.stopTest();

        Assert.areEqual(UserInfo.getUserId(), [SELECT OwnerId FROM Case WHERE Id = :c.Id].OwnerId,
                        'The engineer now owns the case');
        Assert.areEqual(1, [SELECT COUNT() FROM Service_Visit__c WHERE Case__c = :c.Id],
                        'and has a visit in the diary');
    }

    @IsTest
    static void aRecommendationForSomethingThatIsNotACaseIsReported() {
        Test.startTest();
        try {
            EngineerAssignmentController.getRecommendations([SELECT Id FROM Account LIMIT 1].Id);
            Assert.fail('There is no case behind that id');
        } catch (AuraHandledException e) {
            // The board shows a toast rather than a query exception.
        }
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Engineer_Allocation__c],
                        'and no half-made allocations are left behind');
    }

    @IsTest
    static void aRefusedAssignmentComesBackAsAToastNotAStackTrace() {
        Case c = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        try {
            EngineerAssignmentController.assignEngineer(c.Id, '005000000000000AAA');
            Assert.fail('An unknown engineer must be refused');
        } catch (AuraHandledException e) {
            // The controller wraps every failure so the component can show a toast.
        }
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Service_Visit__c WHERE Case__c = :c.Id],
                        'and nothing is booked');
    }
}
