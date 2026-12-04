// Proves the blocking duplicate rule fires. Deploying a rule is not the same as it working.
Installed_Machine__c existing =
    [SELECT Id, Machine_Code__c, Serial_Number__c, Customer__c, Machine_Model__c,
            Commissioning_Date__c, Sale_Value__c
     FROM Installed_Machine__c LIMIT 1];
System.debug('Existing: ' + existing.Machine_Code__c + ' serial ' + existing.Serial_Number__c);

Installed_Machine__c clone = new Installed_Machine__c(
    Serial_Number__c      = existing.Serial_Number__c,
    Customer__c           = existing.Customer__c,
    Machine_Model__c      = existing.Machine_Model__c,
    Commissioning_Date__c = existing.Commissioning_Date__c,
    Sale_Value__c         = existing.Sale_Value__c);

try {
    insert clone;
    System.debug('NOT BLOCKED - the duplicate rule did nothing. Id ' + clone.Id);
    delete clone;
} catch (DmlException e) {
    System.debug('BLOCKED: ' + e.getDmlStatusCode(0));
    System.debug('Message: ' + e.getDmlMessage(0));
}
