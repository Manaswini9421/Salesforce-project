// Part 5, Flow 1 test — a New Machine Sale reaching Closed Won should
// register an Installed Machine, link it back, and raise a commissioning Task.
//
//   sf apex run --file scripts/apex/test_flow1_closed_won.apex

Integer before = [SELECT COUNT() FROM Installed_Machine__c];
System.debug('T1 machines before: ' + before);

Account acc = [SELECT Id FROM Account WHERE Account_Code__c = 'ACC-001' LIMIT 1];
Machine_Model__c model = [SELECT Id FROM Machine_Model__c WHERE Model_Code__c = 'MM-AC500' LIMIT 1];

Opportunity opp = new Opportunity(
    Name = 'Sunrise - AirMax 500 (flow test)',
    AccountId = acc.Id,
    Type = 'New Machine Sale',
    Machine_Model__c = model.Id,
    Amount = 950000,
    CloseDate = Date.today(),
    StageName = 'Closed Won');
insert opp;

Integer after = [SELECT COUNT() FROM Installed_Machine__c];
System.debug('T2 machines after : ' + after + '  (expect ' + (before + 1) + ')');

Opportunity check = [SELECT Id, Name, Source_Machine__c FROM Opportunity WHERE Id = :opp.Id];
System.debug('T3 Source_Machine__c linked back: ' + (check.Source_Machine__c != null));

if (check.Source_Machine__c != null) {
    Installed_Machine__c m = [
        SELECT Name, Machine_Code__c, Machine_Seq__c, Customer__r.Name,
               Machine_Model__r.Name, Sale_Value__c, Health_Status__c
        FROM Installed_Machine__c WHERE Id = :check.Source_Machine__c];
    System.debug('T4 machine ' + m.Name + ' code=' + m.Machine_Code__c
        + ' seq=' + m.Machine_Seq__c + ' customer=' + m.Customer__r.Name
        + ' model=' + m.Machine_Model__r.Name + ' value=' + m.Sale_Value__c
        + ' health=' + m.Health_Status__c);

    List<Task> tasks = [SELECT Subject, ActivityDate, Priority FROM Task WHERE WhatId = :m.Id];
    System.debug('T5 commissioning tasks: ' + tasks.size()
        + (tasks.isEmpty() ? '' : ' -> ' + tasks[0].Subject + ' due ' + tasks[0].ActivityDate));
}

// Re-saving a won Opportunity must NOT create a second machine.
update new Opportunity(Id = opp.Id, Name = 'Sunrise - AirMax 500 (flow test, edited)');
Integer afterEdit = [SELECT COUNT() FROM Installed_Machine__c];
System.debug('T6 machines after re-save: ' + afterEdit
    + (afterEdit == after ? '  PASS no duplicate' : '  FAIL duplicate created'));
