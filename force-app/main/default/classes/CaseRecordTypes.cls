/**
 * Record type ids for Case, looked up by developer name.
 *
 * Hard-coding an 18-character id in Apex works until the day the code is deployed to a second
 * org, where the same record type has a different id. The describe layer is the portable
 * answer and it is cached per transaction, so the cost of being correct here is one map
 * lookup.
 *
 * Why Case has record types at all: the three services below each raise a different kind of
 * work, and only one of them is work a customer is waiting on. See CaseRecordTypes.BREAKDOWN.
 */
public with sharing class CaseRecordTypes {

    /** A machine has stopped. A customer is waiting. The four-hour SLA clock applies. */
    public static final String BREAKDOWN = 'Breakdown';

    /** Raised by MachineHealthService off a falling health score. Nobody is waiting. */
    public static final String PREVENTIVE_MAINTENANCE = 'Preventive_Maintenance';

    /** Raised by MachineFailureService on repeated failures. An investigation, not a repair. */
    public static final String QUALITY_REVIEW = 'Quality_Review';

    private static Map<String, Schema.RecordTypeInfo> infos {
        get {
            if (infos == null) {
                infos = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName();
            }
            return infos;
        }
        set;
    }

    /**
     * The id for a developer name, or null if the running user cannot see that record type.
     *
     * Null rather than an exception is deliberate. A record type the user is not assigned is a
     * permission question, not a data error, and inserting a Case with a null RecordTypeId
     * falls back to their default - which is a worse outcome than failing, so callers that
     * care should check. Both services here run in system context from a batch, so they see
     * every record type.
     */
    public static Id idFor(String developerName) {
        Schema.RecordTypeInfo info = infos.get(developerName);
        return (info == null || !info.isAvailable()) ? null : info.getRecordTypeId();
    }
}
