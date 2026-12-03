/**
 * EngineerAssignmentService: the weighted ranking, the stored recommendations and the
 * one-click assign.
 *
 * These tests do not create User records. A Developer Edition org has four Salesforce
 * licences and three are already spoken for, so the tests rank the running user and
 * borrow a second, already-existing user from the org when one is available.
 */
@IsTest
private class EngineerAssignmentServiceTest {

    @TestSetup
    static void setup() {
        Account a = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('CNC Machine');
        List<Installed_Machine__c> machines = TestDataFactory.createMachines(1, a.Id, model.Id);
        TestDataFactory.createBreakdownCases(1, a.Id, machines[0].Id);
        TestDataFactory.createSkill(UserInfo.getUserId(), 'CNC Machine', 5, 'Gujarat');
    }

    private static Case theCase() {
        return [SELECT Id, OwnerId, Status, Installed_Machine__c FROM Case LIMIT 1];
    }

    @IsTest
    static void aPerfectMatchScoresTheTopOfTheRanking() {
        Case c = theCase();

        Test.startTest();
        List<EngineerAssignmentService.Recommendation> ranked = EngineerAssignmentService.rank(c.Id);
        Test.stopTest();

        Assert.isFalse(ranked.isEmpty(), 'The engineer with a matching skill should be ranked');
        EngineerAssignmentService.Recommendation top = ranked[0];
        Assert.areEqual(UserInfo.getUserId(), top.engineerId, 'The only skilled engineer should lead');
        Assert.areEqual(100, top.skillScore, 'Level 5 of 5 is a full skill score');
        Assert.areEqual(100, top.locationScore, 'Gujarat engineer, Gujarat machine');
        Assert.areEqual(100, top.availabilityScore, 'Available with no visit booked today');
        Assert.isTrue(top.totalScore > 0 && top.totalScore <= 100, 'The total is a 0-100 figure');
        Assert.isTrue(top.summary.contains('Skill'), 'The summary explains the score to the user');
    }

    @IsTest
    static void theRankingIsSortedHighestFirst() {
        Case c = theCase();
        // A second skill row for the same engineer on another type must not add a candidate,
        // and a lower level for the right type must not beat the higher one.
        TestDataFactory.createSkill(UserInfo.getUserId(), 'Air Compressor', 1, 'Gujarat');

        Test.startTest();
        List<EngineerAssignmentService.Recommendation> ranked = EngineerAssignmentService.rank(c.Id);
        Test.stopTest();

        Assert.areEqual(1, ranked.size(), 'One engineer, however many skill rows they have');
        Assert.areEqual(100, ranked[0].skillScore, 'The best matching skill level is the one that counts');
    }

    @IsTest
    static void openCasesPushTheWorkloadScoreDown() {
        Case c = theCase();
        Account a = [SELECT Id FROM Account LIMIT 1];
        Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c LIMIT 1];
        // Two more open cases owned by the running user: 100 - 25 - 25 - 25 = 25.
        List<Case> extra = TestDataFactory.createBreakdownCases(2, a.Id, m.Id);
        c.OwnerId = UserInfo.getUserId();
        for (Case e : extra) { e.OwnerId = UserInfo.getUserId(); }
        update extra;
        update c;

        Test.startTest();
        List<EngineerAssignmentService.Recommendation> ranked = EngineerAssignmentService.rank(c.Id);
        Test.stopTest();

