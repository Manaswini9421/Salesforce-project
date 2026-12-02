// Step 6.13 - live health test. Inserting one abnormal reading must drive EQ-1001
// Critical and open a Preventive Maintenance Case, through the trigger alone.
Installed_Machine__c m = [SELECT Id, Machine_Code__c, Machine_Type__c, Health_Status__c
                          FROM Installed_Machine__c WHERE Machine_Code__c = 'EQ-1001'];
System.debug('Before: ' + m.Machine_Code__c + ' (' + m.Machine_Type__c + ') status ' + m.Health_Status__c);

insert new Machine_Reading__c(Installed_Machine__c = m.Id, Temperature__c = 104,
                              Vibration__c = 8.9, Operating_Hours__c = 5000);

Installed_Machine__c after = [SELECT Health_Status__c FROM Installed_Machine__c WHERE Id = :m.Id];
Machine_Health__c h = [SELECT Health_Score__c, Risk_Level__c, Reason__c
                       FROM Machine_Health__c WHERE Installed_Machine__c = :m.Id];
System.debug('After: status ' + after.Health_Status__c + ', score ' + h.Health_Score__c
             + ', risk ' + h.Risk_Level__c + ', reason ' + h.Reason__c);
for (Case c : [SELECT CaseNumber, Type, Priority, Status, Subject, Description FROM Case
               WHERE Installed_Machine__c = :m.Id AND Type = 'Preventive Maintenance' AND IsClosed = false]) {
    System.debug('Case ' + c.CaseNumber + ' / ' + c.Priority + ' / ' + c.Status + ' / ' + c.Subject);
    System.debug('   ' + c.Description);
}
