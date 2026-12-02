// Step 7.10 - a Breakdown Case on EQ-1009 for the Engineer Assignment Board test.
// Flow 3 (RT_Case_Before_Assign_Queue) routes it to Unassigned_Service_Cases.
Installed_Machine__c m = [SELECT Id, Customer__c, Machine_Code__c, Machine_Type__c, Region__c
                          FROM Installed_Machine__c WHERE Machine_Code__c = 'EQ-1009'];
Case c = new Case(
    Subject = 'Spindle overheating during long cycles',
    Type = 'Breakdown',
    Priority = 'High',
    Origin = 'Phone',
    Status = 'New',
    AccountId = m.Customer__c,
    Installed_Machine__c = m.Id);
insert c;

Case saved = [SELECT CaseNumber, Owner.Name, Owner.Type, Status FROM Case WHERE Id = :c.Id];
System.debug('Created ' + saved.CaseNumber + ' on ' + m.Machine_Code__c
             + ' (' + m.Machine_Type__c + ', ' + m.Region__c + ')'
             + ' owner ' + saved.Owner.Name + ' [' + saved.Owner.Type + ']');