        Assert.areEqual(25, ranked[0].workloadScore, 'Three open cases cost 75 points of workload');
    }

    @IsTest
    static void aCaseWithoutAMachineCannotBeRanked() {
        Account a = [SELECT Id FROM Account LIMIT 1];
        // Not a Breakdown: a validation rule insists those name the machine that broke.
        Case bare = new Case(Subject = 'General query', Type = 'Mechanical', Priority = 'Low',
                             Origin = 'Email', Status = 'New', AccountId = a.Id);
        insert bare;

        Test.startTest();
        List<EngineerAssignmentService.Recommendation> ranked = EngineerAssignmentService.rank(bare.Id);
        Test.stopTest();

        Assert.isTrue(ranked.isEmpty(), 'Without a machine there is no type or region to match on');
    }

    @IsTest
    static void theScoringHelpersAreCheckedDirectly() {
        Test.startTest();
        Assert.areEqual(0, EngineerAssignmentService.availabilityScore(false, 0),
                        'An engineer marked unavailable scores zero whatever their diary says');
        Assert.areEqual(100, EngineerAssignmentService.availabilityScore(true, 0), 'A free day is 100');
        Assert.areEqual(60, EngineerAssignmentService.availabilityScore(true, 1), 'One visit booked is 60');
        Assert.areEqual(30, EngineerAssignmentService.availabilityScore(true, 4), 'A full day is 30');

        Assert.areEqual(100, EngineerAssignmentService.locationScore('Gujarat', 'Gujarat'), 'Same state');
        Assert.areEqual(40, EngineerAssignmentService.locationScore('Gujarat', 'Maharashtra'), 'Neighbour');
        Assert.areEqual(0, EngineerAssignmentService.locationScore('Maharashtra', 'Rajasthan'), 'Far apart');
        Assert.areEqual(0, EngineerAssignmentService.locationScore(null, 'Gujarat'), 'Unknown base region');
        Test.stopTest();
    }

    @IsTest
    static void theRankingSortsHighestFirstAndLeavesTiesAlone() {
        EngineerAssignmentService.Recommendation strong = new EngineerAssignmentService.Recommendation();
        EngineerAssignmentService.Recommendation weak = new EngineerAssignmentService.Recommendation();
        EngineerAssignmentService.Recommendation tied = new EngineerAssignmentService.Recommendation();
        strong.totalScore = 90;
        weak.totalScore = 40;
        tied.totalScore = 90;

        Test.startTest();
        Assert.areEqual(-1, strong.compareTo(weak), 'The better match sorts first');
        Assert.areEqual(1, weak.compareTo(strong), 'and the weaker one after it');
        Assert.areEqual(0, strong.compareTo(tied), 'Two equal scores keep the order they came in');
        Test.stopTest();
    }

    @IsTest
    static void recommendAndStoreWritesAllocationsAndReplacesThem() {
        Case c = theCase();

        Test.startTest();
        List<EngineerAssignmentService.Recommendation> first =
            EngineerAssignmentService.recommendAndStore(c.Id, 3);
        List<EngineerAssignmentService.Recommendation> second =
            EngineerAssignmentService.recommendAndStore(c.Id, 3);
        Test.stopTest();

        Assert.areEqual(first.size(), second.size(), 'The same ranking comes back the second time');
        Assert.areEqual(first.size(), [SELECT COUNT() FROM Engineer_Allocation__c WHERE Case__c = :c.Id],
                        'Re-running replaces the old recommendations rather than adding to them');
        Engineer_Allocation__c row = [SELECT Status__c, Match_Score__c, Skill_Score__c
                                      FROM Engineer_Allocation__c WHERE Case__c = :c.Id LIMIT 1];
        Assert.areEqual('Recommended', row.Status__c, 'A stored recommendation starts as Recommended');
        Assert.areEqual(100, row.Skill_Score__c, 'The component scores are stored, not just the total');
    }

    @IsTest
    static void assignTakesOwnershipAndBooksAVisit() {
        Case c = theCase();
        EngineerAssignmentService.recommendAndStore(c.Id, 3);

        Test.startTest();
        EngineerAssignmentService.assign(c.Id, UserInfo.getUserId());
        Test.stopTest();

        Case after = [SELECT OwnerId, Status FROM Case WHERE Id = :c.Id];
        Assert.areEqual(UserInfo.getUserId(), after.OwnerId, 'The engineer becomes the owner');
        Assert.areEqual('Working', after.Status, 'and the case moves off New');

        Service_Visit__c v = [SELECT Visit_Status__c, Case__c, Installed_Machine__c, Visit_Date__c
                              FROM Service_Visit__c WHERE Case__c = :c.Id];
        Assert.areEqual('Scheduled', v.Visit_Status__c, 'A visit is booked for the engineer');
        Assert.areEqual(Date.today().addDays(1), v.Visit_Date__c.date(), 'Tomorrow, as the board promises');

        Assert.areEqual('Assigned', [SELECT Status__c FROM Engineer_Allocation__c
                                     WHERE Case__c = :c.Id AND Engineer__c = :UserInfo.getUserId()].Status__c,
                        'The chosen allocation is marked Assigned');
    }

    @IsTest
    static void assigningToSomeoneWhoDoesNotExistIsRefused() {
        Case c = theCase();
        // A valid-shaped User id that is not in this org.
        Id ghost = '005000000000000AAA';

        Test.startTest();
        String message = '';
        try {
            EngineerAssignmentService.assign(c.Id, ghost);
            Assert.fail('An unknown engineer must be refused');
        } catch (EngineerAssignmentService.AssignmentException e) {
            message = e.getMessage();
        }
        Test.stopTest();

        Assert.isTrue(message.contains('no longer exists'), 'With a sentence the user can read, got: ' + message);
    }

    @IsTest
    static void assigningToADeactivatedUserExplainsWhyNot() {
        // Four of the five engineer personas are deactivated to stay inside the licence
        // ceiling, so the guard matters in this org rather than being theoretical.
        List<User> inactive = [SELECT Id FROM User WHERE IsActive = false LIMIT 1];
        if (inactive.isEmpty()) { return; }
        Case c = theCase();

        Test.startTest();
        String message = '';
        try {
            EngineerAssignmentService.assign(c.Id, inactive[0].Id);
            Assert.fail('Salesforce will not let an inactive user own a record');
        } catch (EngineerAssignmentService.AssignmentException e) {
            message = e.getMessage();
        }
        Test.stopTest();

        Assert.isTrue(message.contains('deactivated'),
                      'The board should say what is wrong and how to fix it, got: ' + message);
        Assert.areEqual(0, [SELECT COUNT() FROM Service_Visit__c WHERE Case__c = :c.Id],
                        'Nothing is booked when the assignment is refused');
    }
}
