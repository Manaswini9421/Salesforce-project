// Part 8 - record-level proof for whichever personas are currently active.
// UserRecordAccess answers "what access does this user have to this record", which is the
// combined verdict of OWD, role hierarchy and sharing rules. It only reports on ACTIVE
// users, which is why Step 8.6 rotates the single spare licence one persona at a time.
Id machine = [SELECT Id FROM Installed_Machine__c WHERE Machine_Code__c = 'EQ-1001'].Id;
Id amc = [SELECT Id FROM AMC_Contract__c LIMIT 1].Id;
Id caseId = [SELECT Id FROM Case WHERE Subject = 'Tool changer jammed'].Id;
Id part = [SELECT Id FROM Spare_Part__c WHERE Part_Code__c = 'SP-014'].Id;
Id opp = [SELECT Id FROM Opportunity WHERE Name = 'Warranty Renewal - EQ-1001'].Id;

Map<Id, String> label = new Map<Id, String>{
    machine => 'Installed Machine EQ-1001',
    amc     => 'AMC Contract (any)',
    caseId  => 'Case: Tool changer jammed (admin owned)',
    part    => 'Spare Part SP-014',
    opp     => 'Opportunity: Warranty Renewal EQ-1001' };

for (User u : [SELECT Id, Name FROM User
               WHERE Username LIKE '%@equipcare.manaswini.demo' AND IsActive = true
               ORDER BY Name]) {
    System.debug('--- ' + u.Name);
    for (UserRecordAccess a : [SELECT RecordId, HasReadAccess, HasEditAccess, MaxAccessLevel
                               FROM UserRecordAccess
                               WHERE UserId = :u.Id AND RecordId IN :label.keySet()]) {
        System.debug('    ' + label.get(a.RecordId).rightPad(40)
                     + ' read=' + a.HasReadAccess + ' edit=' + a.HasEditAccess
                     + ' max=' + a.MaxAccessLevel);
    }
}
