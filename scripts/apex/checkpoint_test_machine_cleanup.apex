// Removes the Part 3 checkpoint test records created by
// scripts/apex/checkpoint_test_machine.apex
//
// Run with:  sf apex run --file scripts/apex/checkpoint_test_machine_cleanup.apex

delete [SELECT Id FROM Installed_Machine__c WHERE Machine_Code__c = 'EQ-9001'];
delete [SELECT Id FROM Machine_Model__c WHERE Model_Code__c = 'CHK-AIRMAX-500'];
delete [SELECT Id FROM Account WHERE Account_Code__c = 'CHK-SUNRISE'];

System.debug('REMAINING machines ' + [SELECT COUNT() FROM Installed_Machine__c]
    + ', models ' + [SELECT COUNT() FROM Machine_Model__c]
    + ', test accounts ' + [SELECT COUNT() FROM Account WHERE Account_Code__c = 'CHK-SUNRISE']);
