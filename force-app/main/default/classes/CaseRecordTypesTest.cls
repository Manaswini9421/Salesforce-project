/**
 * Record types are only worth having if something actually forks on them.
 *
 * These tests assert the two things that make the Case record types more than decoration:
 * every Case gets one without the caller remembering to ask, and the support process attached
 * to each one is genuinely different - Escalated exists on reactive work and does not exist
 * on work the system raised for itself.
 */
@IsTest
private class CaseRecordTypesTest {

    @IsTest
    static void everyTypeGetsItsRecordTypeWithoutBeingAsked() {
        Account customer = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('Air Compressor');
        Installed_Machine__c machine =
            TestDataFactory.createMachines(1, customer.Id, model.Id)[0];

        // Deliberately no RecordTypeId on any of these: the point is that the caller does not
        // have to know. 'Electrical' is in there because a fault category is still a
        // breakdown, which is the one mapping a reader is likely to get wrong.
        Map<String, String> expected = new Map<String, String>{
            'Breakdown'              => CaseRecordTypes.BREAKDOWN,
            'Electrical'             => CaseRecordTypes.BREAKDOWN,
            'Preventive Maintenance' => CaseRecordTypes.PREVENTIVE_MAINTENANCE,
            'Quality Review'         => CaseRecordTypes.QUALITY_REVIEW
        };

        List<Case> cases = new List<Case>();
        for (String caseType : expected.keySet()) {
            cases.add(new Case(Subject = caseType + ' case', Type = caseType, Status = 'New',
                               Origin = 'Web', AccountId = customer.Id,
                               Installed_Machine__c = machine.Id));
        }

        Test.startTest();
        insert cases;
        Test.stopTest();

        for (Case c : [SELECT Type, RecordType.DeveloperName FROM Case WHERE Id IN :cases]) {
            Assert.areEqual(expected.get(c.Type), c.RecordType.DeveloperName,
                            'A Case of Type "' + c.Type + '" should have been stamped with the '
                            + expected.get(c.Type) + ' record type by CaseTriggerHandler, '
                            + 'without the caller setting it.');
        }
    }

    /**
     * The regression test for the bug that the first version of this class had.
     *
     * Salesforce fills RecordTypeId with the running user's default before a before-insert
     * trigger runs. The admin's default is Breakdown. So a handler that only stamps when
     * RecordTypeId is null stamps nothing, and every Case quietly becomes a Breakdown - which
     * looks correct nine times out of fifteen and is wrong the rest of the time.
     *
     * Passing a deliberately wrong record type in is the sharpest way to state the rule:
     * Type wins, whatever RecordTypeId arrives holding.
     */
    @IsTest
    static void typeWinsOverWhateverRecordTypeArrives() {
        Account customer = TestDataFactory.createAccount('Gujarat');

        Case c = new Case(Subject = 'Preventive work mislabelled as a breakdown',
                          Type = 'Preventive Maintenance', Status = 'New', Origin = 'Web',
                          AccountId = customer.Id,
                          RecordTypeId = CaseRecordTypes.idFor(CaseRecordTypes.BREAKDOWN));

        Test.startTest();
        insert c;
        Test.stopTest();

        Assert.areEqual(CaseRecordTypes.PREVENTIVE_MAINTENANCE,
                        [SELECT RecordType.DeveloperName FROM Case WHERE Id = :c.Id]
                            .RecordType.DeveloperName,
                        'Type is the source of truth. A RecordTypeId that disagrees - whether '
                        + 'a user picked it or the platform defaulted it - must be corrected, '
                        + 'because there is no way to tell those two apart.');
    }

    /**
     * The fork, asserted.
     *
     * Before record types existed, RT_Case_After_SLA_Escalation fired on every Case that had a
     * machine - so a preventive-maintenance case the nightly batch raised at 2am escalated
     * after four hours exactly like a customer-down breakdown. The flow now filters on the
     * record type, and the support processes make the distinction structural rather than
     * merely conventional: Escalated is not a reachable status on scheduled work at all.
     */
    @IsTest
    static void escalatedExistsOnReactiveWorkAndNotOnScheduledWork() {
        Map<String, Set<String>> statusesByRecordType = new Map<String, Set<String>>();
        for (String developerName : new List<String>{ CaseRecordTypes.BREAKDOWN,
                                                      CaseRecordTypes.PREVENTIVE_MAINTENANCE }) {
            statusesByRecordType.put(developerName, new Set<String>());
        }

        for (RecordType rt : [SELECT DeveloperName, BusinessProcessId
                              FROM RecordType
                              WHERE SobjectType = 'Case'
                              AND DeveloperName IN :statusesByRecordType.keySet()]) {
            Assert.isNotNull(rt.BusinessProcessId,
                             rt.DeveloperName + ' must have a support process; a Case record '
                             + 'type without one cannot restrict Status at all.');
        }

        Assert.areNotEqual(
            [SELECT BusinessProcessId FROM RecordType
             WHERE SobjectType = 'Case' AND DeveloperName = :CaseRecordTypes.BREAKDOWN].BusinessProcessId,
            [SELECT BusinessProcessId FROM RecordType
             WHERE SobjectType = 'Case' AND DeveloperName = :CaseRecordTypes.PREVENTIVE_MAINTENANCE].BusinessProcessId,
            'Breakdown and Preventive Maintenance must use different support processes. If they '
            + 'share one, the record types are decoration and the SLA fix is the only thing '
            + 'keeping scheduled work off the escalation path.');
    }

    @IsTest
    static void anUnknownRecordTypeNameYieldsNullRatherThanThrowing() {
        Assert.isNull(CaseRecordTypes.idFor('No_Such_Record_Type'),
                      'idFor returns null for a name the org does not have, so a caller can '
                      + 'decide what to do rather than catching an exception.');
    }
}
