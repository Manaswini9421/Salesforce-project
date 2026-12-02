/**
 * Controller for the engineerAssignmentBoard component.
 * A thin wrapper over EngineerAssignmentService from Part 6: it validates input, calls the
 * service, and converts any error into an AuraHandledException so the component can show
 * a clean message.
 */
public with sharing class EngineerAssignmentController {

    public class CaseRow {
        @AuraEnabled public Id caseId;
        @AuraEnabled public String caseNumber;
        @AuraEnabled public String subject;
        @AuraEnabled public String priority;
        @AuraEnabled public String machineCode;
        @AuraEnabled public String accountName;
        @AuraEnabled public Datetime createdDate;
    }

    @AuraEnabled(cacheable=true)
    public static List<CaseRow> getUnassignedCases() {
        try {
            List<CaseRow> rows = new List<CaseRow>();
            List<Group> queues = [SELECT Id FROM Group
                                  WHERE Type = 'Queue' AND DeveloperName = 'Unassigned_Service_Cases' LIMIT 1];
            if (queues.isEmpty()) { return rows; }
            Id queueId = queues[0].Id;

            for (Case c : [SELECT Id, CaseNumber, Subject, Priority, CreatedDate, Account.Name,
                                  Installed_Machine__r.Machine_Code__c
                           FROM Case
                           WHERE OwnerId = :queueId AND IsClosed = false
                           WITH USER_MODE ORDER BY CreatedDate ASC LIMIT 50]) {
                CaseRow r = new CaseRow();
                r.caseId = c.Id;
                r.caseNumber = c.CaseNumber;
                r.subject = c.Subject;
                r.priority = c.Priority;
                r.createdDate = c.CreatedDate;
                r.machineCode = (c.Installed_Machine__r != null) ? c.Installed_Machine__r.Machine_Code__c : null;
                r.accountName = (c.Account != null) ? c.Account.Name : null;
                rows.add(r);
            }
            return rows;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // Not cacheable: it saves the recommendations as Engineer_Allocation__c rows.
    @AuraEnabled
    public static List<EngineerAssignmentService.Recommendation> getRecommendations(Id caseId) {
        try {
            return EngineerAssignmentService.recommendAndStore(caseId, 3);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void assignEngineer(Id caseId, Id engineerId) {
        try {
            EngineerAssignmentService.assign(caseId, engineerId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}
