// Undo the Step 6.13 live health test so the Part 11 demo still has its "Healthy to
// Critical" moment, and so the Part 4 verification counts still hold.
Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c WHERE Machine_Code__c = 'EQ-1001'];

delete [SELECT Id FROM Machine_Reading__c
        WHERE Installed_Machine__c = :m.Id AND Temperature__c = 104 AND Vibration__c = 8.9];
delete [SELECT Id FROM Case
        WHERE Installed_Machine__c = :m.Id AND Type = 'Preventive Maintenance'
          AND Subject = 'Preventive maintenance required - EQ-1001'];

// Re-score from the real latest reading.
MachineHealthService.assessLatestForMachines(new Set<Id>{ m.Id });

Installed_Machine__c after = [SELECT Health_Status__c FROM Installed_Machine__c WHERE Id = :m.Id];
Machine_Health__c h = [SELECT Health_Score__c, Risk_Level__c FROM Machine_Health__c WHERE Installed_Machine__c = :m.Id];
System.debug('Restored: status ' + after.Health_Status__c + ', score ' + h.Health_Score__c + ', risk ' + h.Risk_Level__c);
System.debug('Readings left on EQ-1001: ' + [SELECT COUNT() FROM Machine_Reading__c WHERE Installed_Machine__c = :m.Id]);
