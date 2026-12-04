public with sharing class CaseTriggerHandler extends TriggerHandler {

    /**
     * Type decides the record type. Always, not only when one is missing.
     *
     * Three things raise Cases here - the Log a Breakdown screen flow, MachineHealthService
     * and MachineFailureService - and a record type set at each of them is a record type
     * forgotten at the fourth. Before insert covers every path, including the API and a user
     * typing a Case in by hand.
     *
     * The first version of this guarded on "only stamp when RecordTypeId is null", which is
     * the obvious thing to write and never fires. Salesforce populates the running user's
     * DEFAULT record type before a before-insert trigger runs, so RecordTypeId is never null
     * by the time this method sees it. Every Case silently took the admin's default -
     * Breakdown - including preventive maintenance. The test below caught it; nothing else
     * would have, because the default happened to be right for the most common case.
     *
     * So there is no way to tell "the user chose this" from "the platform defaulted it", and
     * pretending otherwise is what caused the bug. Type is the source of truth instead.
     */
    protected override void beforeInsert(List<SObject> newList) {
        Map<String, String> typeToRecordType = new Map<String, String>{
            'Breakdown'              => CaseRecordTypes.BREAKDOWN,
            'Mechanical'             => CaseRecordTypes.BREAKDOWN,
            'Electrical'             => CaseRecordTypes.BREAKDOWN,
            'Electronic'             => CaseRecordTypes.BREAKDOWN,
            'Structural'             => CaseRecordTypes.BREAKDOWN,
            'Preventive Maintenance' => CaseRecordTypes.PREVENTIVE_MAINTENANCE,
            'Quality Review'         => CaseRecordTypes.QUALITY_REVIEW
        };

        for (Case c : (List<Case>) newList) {
            String developerName = typeToRecordType.get(c.Type);
            if (developerName == null) { continue; }
            Id recordTypeId = CaseRecordTypes.idFor(developerName);
            if (recordTypeId != null) { c.RecordTypeId = recordTypeId; }
        }
    }

    protected override void afterInsert(List<SObject> newList) {
        Set<Id> machineIds = new Set<Id>();
        for (Case c : (List<Case>) newList) {
            if (c.Type == 'Breakdown' && c.Installed_Machine__c != null) {
                machineIds.add(c.Installed_Machine__c);
            }
        }
        MachineFailureService.evaluate(machineIds);
    }

    protected override void afterUpdate(List<SObject> newList, Map<Id, SObject> oldMap) {
        Set<Id> machineIds = new Set<Id>();
        for (Case c : (List<Case>) newList) {
            Case old = (Case) oldMap.get(c.Id);
            Boolean becameBreakdown = c.Type == 'Breakdown' && c.Installed_Machine__c != null
                && (old.Type != c.Type || old.Installed_Machine__c != c.Installed_Machine__c);
            if (becameBreakdown) { machineIds.add(c.Installed_Machine__c); }
        }
        MachineFailureService.evaluate(machineIds);
    }
}
