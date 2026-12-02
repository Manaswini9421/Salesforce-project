// Step 6.8 - tiered AMC pricing and renewal priority, before wiring it into the Flows.
List<AMCPricingService.Request> reqs = new List<AMCPricingService.Request>();
List<Installed_Machine__c> machines = [SELECT Id, Machine_Code__c, Commissioning_Date__c,
                                              Machine_Model__r.Base_Price__c
                                       FROM Installed_Machine__c
                                       WHERE Machine_Code__c IN ('EQ-1001','EQ-1005','EQ-1007','EQ-1009')
                                       ORDER BY Machine_Code__c];
for (Installed_Machine__c m : machines) {
    AMCPricingService.Request r = new AMCPricingService.Request();
    r.machineId = m.Id;
    reqs.add(r);
}
List<AMCPricingService.Result> out = AMCPricingService.calculate(reqs);
for (Integer i = 0; i < machines.size(); i++) {
    Installed_Machine__c m = machines[i];
    AMCPricingService.Result res = out[i];
    System.debug(m.Machine_Code__c + ' base ' + m.Machine_Model__r.Base_Price__c
                 + ' commissioned ' + m.Commissioning_Date__c
                 + ' -> fee ' + res.annualFee + ', tier ' + res.tier + ', priority ' + res.priorityScore);
}
