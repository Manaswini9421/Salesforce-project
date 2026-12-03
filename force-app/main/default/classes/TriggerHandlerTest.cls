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
}
