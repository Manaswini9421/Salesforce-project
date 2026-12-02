/**
 * Weighted smart assignment: Skill 40%, Availability 30%, Location 20%, Workload 10%.
 * Each part is scored 0-100 and then multiplied by its weight.
 *
 *   Skill        engineer level (1-5) for the machine type, divided by 5; no skill = 0
 *   Availability 0 if marked unavailable; else 100 with no visit today, 60 with one,
 *                30 with two or more
 *   Location     100 if the engineer base region equals the machine region;
 *                40 if a neighbouring state; 0 otherwise
 *   Workload     100 minus 25 for each open Case the engineer owns, never below 0
 *
 * The weights and the neighbour map are constants here to keep the class readable; in a
 * longer project they would move to a Custom Metadata Type exactly like the thresholds.
 *
 * NOTE (Part 4): deliberately no filter on Engineer__r.IsActive. Four of the five
 * engineer users are deactivated to stay inside the Developer Edition licence ceiling,
 * and filtering them out would leave the ranking with a single candidate.
 */
public with sharing class EngineerAssignmentService {

    @TestVisible private static final Decimal WEIGHT_SKILL = 0.40;
    @TestVisible private static final Decimal WEIGHT_AVAILABILITY = 0.30;
    @TestVisible private static final Decimal WEIGHT_LOCATION = 0.20;
    @TestVisible private static final Decimal WEIGHT_WORKLOAD = 0.10;

    private static final Map<String, Set<String>> NEIGHBOUR_REGIONS = new Map<String, Set<String>>{
        'Gujarat' => new Set<String>{ 'Maharashtra', 'Rajasthan' },
        'Maharashtra' => new Set<String>{ 'Gujarat' },
        'Rajasthan' => new Set<String>{ 'Gujarat' }
    };

    public class AssignmentException extends Exception {}

    public class Recommendation implements Comparable {
        @AuraEnabled public Id engineerId;
        @AuraEnabled public String engineerName;
        @AuraEnabled public Decimal totalScore;
        @AuraEnabled public Decimal skillScore;
        @AuraEnabled public Decimal availabilityScore;
        @AuraEnabled public Decimal locationScore;
        @AuraEnabled public Decimal workloadScore;
        @AuraEnabled public String summary;

        public Integer compareTo(Object other) {
            Recommendation o = (Recommendation) other;
            if (totalScore == o.totalScore) { return 0; }
            return (totalScore > o.totalScore) ? -1 : 1;   // highest first
        }
    }

    private class EngineerProfile {
        String name;
        String region;
        Boolean available = true;
        Decimal skillLevel = 0;
    }

    // Pure ranking: reads data, changes nothing.
    public static List<Recommendation> rank(Id caseId) {
        Case c = [SELECT Id, Installed_Machine__c, Installed_Machine__r.Machine_Type__c,
                         Installed_Machine__r.Region__c
                  FROM Case WHERE Id = :caseId WITH USER_MODE LIMIT 1];
        if (c.Installed_Machine__c == null) { return new List<Recommendation>(); }

        String machineType = c.Installed_Machine__r.Machine_Type__c;
        String machineRegion = c.Installed_Machine__r.Region__c;

        Map<Id, EngineerProfile> profiles = new Map<Id, EngineerProfile>();
        for (Engineer_Skill__c s : [SELECT Engineer__c, Engineer__r.Name, Machine_Type__c,
                                           Skill_Level__c, Base_Region__c, Is_Available__c
                                    FROM Engineer_Skill__c
                                    WHERE Engineer__c != null
                                    WITH USER_MODE]) {
            EngineerProfile p = profiles.get(s.Engineer__c);
            if (p == null) {
                p = new EngineerProfile();
                p.name = s.Engineer__r.Name;
                p.region = s.Base_Region__c;
                profiles.put(s.Engineer__c, p);
            }
            if (s.Is_Available__c == false) { p.available = false; }
            if (s.Machine_Type__c == machineType && s.Skill_Level__c != null
                    && s.Skill_Level__c > p.skillLevel) {
                p.skillLevel = s.Skill_Level__c;
            }
        }
        if (profiles.isEmpty()) { return new List<Recommendation>(); }

        Map<Id, Integer> visitsToday = new Map<Id, Integer>();
        for (AggregateResult ar : [SELECT Engineer__c e, COUNT(Id) n FROM Service_Visit__c
                                   WHERE Engineer__c IN :profiles.keySet()
                                     AND Visit_Status__c IN ('Scheduled', 'In Progress')
                                     AND Visit_Date__c = TODAY
                                   WITH USER_MODE
                                   GROUP BY Engineer__c]) {
            visitsToday.put((Id) ar.get('e'), (Integer) ar.get('n'));
        }

        Map<Id, Integer> openCases = new Map<Id, Integer>();
        for (AggregateResult ar : [SELECT OwnerId o, COUNT(Id) n FROM Case
                                   WHERE OwnerId IN :profiles.keySet() AND IsClosed = false
                                   WITH USER_MODE
                                   GROUP BY OwnerId]) {
            openCases.put((Id) ar.get('o'), (Integer) ar.get('n'));
        }

        List<Recommendation> result = new List<Recommendation>();
        for (Id engineerId : profiles.keySet()) {
            EngineerProfile p = profiles.get(engineerId);
            Recommendation r = new Recommendation();
            r.engineerId = engineerId;
            r.engineerName = p.name;
            r.skillScore = (p.skillLevel / 5) * 100;
            r.availabilityScore = availabilityScore(p.available,
                visitsToday.containsKey(engineerId) ? visitsToday.get(engineerId) : 0);
            r.locationScore = locationScore(p.region, machineRegion);
            Integer open = openCases.containsKey(engineerId) ? openCases.get(engineerId) : 0;
            r.workloadScore = Math.max(0, 100 - (25 * open));
            r.totalScore = ((r.skillScore * WEIGHT_SKILL)
                          + (r.availabilityScore * WEIGHT_AVAILABILITY)
                          + (r.locationScore * WEIGHT_LOCATION)
                          + (r.workloadScore * WEIGHT_WORKLOAD)).setScale(2, RoundingMode.HALF_UP);
            r.summary = 'Skill ' + r.skillScore.setScale(0) + ', availability ' + r.availabilityScore.setScale(0)
                      + ', location ' + r.locationScore.setScale(0) + ', workload ' + r.workloadScore.setScale(0);
            result.add(r);
        }
        result.sort();
        return result;
    }

    // Rank, then save the top N as Engineer_Allocation__c rows (status Recommended).
    public static List<Recommendation> recommendAndStore(Id caseId, Integer topN) {
        List<Recommendation> ranked = rank(caseId);

        List<Engineer_Allocation__c> old = [SELECT Id FROM Engineer_Allocation__c
                                            WHERE Case__c = :caseId AND Status__c = 'Recommended'
                                            WITH USER_MODE];
        if (!old.isEmpty()) { delete as user old; }

        Integer count = Math.min(topN, ranked.size());
        List<Recommendation> top = new List<Recommendation>();
        List<Engineer_Allocation__c> rows = new List<Engineer_Allocation__c>();
        for (Integer i = 0; i < count; i++) {
            Recommendation r = ranked[i];
            top.add(r);
            rows.add(new Engineer_Allocation__c(
                Case__c = caseId, Engineer__c = r.engineerId, Match_Score__c = r.totalScore,
                Skill_Score__c = r.skillScore, Availability_Score__c = r.availabilityScore,
                Location_Score__c = r.locationScore, Workload_Score__c = r.workloadScore,
                Status__c = 'Recommended'));
        }
        if (!rows.isEmpty()) { insert as user rows; }
        return top;
    }

    // One-click assign: owner, allocation rows and a scheduled visit for tomorrow 10:00.
    public static void assign(Id caseId, Id engineerId) {
        // Ranking deliberately includes deactivated engineers (see the note above), but
        // Salesforce refuses to make an inactive user a record owner. Catch that here so
        // the board shows a sentence the user can act on instead of a raw DML error.
        List<User> engineers = [SELECT Id, Name, IsActive FROM User WHERE Id = :engineerId LIMIT 1];
        if (engineers.isEmpty()) {
            throw new AssignmentException('That engineer no longer exists.');
        }
        if (!engineers[0].IsActive) {
            throw new AssignmentException(engineers[0].Name + ' is a deactivated user, so Salesforce '
                + 'will not make them the owner of a case. Activate the user first, or pick an active engineer.');
        }

        Case c = [SELECT Id, Installed_Machine__c FROM Case WHERE Id = :caseId WITH USER_MODE LIMIT 1];
        c.OwnerId = engineerId;
        c.Status = 'Working';
        update as user c;

        List<Engineer_Allocation__c> allocations = [SELECT Id, Engineer__c, Status__c
                                                    FROM Engineer_Allocation__c
                                                    WHERE Case__c = :caseId WITH USER_MODE];
        for (Engineer_Allocation__c a : allocations) {
            if (a.Engineer__c == engineerId) {
                a.Status__c = 'Assigned';
                a.Assignment_Date__c = Datetime.now();
            } else if (a.Status__c == 'Recommended') {
                a.Status__c = 'Rejected';
            }
        }
        if (!allocations.isEmpty()) { update as user allocations; }

        insert as user new Service_Visit__c(
            Installed_Machine__c = c.Installed_Machine__c, Case__c = c.Id, Engineer__c = engineerId,
            Visit_Status__c = 'Scheduled',
            Visit_Date__c = Datetime.newInstance(Date.today().addDays(1), Time.newInstance(10, 0, 0, 0)));
    }

    @TestVisible
    private static Decimal availabilityScore(Boolean available, Integer visitsToday) {
        if (!available) { return 0; }
        if (visitsToday == 0) { return 100; }
        return (visitsToday == 1) ? 60 : 30;
    }

    @TestVisible
    private static Decimal locationScore(String engineerRegion, String machineRegion) {
        if (engineerRegion == null || machineRegion == null) { return 0; }
        if (engineerRegion == machineRegion) { return 100; }
        Set<String> near = NEIGHBOUR_REGIONS.get(engineerRegion);
        return (near != null && near.contains(machineRegion)) ? 40 : 0;
    }
}
