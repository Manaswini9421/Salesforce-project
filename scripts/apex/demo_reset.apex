/**
 * EquipCare 360 - demo reset.
 *
 *   sf apex run --file scripts/apex/demo_reset.apex --target-org equipcare
 *
 * Run this before every rehearsal and before the final demo. It removes only what a
 * demo run creates - everything it deletes is keyed on "created today" plus the exact
 * signature the demo leaves behind. Seeded sample data is never touched, so the Part 4
 * verification numbers and the Part 9 dashboard stay intact.
 *
 * It is safe to run twice. Running it on a clean org changes nothing and still prints
 * the verification block.
 */

Date today = Date.today();

Map<String, Id> machine = new Map<String, Id>();
for (Installed_Machine__c m : [SELECT Id, Machine_Code__c FROM Installed_Machine__c
                               WHERE Machine_Code__c IN ('EQ-1001', 'EQ-1005', 'EQ-1009')]) {
    machine.put(m.Machine_Code__c, m.Id);
}

// ---------------------------------------------------------------- 1. approval + quote
// The approval scene sets a 12% discount on the EQ-1001 warranty-renewal quote and
// submits it. Recall anything still pending, then put the discount back to zero.
Quote demoQuote = [SELECT Id, QuoteNumber, Discount_Percent__c, Status FROM Quote
                   WHERE Name = 'AMC Quote - EQ-1001'
                     AND Opportunity.Name = 'Warranty Renewal - EQ-1001'
                   LIMIT 1];

Integer recalled = 0;
for (ProcessInstanceWorkitem w : [SELECT Id FROM ProcessInstanceWorkitem
                                  WHERE ProcessInstance.TargetObjectId = :demoQuote.Id]) {
    Approval.ProcessWorkitemRequest req = new Approval.ProcessWorkitemRequest();
    req.setWorkitemId(w.Id);
    req.setAction('Removed');            // 'Removed' is a recall
    Approval.process(req);
    recalled++;
}
if (demoQuote.Discount_Percent__c != 0 || demoQuote.Status != 'Draft') {
    demoQuote.Discount_Percent__c = 0;
    demoQuote.Status = 'Draft';
    update demoQuote;
}

// ---------------------------------------------------------------- 2. cases raised live
// Four scenes raise cases: a breakdown on EQ-1009, the third breakdown on EQ-1005, the
// Quality Review that the third one triggers, and the preventive case on EQ-1001.
List<Case> demoCases = [SELECT Id, CaseNumber, Type, Subject
                        FROM Case
                        WHERE CreatedDate = TODAY
                          AND (
                               (Type IN ('Breakdown', 'Quality Review')
                                AND Installed_Machine__c IN :machine.values())
                            OR (Type = 'Preventive Maintenance'
                                AND Installed_Machine__c = :machine.get('EQ-1001'))
                          )];
Integer caseCount = demoCases.size();
if (!demoCases.isEmpty()) { delete demoCases; }

// EQ-1005 is the machine the flag fires on during the demo. EQ-1007 is deliberately
// left flagged - that flag comes from the seeded history and is evidence, not residue.
Installed_Machine__c pump = [SELECT Id, Quality_Review_Flag__c FROM Installed_Machine__c
                             WHERE Machine_Code__c = 'EQ-1005'];
Boolean unflagged = false;
if (pump.Quality_Review_Flag__c) {
    pump.Quality_Review_Flag__c = false;
    update pump;
    unflagged = true;
}

// ---------------------------------------------------------------- 3. health readings
// The health scene inserts a normal reading then an abnormal one on EQ-1001.
List<Machine_Reading__c> todaysReadings =
    [SELECT Id FROM Machine_Reading__c
     WHERE Installed_Machine__c = :machine.get('EQ-1001') AND Reading_Timestamp__c = TODAY];
Integer readingCount = todaysReadings.size();
if (!todaysReadings.isEmpty()) { delete todaysReadings; }
MachineHealthService.assessLatestForMachines(new Set<Id>{ machine.get('EQ-1001') });

// ---------------------------------------------------------------- 4. spare parts
// The inventory scene books SP-014 out against a visit. Remove today's usage and the
// stock transactions it wrote, then put the counter back to its seeded value of 3.
Spare_Part__c sp = [SELECT Id, Available_Quantity__c FROM Spare_Part__c
                    WHERE Part_Code__c = 'SP-014'];

List<Service_Part_Usage__c> todaysUsage =
    [SELECT Id FROM Service_Part_Usage__c
     WHERE Spare_Part__c = :sp.Id AND CreatedDate = TODAY];
