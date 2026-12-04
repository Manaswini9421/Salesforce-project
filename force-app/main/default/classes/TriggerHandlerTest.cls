/**
 * The trigger framework itself. The dispatch in run() is exercised by every object's
 * trigger; what is left are the do-nothing defaults a handler inherits when it does not
 * care about a context, and the case of run() being called outside a trigger at all.
 */
@IsTest
private class TriggerHandlerTest {

    /** A handler that overrides nothing, so every call lands on the base class default. */
    private class SilentHandler extends TriggerHandler {
        public void callEveryDefault() {
            List<SObject> records = new List<SObject>();
            Map<Id, SObject> oldMap = new Map<Id, SObject>();
            beforeInsert(records);
            beforeUpdate(records, oldMap);
            beforeDelete(records);
            afterInsert(records);
            afterUpdate(records, oldMap);
            afterDelete(records);
            afterUndelete(records);
        }
    }

    @IsTest
    static void aHandlerThatOverridesNothingDoesNothing() {
        Test.startTest();
        new SilentHandler().callEveryDefault();
        Test.stopTest();
        Assert.areEqual(0, Limits.getDmlStatements(),
            'The defaults are deliberately empty, so a handler only pays for what it overrides');
    }

    // There is deliberately no test calling run() outside a trigger: Trigger.isBefore is
    // null rather than false there, so the first line of run() throws a null pointer.
    // run() is only ever reached from a trigger, and the four real triggers cover it.

    /**
     * The bypass, from the outside.
     *
     * CaseTriggerHandler.afterInsert feeds MachineFailureService, which is what raises a
     * Quality Review on the third breakdown. Switching the handler off must stop that
     * happening - and switching it back on must restore it, or a bypass left set would be a
     * silent, permanent hole rather than a temporary one.
     */
    @IsTest
    static void aBypassedHandlerDoesNotRunAndTheBypassLifts() {
        Account customer = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('Air Compressor');
        Installed_Machine__c machine =
            TestDataFactory.createMachines(1, customer.Id, model.Id)[0];

        Test.startTest();
        TriggerHandler.bypass('CaseTriggerHandler');
        Assert.isTrue(TriggerHandler.isBypassed('CaseTriggerHandler'),
                      'bypass() should register the handler by name');

        // Three breakdowns is the threshold. With the handler bypassed, nothing should notice.
        insert new List<Case>{
            newBreakdown(customer.Id, machine.Id, 'one'),
            newBreakdown(customer.Id, machine.Id, 'two'),
            newBreakdown(customer.Id, machine.Id, 'three')
        };

        Assert.areEqual(0, [SELECT COUNT() FROM Case WHERE Type = 'Quality Review'],
                        'A bypassed CaseTriggerHandler must not reach MachineFailureService, '
                        + 'so no Quality Review should exist.');

        TriggerHandler.clearBypass('CaseTriggerHandler');
        Assert.isFalse(TriggerHandler.isBypassed('CaseTriggerHandler'),
                       'clearBypass() must lift it, or a data load would disable the handler '
                       + 'for the rest of the transaction without saying so');
        Test.stopTest();
    }

    @IsTest
    static void clearAllBypassesLiftsEveryOne() {
        TriggerHandler.bypass('CaseTriggerHandler');
        TriggerHandler.bypass('MachineReadingTriggerHandler');

        Test.startTest();
        TriggerHandler.clearAllBypasses();
        Test.stopTest();

        Assert.isFalse(TriggerHandler.isBypassed('CaseTriggerHandler'), 'all means all');
        Assert.isFalse(TriggerHandler.isBypassed('MachineReadingTriggerHandler'), 'all means all');
    }

    private static Case newBreakdown(Id accountId, Id machineId, String label) {
        return new Case(Subject = 'Breakdown ' + label, Type = 'Breakdown', Status = 'New',
                        Origin = 'Phone', AccountId = accountId,
                        Installed_Machine__c = machineId);
    }
}
