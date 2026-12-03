// Part 4, Step 4.3 - remove the ten Cases loaded from data/08_cases.csv so they can be
// reloaded with their real back-dated CreatedDate. Matched on subject, so the Cases that
// Apex and the Flows created later (preventive, quality review, the Part 7 test) are left
// alone.
Set<String> loadedSubjects = new Set<String>{
    'Spindle stalled mid-cycle',
    'Coolant leak at spindle head',
    'Tool changer jammed',
    'Pump losing suction',
    'Mechanical seal weeping',
    'Unloader valve not releasing',
    'Scheduled 6-month service',
    'Vacuum pump oil change',
    'Quarterly press inspection',
    'Unusual vibration reported'
};

List<Case> toDelete = [SELECT Id, CaseNumber, Subject, CreatedDate FROM Case
                       WHERE Subject IN :loadedSubjects];
System.debug('Deleting ' + toDelete.size() + ' loaded Cases');
for (Case c : toDelete) {
    System.debug('  ' + c.CaseNumber + ' created ' + c.CreatedDate + ' - ' + c.Subject);
}
delete toDelete;
System.debug('Cases remaining: ' + [SELECT COUNT() FROM Case]);
