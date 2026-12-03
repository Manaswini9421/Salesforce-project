// Step 7.10 - what the Assign button on the board calls.
// Only Manaswini Prathuru is an active user: the other four engineers are deactivated to stay
// inside the Developer Edition licence ceiling (Part 4), and Salesforce will not make an
// inactive user a record owner. The guard in EngineerAssignmentService says so plainly.
Case c = [SELECT Id, CaseNumber FROM Case WHERE CaseNumber = '00001045'];

User inactive = [SELECT Id, Name FROM User WHERE Name = 'Vikram Singh' LIMIT 1];
try {
    EngineerAssignmentService.assign(c.Id, inactive.Id);
    System.debug('UNEXPECTED: inactive assignment was allowed');
} catch (EngineerAssignmentService.AssignmentException e) {
    System.debug('PASS inactive engineer refused: ' + e.getMessage());
}

User active = [SELECT Id, Name FROM User WHERE Name = 'Manaswini Prathuru' AND IsActive = true LIMIT 1];
EngineerAssignmentService.assign(c.Id, active.Id);

Case after = [SELECT CaseNumber, Status, Owner.Name, Owner.Type FROM Case WHERE Id = :c.Id];
System.debug('Case ' + after.CaseNumber + ' status ' + after.Status
             + ', owner ' + after.Owner.Name + ' [' + after.Owner.Type + ']');
for (Engineer_Allocation__c a : [SELECT Engineer__r.Name, Match_Score__c, Status__c
                                 FROM Engineer_Allocation__c WHERE Case__c = :c.Id
                                 ORDER BY Match_Score__c DESC]) {
    System.debug(a.Engineer__r.Name + ' ' + a.Match_Score__c + ' -> ' + a.Status__c);
}
for (Service_Visit__c v : [SELECT Name, Visit_Date__c, Visit_Status__c, Engineer__r.Name
                           FROM Service_Visit__c WHERE Case__c = :c.Id]) {
    System.debug('Visit ' + v.Name + ' ' + v.Visit_Status__c + ' for ' + v.Engineer__r.Name
                 + ' on ' + v.Visit_Date__c);
}
