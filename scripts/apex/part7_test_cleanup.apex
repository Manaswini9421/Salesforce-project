// Undo the Step 7.10 side effects that would otherwise break the Part 4 verification
// numbers, and leave EQ-1001 healthy so the Part 11 demo still has its reveal.
// The assignment outcome on Case 00001045 is kept: it is genuine evidence the board works.

// 1. SP-014 back to 3 in stock, so there are two low-stock parts again.
Spare_Part__c p = [SELECT Id, Available_Quantity__c FROM Spare_Part__c WHERE Part_Code__c = 'SP-014'];
delete [SELECT Id FROM Inventory_Transaction__c
        WHERE Spare_Part__c = :p.Id AND Transaction_Type__c = 'In' AND Quantity__c = 20
          AND Transaction_Date__c = TODAY];
p.Available_Quantity__c = 3;
update p;

// 2. Remove the two simulated readings on EQ-1001 and the Case they raised.
Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c WHERE Machine_Code__c = 'EQ-1001'];
delete [SELECT Id FROM Machine_Reading__c
        WHERE Installed_Machine__c = :m.Id AND Reading_Timestamp__c = TODAY];
delete [SELECT Id FROM Case
        WHERE Installed_Machine__c = :m.Id AND Type = 'Preventive Maintenance'
          AND Subject = 'Preventive maintenance required - EQ-1001'];

// 3. Re-score EQ-1001 from its real latest reading.
MachineHealthService.assessLatestForMachines(new Set<Id>{ m.Id });

System.debug('SP-014 stock ' + [SELECT Available_Quantity__c FROM Spare_Part__c WHERE Id = :p.Id].Available_Quantity__c);
System.debug('Low stock parts: ' + [SELECT COUNT() FROM Spare_Part__c WHERE Low_Stock__c = true]);
System.debug('EQ-1001 readings: ' + [SELECT COUNT() FROM Machine_Reading__c WHERE Installed_Machine__c = :m.Id]);
System.debug('All readings: ' + [SELECT COUNT() FROM Machine_Reading__c]);
System.debug('EQ-1001 status: ' + [SELECT Health_Status__c FROM Installed_Machine__c WHERE Id = :m.Id].Health_Status__c);
