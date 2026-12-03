/**
 * EquipCare 360 - one-time demo preparation.
 *
 *   sf apex run --file scripts/apex/demo_prepare.apex --target-org equipcare
 *
 * Run this once before the first rehearsal. demo_reset.apex is the per-run script;
 * this one sets up the two things that must be true for the approval scene to work
 * at all, and they stay true afterwards.
 *
 * WHY THIS IS NEEDED
 * This Developer Edition has 4 Salesforce licences and 3 are already used (the two
 * admins and Manaswini Prathuru, the engineer persona). That leaves exactly one free.
 * Salesforce will not route an approval to an inactive user, so the submitter and the
 * approver cannot both be personas - there is only one seat.
 *
 * So the demo submits as the administrator and approves as Karan Malhotra, with the
 * administrator's Manager field pointing at Karan. The talking point is unchanged and
 * still true: the approver is the submitter's Manager, not a hard-coded user.
 *
 * TO UNDO: deactivate Karan Malhotra and clear the administrator's Manager field.
 */

final String APPROVER_NAME = 'Karan Malhotra';

// ---------------------------------------------------------------- licence headroom
UserLicense sfLicence = [SELECT TotalLicenses, UsedLicenses FROM UserLicense
                         WHERE Name = 'Salesforce' LIMIT 1];
Integer free = sfLicence.TotalLicenses - sfLicence.UsedLicenses;
System.debug(LoggingLevel.ERROR, 'Salesforce licences: ' + sfLicence.UsedLicenses
    + ' of ' + sfLicence.TotalLicenses + ' used, ' + free + ' free');

// ---------------------------------------------------------------- activate the approver
User approver = [SELECT Id, Name, IsActive FROM User WHERE Name = :APPROVER_NAME LIMIT 1];
if (!approver.IsActive) {
    if (free < 1) {
        System.debug(LoggingLevel.ERROR,
            '!! No free licence. Deactivate another persona first, then re-run.');
        return;
    }
    approver.IsActive = true;
    update approver;
    System.debug(LoggingLevel.ERROR, 'Activated ' + approver.Name);
} else {
    System.debug(LoggingLevel.ERROR, approver.Name + ' was already active');
}

// ---------------------------------------------------------------- point the admin at them
User submitter = [SELECT Id, Name, ManagerId FROM User WHERE Id = :UserInfo.getUserId()];
if (submitter.ManagerId != approver.Id) {
    submitter.ManagerId = approver.Id;
    update submitter;
    System.debug(LoggingLevel.ERROR, submitter.Name + ' Manager -> ' + approver.Name);
} else {
    System.debug(LoggingLevel.ERROR, 'Manager was already ' + approver.Name);
}

// ---------------------------------------------------------------- confirm
User check = [SELECT Name, Manager.Name, Manager.IsActive FROM User WHERE Id = :submitter.Id];
System.debug(LoggingLevel.ERROR, '================ READY ================');
System.debug(LoggingLevel.ERROR, 'submitter ........ ' + check.Name);
System.debug(LoggingLevel.ERROR, 'approver ......... ' + check.Manager.Name
    + ' (active: ' + check.Manager.IsActive + ')');
System.debug(LoggingLevel.ERROR, 'engineer persona . Manaswini Prathuru stays active for the 10:45 scene');
System.debug(LoggingLevel.ERROR, 'Now run demo_reset.apex before each run.');
System.debug(LoggingLevel.ERROR, '=======================================');
