/**
 * WHY WITHOUT SHARING: the failure count must see all breakdown Cases for a machine,
 * not only the ones the current user may read. The class reads counts, writes only the
 * Quality_Review_Flag__c checkbox and one Quality Review Case, and returns nothing to the UI.
 */
public without sharing class MachineFailureService {

    public static void evaluate(Set<Id> machineIds) {
        if (machineIds == null || machineIds.isEmpty()) { return; }

        Map<Id, Installed_Machine__c> machines = new Map<Id, Installed_Machine__c>([
            SELECT Id, Machine_Code__c, Machine_Type__c, Quality_Review_Flag__c, Customer__c,
                   Machine_Model__c, Machine_Model__r.Name
            FROM Installed_Machine__c
            WHERE Id IN :machineIds]);

        // Query once using the widest window across all machine types, then apply each machine own window.
        Integer widest = 90;
        for (Machine_Threshold__mdt t : Machine_Threshold__mdt.getAll().values()) {
            widest = Math.max(widest, MachineThresholdProvider.windowDays(t));
        }
        Datetime since = Datetime.now().addDays(-widest);

        Map<Id, Integer> failureCount = new Map<Id, Integer>();
        for (Case c : [SELECT Id, Installed_Machine__c, CreatedDate FROM Case
                       WHERE Type = 'Breakdown'
                         AND Installed_Machine__c IN :machines.keySet()
                         AND CreatedDate >= :since]) {
            Installed_Machine__c m = machines.get(c.Installed_Machine__c);
            Machine_Threshold__mdt t = MachineThresholdProvider.forType(m.Machine_Type__c);
            Datetime cutoff = Datetime.now().addDays(-MachineThresholdProvider.windowDays(t));
            if (c.CreatedDate >= cutoff) {
                Integer n = failureCount.containsKey(m.Id) ? failureCount.get(m.Id) : 0;
                failureCount.put(m.Id, n + 1);
            }
        }

        List<Installed_Machine__c> toFlag = new List<Installed_Machine__c>();
        Set<Id> needReview = new Set<Id>();
        for (Id machineId : failureCount.keySet()) {
            Installed_Machine__c m = machines.get(machineId);
            Machine_Threshold__mdt t = MachineThresholdProvider.forType(m.Machine_Type__c);
            if (failureCount.get(machineId) >= MachineThresholdProvider.failureCount(t)
                    && m.Quality_Review_Flag__c == false) {
                toFlag.add(new Installed_Machine__c(Id = machineId, Quality_Review_Flag__c = true));
                needReview.add(machineId);
            }
        }
        if (toFlag.isEmpty()) { return; }

        Set<Id> alreadyOpen = SystemAccess.machinesWithOpenCase(needReview, 'Quality Review');
        List<Case> reviewCases = new List<Case>();
        for (Id machineId : needReview) {
            if (alreadyOpen.contains(machineId)) { continue; }
            Installed_Machine__c m = machines.get(machineId);
            String modelName = (m.Machine_Model__r == null) ? 'unknown' : m.Machine_Model__r.Name;
            reviewCases.add(new Case(
                Subject = 'Quality review - repeated failures on ' + m.Machine_Code__c,
                Type = 'Quality Review',
                Priority = 'High',
                Origin = 'Web',
                AccountId = m.Customer__c,
                Installed_Machine__c = machineId,
                Machine_Model__c = m.Machine_Model__c,
                Description = failureCount.get(machineId) + ' breakdowns recorded inside the review window. Model: '
                              + modelName + '. Check whether other machines of this model show the same fault.'));
        }

        update toFlag;
        insert reviewCases;
    }
}
