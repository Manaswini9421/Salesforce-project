// RT_Case_After_SLA_Escalation used to fire on every Case that had a machine, so work the
// system raised for itself - preventive maintenance and quality reviews - was escalated after
// four hours exactly like a customer-down breakdown. The flow now filters on the Breakdown
// record type. This clears the breaches it should never have recorded.
List<Case> wrong = [SELECT Id, CaseNumber, Type, Status, SLA_Breached__c
                    FROM Case
                    WHERE SLA_Breached__c = true
                    AND RecordType.DeveloperName != 'Breakdown'];

for (Case c : wrong) {
    System.debug('Clearing false breach on ' + c.CaseNumber + ' (' + c.Type + ', status ' + c.Status + ')');
    c.SLA_Breached__c = false;
    if (c.Status == 'Escalated') { c.Status = 'Working'; }
}
update wrong;
System.debug('Cleared ' + wrong.size() + ' false SLA breaches.');

Integer real = [SELECT COUNT() FROM Case WHERE SLA_Breached__c = true];
System.debug('Genuine breaches remaining: ' + real);
