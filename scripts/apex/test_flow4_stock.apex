// Part 5, Flow 4 test — using a part on a visit must freeze its price, create
// an Out movement, reduce stock, and (if it goes low) alert and raise a Task.
//
//   sf apex run --file scripts/apex/test_flow4_stock.apex

Spare_Part__c partBefore = [
    SELECT Id, Name, Available_Quantity__c, Reorder_Level__c, Unit_Cost__c, Low_Stock__c
    FROM Spare_Part__c WHERE Part_Code__c = 'SP-019'];
System.debug('S1 ' + partBefore.Name + ' before: qty=' + partBefore.Available_Quantity__c
    + ' reorder=' + partBefore.Reorder_Level__c + ' unitCost=' + partBefore.Unit_Cost__c);

Installed_Machine__c m = [SELECT Id FROM Installed_Machine__c WHERE Machine_Code__c = 'EQ-1006' LIMIT 1];
Service_Visit__c v = new Service_Visit__c(
    Installed_Machine__c = m.Id, Visit_Status__c = 'Scheduled',
    Visit_Date__c = System.now(), Labour_Cost__c = 1800);
insert v;

Service_Part_Usage__c u = new Service_Part_Usage__c(
    Service_Visit__c = v.Id, Spare_Part__c = partBefore.Id, Quantity_Used__c = 1);
insert u;

Service_Part_Usage__c usage = [
    SELECT Quantity_Used__c, Unit_Cost_At_Use__c, Total_Cost__c
    FROM Service_Part_Usage__c WHERE Id = :u.Id];
System.debug('S2 usage frozen unit cost=' + usage.Unit_Cost_At_Use__c
    + ' total=' + usage.Total_Cost__c
    + (usage.Unit_Cost_At_Use__c == partBefore.Unit_Cost__c ? '  PASS price frozen' : '  FAIL'));

List<Inventory_Transaction__c> txns = [
    SELECT Quantity__c, Transaction_Type__c, Transaction_Date__c, Service_Visit__c
    FROM Inventory_Transaction__c WHERE Spare_Part__c = :partBefore.Id];
System.debug('S3 ledger movements=' + txns.size()
    + (txns.isEmpty() ? '' : ' type=' + txns[0].Transaction_Type__c + ' qty=' + txns[0].Quantity__c));

Spare_Part__c partAfter = [
    SELECT Available_Quantity__c, Low_Stock__c FROM Spare_Part__c WHERE Id = :partBefore.Id];
System.debug('S4 stock after=' + partAfter.Available_Quantity__c
    + ' lowStock=' + partAfter.Low_Stock__c
    + (partAfter.Available_Quantity__c == partBefore.Available_Quantity__c - 1
        ? '  PASS stock reduced by 1' : '  FAIL'));

List<Task> tasks = [SELECT Subject, Priority, ActivityDate FROM Task WHERE WhatId = :partBefore.Id];
System.debug('S5 restock tasks=' + tasks.size()
    + (tasks.isEmpty() ? '  FAIL no task' : ' -> ' + tasks[0].Subject
       + ' priority=' + tasks[0].Priority + ' due=' + tasks[0].ActivityDate));

// Now prove an In movement adds stock back, which is the restock path the LWC uses.
insert new Inventory_Transaction__c(
    Spare_Part__c = partBefore.Id, Quantity__c = 5,
    Transaction_Type__c = 'In', Transaction_Date__c = Date.today());
Spare_Part__c partRestocked = [
    SELECT Available_Quantity__c, Low_Stock__c FROM Spare_Part__c WHERE Id = :partBefore.Id];
System.debug('S6 after In of 5: stock=' + partRestocked.Available_Quantity__c
    + ' lowStock=' + partRestocked.Low_Stock__c
    + (partRestocked.Available_Quantity__c == partAfter.Available_Quantity__c + 5
        ? '  PASS stock added' : '  FAIL'));
