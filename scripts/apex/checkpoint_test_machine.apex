// Part 3 checkpoint: create one Installed Machine by hand and verify that
// Warranty End Date calculates correctly. Delete the record afterwards with
// scripts/apex/checkpoint_test_machine_cleanup.apex
//
// Run with:  sf apex run --file scripts/apex/checkpoint_test_machine.apex

Account a = new Account(
    Name = 'Sunrise Manufacturing (checkpoint test)',
    Region__c = 'Gujarat',
    Account_Code__c = 'CHK-SUNRISE');
insert a;

Machine_Model__c m = new Machine_Model__c(
    Name = 'ABC AirMax 500 (checkpoint test)',
    Model_Code__c = 'CHK-AIRMAX-500',
    Machine_Type__c = 'Air Compressor',
    Warranty_Months__c = 12,
    Base_Price__c = 450000);
insert m;

Installed_Machine__c im = new Installed_Machine__c(
    Machine_Code__c = 'EQ-9001',
    Serial_Number__c = 'SN-CHK-0001',
    Customer__c = a.Id,
    Machine_Model__c = m.Id,
    Commissioning_Date__c = Date.newInstance(2027, 1, 1),
    Health_Status__c = 'Warning',
    Quality_Review_Flag__c = true,
    Sale_Value__c = 450000,
    Total_Parts_Cost__c = 12000,
    Total_AMC_Revenue__c = 60000);
insert im;

Installed_Machine__c r = [
    SELECT Id, Name, Machine_Code__c, Warranty_End_Date__c, Warranty_Status__c,
           Machine_Type__c, Region__c, Profit__c
    FROM Installed_Machine__c WHERE Id = :im.Id];

System.debug('RECORD_ID ' + r.Id);
System.debug('RECNAME ' + r.Name + ' CODE ' + r.Machine_Code__c);
System.debug('WARRANTY_END ' + r.Warranty_End_Date__c + ' STATUS ' + r.Warranty_Status__c);
System.debug('XTYPE ' + r.Machine_Type__c + ' REGION ' + r.Region__c + ' PROFIT ' + r.Profit__c);
