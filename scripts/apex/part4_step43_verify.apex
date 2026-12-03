// Part 4, Step 4.3 - prove the reload kept the historical CreatedDate, then re-run the
// rolling-window failure check against those real dates.
System.debug('--- Loaded Cases, oldest first');
for (Case c : [SELECT CaseNumber, Subject, Type, Status, CreatedDate,
                      Installed_Machine__r.Machine_Code__c
               FROM Case WHERE CreatedDate < YESTERDAY ORDER BY CreatedDate]) {
    System.debug(c.CreatedDate.format('yyyy-MM-dd') + '  ' + c.CaseNumber + '  '
                 + c.Installed_Machine__r.Machine_Code__c + '  ' + c.Type + '  ' + c.Subject);
}

System.debug('--- Breakdowns inside each machine window');
Map<Id, Installed_Machine__c> machines = new Map<Id, Installed_Machine__c>([
    SELECT Id, Machine_Code__c, Quality_Review_Flag__c FROM Installed_Machine__c]);
MachineFailureService.evaluate(machines.keySet());
for (Installed_Machine__c m : [SELECT Machine_Code__c, Quality_Review_Flag__c
                               FROM Installed_Machine__c
                               WHERE Machine_Code__c IN ('EQ-1001','EQ-1005','EQ-1007')
                               ORDER BY Machine_Code__c]) {
    Integer n = [SELECT COUNT() FROM Case
                 WHERE Type = 'Breakdown' AND Installed_Machine__c = :m.Id
                   AND CreatedDate >= :Datetime.now().addDays(-90)];
    System.debug(m.Machine_Code__c + ': ' + n + ' breakdowns in 90 days, quality flag '
                 + m.Quality_Review_Flag__c);
}
