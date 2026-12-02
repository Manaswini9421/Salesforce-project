// Step 6.12 - nightly run at 01:00 India time. Cron: seconds minutes hours day month weekday
System.schedule('EquipCare Nightly Maintenance', '0 0 1 * * ?', new MaintenanceScheduler());
