// Step 6.12 - one catch-up run. The sample data was loaded before these triggers existed,
// so nothing has been assessed yet.
Id jobId = Database.executeBatch(new MaintenanceBatch(), 200);
System.debug('Batch job id: ' + jobId);
