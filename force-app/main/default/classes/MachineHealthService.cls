/**
 * Rule-based condition monitoring (not machine learning).
 * Compares the latest sensor reading against the limits held in Machine_Threshold__mdt
 * for that machine type, scores health 0-100, stores it, updates the machine's status,
 * and opens a Preventive Maintenance Case when the score is low enough.
 */
public with sharing class MachineHealthService {

    public class HealthResult {
        public Integer score;
        public String risk;
        public String status;
        public String reason;
        public Boolean needsPreventiveCase;
    }

    // Called by the Machine_Reading__c trigger with the readings just inserted.
    public static void assessReadings(List<Machine_Reading__c> readings) {
        Map<Id, Machine_Reading__c> latest = new Map<Id, Machine_Reading__c>();
        for (Machine_Reading__c r : readings) {
            Machine_Reading__c current = latest.get(r.Installed_Machine__c);
            if (current == null || isNewer(r, current)) {
                latest.put(r.Installed_Machine__c, r);
            }
        }
        assess(latest);
    }

    // Called by the nightly batch: re-assess the newest stored reading of each machine.
    public static void assessLatestForMachines(Set<Id> machineIds) {
        Map<Id, Machine_Reading__c> latest = new Map<Id, Machine_Reading__c>();
        for (Machine_Reading__c r : [SELECT Id, Installed_Machine__c, Temperature__c, Vibration__c,
                                            Operating_Hours__c, Reading_Timestamp__c
                                     FROM Machine_Reading__c
                                     WHERE Installed_Machine__c IN :machineIds
                                     WITH USER_MODE
                                     ORDER BY Reading_Timestamp__c DESC
                                     LIMIT 10000]) {
            if (!latest.containsKey(r.Installed_Machine__c)) {
                latest.put(r.Installed_Machine__c, r);
            }
        }
        assess(latest);
    }

    private static void assess(Map<Id, Machine_Reading__c> latestByMachine) {
        if (latestByMachine.isEmpty()) { return; }

        Map<Id, Installed_Machine__c> machines = new Map<Id, Installed_Machine__c>([
            SELECT Id, Machine_Code__c, Machine_Type__c, Health_Status__c, Customer__c
            FROM Installed_Machine__c
            WHERE Id IN :latestByMachine.keySet()
            WITH USER_MODE]);

        Map<Id, Machine_Health__c> existing = SystemAccess.healthByMachine(machines.keySet());

        List<Machine_Health__c> healthToInsert = new List<Machine_Health__c>();
        List<Machine_Health__c> healthToUpdate = new List<Machine_Health__c>();
        List<Installed_Machine__c> machinesToUpdate = new List<Installed_Machine__c>();
        Map<Id, HealthResult> preventive = new Map<Id, HealthResult>();

        for (Id machineId : latestByMachine.keySet()) {
            Installed_Machine__c m = machines.get(machineId);
            if (m == null) { continue; }

            Machine_Threshold__mdt t = MachineThresholdProvider.forType(m.Machine_Type__c);
            if (t == null) { continue; }   // no rule for this machine type

            HealthResult res = score(latestByMachine.get(machineId), t);

            Machine_Health__c h = existing.containsKey(machineId)
                ? existing.get(machineId)
                : new Machine_Health__c(Installed_Machine__c = machineId);
            h.Health_Score__c = res.score;
            h.Risk_Level__c = res.risk;
            h.Last_Assessment__c = Datetime.now();
            h.Reason__c = res.reason;
            if (h.Id == null) { healthToInsert.add(h); } else { healthToUpdate.add(h); }

            if (m.Health_Status__c != res.status) {
                machinesToUpdate.add(new Installed_Machine__c(Id = machineId, Health_Status__c = res.status));
            }
            if (res.needsPreventiveCase) { preventive.put(machineId, res); }
        }

        SystemAccess.insertRecords(healthToInsert);
        SystemAccess.updateRecords(healthToUpdate);
        SystemAccess.updateRecords(machinesToUpdate);
        createPreventiveCases(preventive, machines);
    }

    private static void createPreventiveCases(Map<Id, HealthResult> candidates,
                                              Map<Id, Installed_Machine__c> machines) {
        if (candidates.isEmpty()) { return; }

        Set<Id> alreadyOpen = SystemAccess.machinesWithOpenCase(candidates.keySet(), 'Preventive Maintenance');

        List<Case> cases = new List<Case>();
        for (Id machineId : candidates.keySet()) {
            if (alreadyOpen.contains(machineId)) { continue; }
            Installed_Machine__c m = machines.get(machineId);
            HealthResult res = candidates.get(machineId);
            cases.add(new Case(
                Subject = 'Preventive maintenance required - ' + m.Machine_Code__c,
                Type = 'Preventive Maintenance',
                Priority = (res.status == 'Critical') ? 'High' : 'Medium',
                Origin = 'Web',
                AccountId = m.Customer__c,
                Installed_Machine__c = machineId,
                Description = 'Health score ' + res.score + ' (' + res.risk + '). ' + res.reason));
        }
        SystemAccess.insertRecords(cases);
    }

    // Pure calculation: easy to unit-test because it touches no database.
    @TestVisible
    private static HealthResult score(Machine_Reading__c r, Machine_Threshold__mdt t) {
        Decimal warn = ((t.Warning_Percent__c == null) ? 80 : t.Warning_Percent__c) / 100;

        Decimal tempRatio = ratio(r.Temperature__c, t.Max_Temperature__c);
        Decimal vibRatio = ratio(r.Vibration__c, t.Max_Vibration__c);
        Decimal worst = Math.max(tempRatio, vibRatio);

        Decimal raw;
        if (worst >= 1) {
            raw = 40 - ((worst - 1) * 100);
        } else if (worst >= warn) {
            raw = 70 - (((worst - warn) / (1 - warn)) * 29);
        } else {
            raw = 100 - ((worst / warn) * 29);
        }

        Integer score = raw.setScale(0, RoundingMode.HALF_UP).intValue();
        score = Math.max(0, Math.min(100, score));

        HealthResult res = new HealthResult();
        res.score = score;
        if (score >= 71) { res.risk = 'Low'; res.status = 'Healthy'; }
        else if (score >= 56) { res.risk = 'Medium'; res.status = 'Warning'; }
        else if (score >= 41) { res.risk = 'High'; res.status = 'Warning'; }
        else { res.risk = 'Critical'; res.status = 'Critical'; }

        Integer caseScore = (t.Preventive_Case_Score__c == null) ? 55 : t.Preventive_Case_Score__c.intValue();
        res.needsPreventiveCase = (score <= caseScore);

        List<String> parts = new List<String>();
        if (r.Temperature__c != null && tempRatio >= warn) {
            parts.add('Temperature ' + r.Temperature__c + ' vs limit ' + t.Max_Temperature__c);
        }
        if (r.Vibration__c != null && vibRatio >= warn) {
            parts.add('Vibration ' + r.Vibration__c + ' vs limit ' + t.Max_Vibration__c);
        }
        res.reason = parts.isEmpty() ? 'All readings within normal range' : String.join(parts, '; ');
        res.reason = res.reason.abbreviate(255);
        return res;
    }

    private static Decimal ratio(Decimal value, Decimal limitValue) {
        if (value == null || limitValue == null || limitValue == 0) { return 0; }
        return value / limitValue;
    }

    private static Boolean isNewer(Machine_Reading__c a, Machine_Reading__c b) {
        if (a.Reading_Timestamp__c == null) { return false; }
        if (b.Reading_Timestamp__c == null) { return true; }
        return a.Reading_Timestamp__c > b.Reading_Timestamp__c;
    }
}
