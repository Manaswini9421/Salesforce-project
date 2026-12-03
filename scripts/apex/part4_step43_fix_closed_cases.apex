// The Step 4.3 reload sent every loaded Case through Flow 3, which until now queued any
// new Case with a machine - including the six that were loaded already Closed. A closed
// Case has no business sitting in the live work queue, and the 4-hour SLA path then fired
// at once because their CreatedDate is weeks in the past. Flow 3 now skips Closed Cases on
// create; this repairs the rows that were already written.
List<Case> fix = [SELECT Id, CaseNumber, OwnerId, SLA_Breached__c
                  FROM Case WHERE IsClosed = true];
for (Case c : fix) {
    c.OwnerId = UserInfo.getUserId();
    c.SLA_Breached__c = false;
}
update fix;
System.debug('Repaired ' + fix.size() + ' closed Cases');
for (Case c : [SELECT CaseNumber, Status, Owner.Name, Owner.Type, SLA_Breached__c
               FROM Case ORDER BY CreatedDate]) {
    System.debug(c.CaseNumber + '  ' + c.Status + '  ' + c.Owner.Name
                 + ' [' + c.Owner.Type + ']  breached=' + c.SLA_Breached__c);
}