Integer usageCount = todaysUsage.size();
if (!todaysUsage.isEmpty()) { delete todaysUsage; }

List<Inventory_Transaction__c> todaysTx =
    [SELECT Id FROM Inventory_Transaction__c
     WHERE Spare_Part__c = :sp.Id AND CreatedDate = TODAY];
Integer txCount = todaysTx.size();
if (!todaysTx.isEmpty()) { delete todaysTx; }

if (sp.Available_Quantity__c != 3) {
    sp.Available_Quantity__c = 3;
    update sp;
}

// ---------------------------------------------------------------- 5. verification
// Every number below is read back out of the org, not assumed.
Integer machines   = [SELECT COUNT() FROM Installed_Machine__c];
Integer readings   = [SELECT COUNT() FROM Machine_Reading__c];
Integer lowStock   = [SELECT COUNT() FROM Spare_Part__c WHERE Low_Stock__c = true];
// This one drifts with the calendar: contracts slide into and out of the 90-day window
// as time passes, so it is reported with the horizon date rather than a fixed expectation.
Integer amcSoon    = [SELECT COUNT() FROM AMC_Contract__c
                      WHERE Status__c = 'Active'
                        AND End_Date__c >= :today AND End_Date__c <= :today.addDays(90)];
Integer pumpFails  = [SELECT COUNT() FROM Case
                      WHERE Type = 'Breakdown' AND Installed_Machine__c = :pump.Id
                        AND CreatedDate = LAST_N_DAYS:90];
Integer cncFails   = [SELECT COUNT() FROM Case
                      WHERE Type = 'Breakdown'
                        AND Installed_Machine__r.Machine_Code__c = 'EQ-1007'
                        AND CreatedDate = LAST_N_DAYS:90];
Integer openReview = [SELECT COUNT() FROM Case WHERE Type = 'Quality Review' AND IsClosed = false];
Spare_Part__c spNow = [SELECT Available_Quantity__c FROM Spare_Part__c WHERE Id = :sp.Id];
Installed_Machine__c eq1001 =
    [SELECT Health_Status__c FROM Installed_Machine__c WHERE Id = :machine.get('EQ-1001')];
Decimal quoteDiscount =
    [SELECT Discount_Percent__c FROM Quote WHERE Id = :demoQuote.Id].Discount_Percent__c;

System.debug(LoggingLevel.ERROR, '================ CLEARED ================');
System.debug(LoggingLevel.ERROR, 'approvals recalled ......... ' + recalled);
System.debug(LoggingLevel.ERROR, 'demo cases deleted ......... ' + caseCount);
System.debug(LoggingLevel.ERROR, 'EQ-1005 flag cleared ....... ' + unflagged);
System.debug(LoggingLevel.ERROR, 'EQ-1001 readings deleted ... ' + readingCount);
System.debug(LoggingLevel.ERROR, 'SP-014 usage deleted ....... ' + usageCount);
System.debug(LoggingLevel.ERROR, 'SP-014 stock tx deleted .... ' + txCount);
System.debug(LoggingLevel.ERROR, '================= READY =================');
System.debug(LoggingLevel.ERROR, 'machines ............... ' + machines + '   expect 20');
System.debug(LoggingLevel.ERROR, 'readings ............... ' + readings + '   expect 30');
System.debug(LoggingLevel.ERROR, 'AMCs due by ' + today.addDays(90).format() + ' . ' + amcSoon
    + '   drifts with the date; 4 or 5 is normal, 0 means the data needs regenerating');
System.debug(LoggingLevel.ERROR, 'low-stock parts ........ ' + lowStock + '   expect 2');
System.debug(LoggingLevel.ERROR, 'SP-014 stock ........... ' + spNow.Available_Quantity__c + '   expect 3');
System.debug(LoggingLevel.ERROR, 'EQ-1001 health ......... ' + eq1001.Health_Status__c + '   expect Healthy');
System.debug(LoggingLevel.ERROR, 'EQ-1001 quote discount . ' + quoteDiscount + '   expect 0');
System.debug(LoggingLevel.ERROR, 'EQ-1005 breakdowns/90d . ' + pumpFails + '   expect 2  <- the third fires the flag live');
System.debug(LoggingLevel.ERROR, 'EQ-1007 breakdowns/90d . ' + cncFails + '   expect 3  <- seeded, already flagged, left alone');
System.debug(LoggingLevel.ERROR, 'open Quality Reviews ... ' + openReview + '   expect 1  (the seeded EQ-1007 one)');
System.debug(LoggingLevel.ERROR, '========================================');
