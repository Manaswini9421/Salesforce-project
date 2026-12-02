/**
 * Role: the only class that knows where thresholds live. getAll() reads Custom Metadata
 * without a SOQL query, so it costs nothing against the limits. The @TestVisible map lets
 * a test supply its own limits.
 */
public with sharing class MachineThresholdProvider {

    @TestVisible
    private static Map<String, Machine_Threshold__mdt> byType;

    public static Machine_Threshold__mdt forType(String machineType) {
        if (byType == null) {
            byType = new Map<String, Machine_Threshold__mdt>();
            for (Machine_Threshold__mdt t : Machine_Threshold__mdt.getAll().values()) {
                byType.put(t.Machine_Type__c, t);
            }
        }
        return byType.get(machineType);
    }

    // Only used if the metadata row for a type is missing or has no window set.
    public static Integer windowDays(Machine_Threshold__mdt t) {
        return (t == null || t.Failure_Window_Days__c == null) ? 90 : t.Failure_Window_Days__c.intValue();
    }

    public static Integer failureCount(Machine_Threshold__mdt t) {
        return (t == null || t.Failure_Threshold_Count__c == null) ? 3 : t.Failure_Threshold_Count__c.intValue();
    }
}
