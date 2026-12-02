/**
 * Role: tiny base class for the one-trigger-per-object pattern.
 * It inspects the Trigger context and calls the matching method, which each
 * object's handler overrides. Written once; every handler then has the same shape.
 */
public virtual with sharing class TriggerHandler {
    public void run() {
        if (Trigger.isBefore) {
            if (Trigger.isInsert) { beforeInsert(Trigger.new); }
            else if (Trigger.isUpdate) { beforeUpdate(Trigger.new, Trigger.oldMap); }
            else if (Trigger.isDelete) { beforeDelete(Trigger.old); }
        } else if (Trigger.isAfter) {
            if (Trigger.isInsert) { afterInsert(Trigger.new); }
            else if (Trigger.isUpdate) { afterUpdate(Trigger.new, Trigger.oldMap); }
            else if (Trigger.isDelete) { afterDelete(Trigger.old); }
            else if (Trigger.isUndelete) { afterUndelete(Trigger.new); }
        }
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
