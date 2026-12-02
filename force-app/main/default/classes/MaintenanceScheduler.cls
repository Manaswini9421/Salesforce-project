public with sharing class MaintenanceScheduler implements Schedulable {
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new MaintenanceBatch(), 200);
    }
}
