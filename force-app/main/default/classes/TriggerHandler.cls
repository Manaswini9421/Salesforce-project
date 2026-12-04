/**
 * Role: tiny base class for the one-trigger-per-object pattern.
 * It inspects the Trigger context and calls the matching method, which each
 * object's handler overrides. Written once; every handler then has the same shape.
 *
 * It also owns the two things every trigger framework needs and that this one did without for
 * too long: a way to stop running, and a way to not run twice.
 */
public virtual with sharing class TriggerHandler {

    /**
     * Handlers switched off for this transaction, by class name.
     *
     * The use for this is data repair. The SLA breach correction in B.2 updated four Cases
     * purely to clear a flag; it had no business re-running the repeat-failure check on each
     * of them. A bypass makes that explicit and temporary, which is better than the usual
     * alternative of deactivating the trigger in Setup and hoping somebody remembers.
     */
    private static Set<String> bypassed = new Set<String>();

    /**
     * Records this transaction has already been through, per handler and per context.
     *
     * Keyed by handler + operation so that a Case which legitimately passes through
     * before-insert and after-insert is not mistaken for recursion.
     */
    private static Map<String, Set<Id>> processed = new Map<String, Set<Id>>();

    public static void bypass(String handlerName) { bypassed.add(handlerName); }
    public static void clearBypass(String handlerName) { bypassed.remove(handlerName); }
    public static void clearAllBypasses() { bypassed.clear(); }
    public static Boolean isBypassed(String handlerName) { return bypassed.contains(handlerName); }

    public void run() {
        String handlerName = String.valueOf(this).split(':')[0];

        if (bypassed.contains(handlerName)) { return; }

        // A permission set can switch the whole framework off without a deploy. Used by the
        // Data_Load_Admin set during the CSV load, where the automation would otherwise run
        // once per row of a file that is already correct.
        if (FeatureManagement.checkPermission('Bypass_Triggers')) { return; }

        if (Trigger.isBefore) {
            if (Trigger.isInsert) { beforeInsert(Trigger.new); }
            else if (Trigger.isUpdate) {
                if (notYetProcessed(handlerName, 'beforeUpdate', Trigger.newMap.keySet())) {
                    beforeUpdate(Trigger.new, Trigger.oldMap);
                }
            }
            else if (Trigger.isDelete) { beforeDelete(Trigger.old); }
        } else if (Trigger.isAfter) {
            if (Trigger.isInsert) { afterInsert(Trigger.new); }
            else if (Trigger.isUpdate) {
                if (notYetProcessed(handlerName, 'afterUpdate', Trigger.newMap.keySet())) {
                    afterUpdate(Trigger.new, Trigger.oldMap);
                }
            }
            else if (Trigger.isDelete) { afterDelete(Trigger.old); }
            else if (Trigger.isUndelete) { afterUndelete(Trigger.new); }
        }
    }

    /**
     * True if none of these ids has been through this handler and context already.
     *
     * The guard is on update only, deliberately. Insert cannot recurse on the same record
     * because the record did not exist a moment ago; update can, because a handler that
     * updates the record it was triggered by will be triggered again. Guarding insert as well
     * would be belt and braces that costs a map lookup and buys nothing.
     *
     * Note that this records the ids whether or not it returns true, and that a partial
     * overlap counts as processed. In a trigger, a second pass over a batch that shares even
     * one record is recursion rather than a new unit of work.
     */
    private Boolean notYetProcessed(String handlerName, String context, Set<Id> ids) {
        String key = handlerName + '.' + context;
        if (!processed.containsKey(key)) { processed.put(key, new Set<Id>()); }

        Set<Id> seen = processed.get(key);
        Boolean isFirstPass = true;
        for (Id recordId : ids) {
            if (seen.contains(recordId)) { isFirstPass = false; break; }
        }
        seen.addAll(ids);
        return isFirstPass;
    }

    // Handlers override only the methods they need.
    protected virtual void beforeInsert(List<SObject> newList) {}
    protected virtual void beforeUpdate(List<SObject> newList, Map<Id, SObject> oldMap) {}
    protected virtual void beforeDelete(List<SObject> oldList) {}
    protected virtual void afterInsert(List<SObject> newList) {}
    protected virtual void afterUpdate(List<SObject> newList, Map<Id, SObject> oldMap) {}
    protected virtual void afterDelete(List<SObject> oldList) {}
    protected virtual void afterUndelete(List<SObject> newList) {}
}
