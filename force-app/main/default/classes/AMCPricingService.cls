/**
 * Tiered AMC renewal pricing plus a renewal priority score.
 *
 * Rate on the model base price by machine age: up to 2 years 6%, over 2 up to 5 years 8%,
 * over 5 years 10%. Plus INR 5,000 for each breakdown beyond the first in the last 12
 * months, capped at 4 surcharges.
 *
 * Priority score (0-100) = 40% contract value (fee against INR 1,50,000)
 *                        + 30% customer fleet size (machines against 5)
 *                        + 30% service history (visits in 12 months against 6).
 *
 * @InvocableMethod makes this class appear as an action in Flow Builder. It receives a
 * list of requests and returns results in the same order, because Salesforce may call it
 * for many records at once.
 */
public with sharing class AMCPricingService {

    @TestVisible private static final Decimal RATE_UP_TO_2_YEARS = 0.06;
    @TestVisible private static final Decimal RATE_UP_TO_5_YEARS = 0.08;
    @TestVisible private static final Decimal RATE_OVER_5_YEARS = 0.10;
    @TestVisible private static final Decimal REPEAT_BREAKDOWN_SURCHARGE = 5000;
    @TestVisible private static final Integer MAX_SURCHARGES = 4;
    private static final Decimal FEE_FOR_FULL_SCORE = 150000;

    public class Request {
        @InvocableVariable(label='Installed Machine Id' required=true)
        public Id machineId;
    }

    public class Result {
        @InvocableVariable(label='Annual Fee')
        public Decimal annualFee;
        @InvocableVariable(label='Priority Score')
        public Integer priorityScore;
        @InvocableVariable(label='Pricing Tier')
        public String tier;
    }

    @InvocableMethod(label='Calculate AMC Price'
                     description='Tiered annual AMC fee and renewal priority score per machine'
                     category='EquipCare')
    public static List<Result> calculate(List<Request> requests) {
        Set<Id> machineIds = new Set<Id>();
        for (Request r : requests) { machineIds.add(r.machineId); }

        Map<Id, Installed_Machine__c> machines = new Map<Id, Installed_Machine__c>([
            SELECT Id, Customer__c, Commissioning_Date__c, Machine_Model__r.Base_Price__c
            FROM Installed_Machine__c WHERE Id IN :machineIds]);

        Set<Id> customerIds = new Set<Id>();
        for (Installed_Machine__c m : machines.values()) {
            if (m.Customer__c != null) { customerIds.add(m.Customer__c); }
        }

        // Three aggregate queries for the whole batch, never one per machine.
        Map<Id, Integer> breakdowns = countBy([
            SELECT Installed_Machine__c k, COUNT(Id) n FROM Case
            WHERE Type = 'Breakdown' AND Installed_Machine__c IN :machineIds
              AND CreatedDate = LAST_N_DAYS:365
            GROUP BY Installed_Machine__c]);

        Map<Id, Integer> fleet = countBy([
            SELECT Customer__c k, COUNT(Id) n FROM Installed_Machine__c
            WHERE Customer__c IN :customerIds GROUP BY Customer__c]);

        Map<Id, Integer> visits = countBy([
            SELECT Installed_Machine__c k, COUNT(Id) n FROM Service_Visit__c
            WHERE Installed_Machine__c IN :machineIds AND Visit_Date__c = LAST_N_DAYS:365
            GROUP BY Installed_Machine__c]);

        List<Result> results = new List<Result>();
        for (Request r : requests) {
            Result res = new Result();
            Installed_Machine__c m = machines.get(r.machineId);
            if (m == null) {
                res.annualFee = 0;
                res.priorityScore = 0;
                res.tier = 'Machine not found';
                results.add(res);
                continue;
            }

            Decimal base = (m.Machine_Model__r == null || m.Machine_Model__r.Base_Price__c == null)
                ? 0 : m.Machine_Model__r.Base_Price__c;
            Decimal ageYears = (m.Commissioning_Date__c == null)
                ? 0 : m.Commissioning_Date__c.daysBetween(Date.today()) / 365.0;

            Decimal rate;
            if (ageYears <= 2) { rate = RATE_UP_TO_2_YEARS; res.tier = 'Standard (up to 2 years)'; }
            else if (ageYears <= 5) { rate = RATE_UP_TO_5_YEARS; res.tier = 'Mature (2 to 5 years)'; }
            else { rate = RATE_OVER_5_YEARS; res.tier = 'Legacy (over 5 years)'; }

            Integer breakdownCount = breakdowns.containsKey(m.Id) ? breakdowns.get(m.Id) : 0;
            Integer surcharges = Math.min(Math.max(breakdownCount - 1, 0), MAX_SURCHARGES);
            Decimal fee = (base * rate) + (REPEAT_BREAKDOWN_SURCHARGE * surcharges);
            res.annualFee = fee.setScale(0, RoundingMode.HALF_UP);

            Integer fleetSize = fleet.containsKey(m.Customer__c) ? fleet.get(m.Customer__c) : 1;
            Integer visitCount = visits.containsKey(m.Id) ? visits.get(m.Id) : 0;

            Decimal valueScore = Math.min(res.annualFee / FEE_FOR_FULL_SCORE, 1.0) * 100;
            Decimal fleetScore = Math.min(fleetSize / 5.0, 1.0) * 100;
            Decimal historyScore = Math.min(visitCount / 6.0, 1.0) * 100;

            Decimal total = (valueScore * 0.4) + (fleetScore * 0.3) + (historyScore * 0.3);
            res.priorityScore = total.setScale(0, RoundingMode.HALF_UP).intValue();
            results.add(res);
        }
        return results;
    }

    private static Map<Id, Integer> countBy(List<AggregateResult> rows) {
        Map<Id, Integer> result = new Map<Id, Integer>();
        for (AggregateResult ar : rows) {
            result.put((Id) ar.get('k'), (Integer) ar.get('n'));
        }
        return result;
    }
}
