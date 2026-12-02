// Part 3, Step 3.1 — exercise every validation rule once.
// Each block deliberately saves a BAD record and expects to be blocked.
// Everything runs inside a savepoint and is rolled back, so the org is
// left exactly as it was.
//
// Run with:  sf apex run --file scripts/apex/test_validation_rules.apex

Savepoint sp = Database.setSavepoint();
Integer passed = 0, failed = 0;

// ---------- valid parent records the bad rows need ----------
Account acc = new Account(Name = 'VR Test Customer', Region__c = 'Gujarat');
insert acc;

Machine_Model__c model = new Machine_Model__c(
    Name = 'VR Test Model', Model_Code__c = 'VR-MODEL-1',
    Machine_Type__c = 'Air Compressor', Warranty_Months__c = 12,
    Base_Price__c = 100000);
insert model;

Installed_Machine__c machine = new Installed_Machine__c(
    Machine_Code__c = 'EQ-9999', Customer__c = acc.Id,
    Machine_Model__c = model.Id, Commissioning_Date__c = Date.newInstance(2027, 1, 1));
insert machine;

Spare_Part__c part = new Spare_Part__c(
    Name = 'VR Test Part', Part_Code__c = 'VR-PART-1',
    Available_Quantity__c = 10, Reorder_Level__c = 2, Unit_Cost__c = 500);
insert part;

Service_Visit__c visit = new Service_Visit__c(
    Installed_Machine__c = machine.Id, Visit_Status__c = 'Scheduled');
insert visit;

// ---------- helper ----------
// (Apex anonymous blocks cannot declare methods, so each test is inline.)

// 1. AMC_Contract__c.End_Date_After_Start_Date
try {
    insert new AMC_Contract__c(Installed_Machine__c = machine.Id,
        Start_Date__c = Date.today(), End_Date__c = Date.today().addDays(-10));
    System.debug('FAIL  1 End_Date_After_Start_Date  -> record saved, rule did not fire');
    failed++;
} catch (DmlException e) {
    System.debug('PASS  1 End_Date_After_Start_Date  -> ' + e.getDmlMessage(0));
    passed++;
}

// 2. Service_Part_Usage__c.Quantity_Must_Be_Positive
try {
    insert new Service_Part_Usage__c(Service_Visit__c = visit.Id,
        Spare_Part__c = part.Id, Quantity_Used__c = 0, Unit_Cost_At_Use__c = 500);
    System.debug('FAIL  2 Quantity_Must_Be_Positive  -> record saved, rule did not fire');
    failed++;
} catch (DmlException e) {
    System.debug('PASS  2 Quantity_Must_Be_Positive  -> ' + e.getDmlMessage(0));
    passed++;
}

// 3. Installed_Machine__c.Machine_Code_Format
try {
    insert new Installed_Machine__c(Machine_Code__c = 'XYZ-1', Machine_Model__c = model.Id);
    System.debug('FAIL  3 Machine_Code_Format        -> record saved, rule did not fire');
    failed++;
} catch (DmlException e) {
    System.debug('PASS  3 Machine_Code_Format        -> ' + e.getDmlMessage(0));
    passed++;
}

// 4. Machine_Reading__c.Reading_In_Valid_Range
try {
    insert new Machine_Reading__c(Installed_Machine__c = machine.Id,
        Temperature__c = 500, Vibration__c = 2, Operating_Hours__c = 10);
    System.debug('FAIL  4 Reading_In_Valid_Range     -> record saved, rule did not fire');
    failed++;
} catch (DmlException e) {
    System.debug('PASS  4 Reading_In_Valid_Range     -> ' + e.getDmlMessage(0));
    passed++;
}

// 5. Spare_Part__c.No_Negative_Stock
try {
    insert new Spare_Part__c(Name = 'VR Bad Part', Part_Code__c = 'VR-PART-2',
        Available_Quantity__c = -5, Reorder_Level__c = 1);
    System.debug('FAIL  5 No_Negative_Stock          -> record saved, rule did not fire');
    failed++;
} catch (DmlException e) {
    System.debug('PASS  5 No_Negative_Stock          -> ' + e.getDmlMessage(0));
    passed++;
}

// 6. Engineer_Skill__c.Skill_Level_1_to_5
try {
    insert new Engineer_Skill__c(Engineer__c = UserInfo.getUserId(),
        Machine_Type__c = 'CNC Machine', Skill_Level__c = 9, Base_Region__c = 'Gujarat');
    System.debug('FAIL  6 Skill_Level_1_to_5         -> record saved, rule did not fire');
    failed++;
} catch (DmlException e) {
    System.debug('PASS  6 Skill_Level_1_to_5         -> ' + e.getDmlMessage(0));
    passed++;
}

// 7. Service_Visit__c.Completed_Needs_Work_Notes
try {
    insert new Service_Visit__c(Installed_Machine__c = machine.Id,
        Visit_Status__c = 'Completed');
    System.debug('FAIL  7 Completed_Needs_Work_Notes -> record saved, rule did not fire');
    failed++;
} catch (DmlException e) {
    System.debug('PASS  7 Completed_Needs_Work_Notes -> ' + e.getDmlMessage(0));
    passed++;
}

// 8. Case.Breakdown_Needs_Machine
try {
    insert new Case(Subject = 'VR Test Breakdown', Type = 'Breakdown', Status = 'New');
    System.debug('FAIL  8 Breakdown_Needs_Machine    -> record saved, rule did not fire');
    failed++;
} catch (DmlException e) {
    System.debug('PASS  8 Breakdown_Needs_Machine    -> ' + e.getDmlMessage(0));
    passed++;
}

// ---------- the good-path checks ----------
// A valid record must still save, so the rules block bad data only.
try {
    insert new Service_Visit__c(Installed_Machine__c = machine.Id,
        Visit_Status__c = 'Completed', Work_Done__c = 'Replaced the air filter.',
        Labour_Cost__c = 1500, First_Time_Fix__c = true);
    System.debug('PASS  9 good-path visit saved      -> valid record is not blocked');
    passed++;
} catch (DmlException e) {
    System.debug('FAIL  9 good-path visit blocked    -> ' + e.getDmlMessage(0));
    failed++;
}

// Warranty End Date formula: 1 Jan 2027 + 12 months - 1 day = 31 Dec 2027
Installed_Machine__c check = [
    SELECT Machine_Code__c, Commissioning_Date__c, Warranty_End_Date__c,
           Warranty_Status__c, Machine_Type__c, Region__c
    FROM Installed_Machine__c WHERE Id = :machine.Id];
System.debug('FORMULA Commissioning ' + check.Commissioning_Date__c
    + ' -> Warranty End ' + check.Warranty_End_Date__c
    + ' (expected 2027-12-31), Status ' + check.Warranty_Status__c
    + ', Type ' + check.Machine_Type__c + ', Region ' + check.Region__c);
if (check.Warranty_End_Date__c == Date.newInstance(2027, 12, 31)) {
    System.debug('PASS 10 Warranty_End_Date__c       -> 2027-12-31 as expected');
    passed++;
} else {
    System.debug('FAIL 10 Warranty_End_Date__c       -> got ' + check.Warranty_End_Date__c);
    failed++;
}

System.debug('===== RESULT: ' + passed + ' passed, ' + failed + ' failed =====');

// Leave the org untouched.
Database.rollback(sp);
System.debug('Rolled back - no test data remains in the org.');
