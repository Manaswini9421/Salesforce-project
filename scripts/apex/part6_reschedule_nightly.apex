// Re-register the nightly batch now that the running user is on India Standard Time,
// so '0 0 1 * * ?' really means 01:00 India time.
for (CronTrigger ct : [SELECT Id FROM CronTrigger
                       WHERE CronJobDetail.Name = 'EquipCare Nightly Maintenance']) {
    System.abortJob(ct.Id);
}
System.schedule('EquipCare Nightly Maintenance', '0 0 1 * * ?', new MaintenanceScheduler());
for (CronTrigger ct : [SELECT CronJobDetail.Name, CronExpression, NextFireTime, State
                       FROM CronTrigger WHERE CronJobDetail.Name = 'EquipCare Nightly Maintenance']) {
    System.debug(ct.CronJobDetail.Name + ' next fires ' + ct.NextFireTime + ' UTC (' + ct.State + ')');
}
