// Step 6.13 - ranked engineer recommendation for every open Breakdown Case.
// The guide's worked example uses EQ-1009 as an Air Compressor in Maharashtra; this
// project's generated dataset has no open breakdown there, so the same trade-off is
// shown on the open breakdowns that do exist.
for (Case c : [SELECT Id, CaseNumber, Installed_Machine__r.Machine_Code__c,
                      Installed_Machine__r.Machine_Type__c, Installed_Machine__r.Region__c
               FROM Case WHERE Type = 'Breakdown' AND IsClosed = false
               ORDER BY CaseNumber]) {
    System.debug('--- Case ' + c.CaseNumber + ' on ' + c.Installed_Machine__r.Machine_Code__c
                 + ' (' + c.Installed_Machine__r.Machine_Type__c + ', '
                 + c.Installed_Machine__r.Region__c + ')');
    for (EngineerAssignmentService.Recommendation r : EngineerAssignmentService.rank(c.Id)) {
        System.debug(r.engineerName + ' = ' + r.totalScore + ' | ' + r.summary);
    }
}
