// Part 1 asked for India Standard Time. The org default was set then, but the admin user
// predates it and was still on America/Los_Angeles + en_US, which is why System.schedule
// put the nightly batch at 01:00 Pacific rather than 01:00 India time.
User u = [SELECT Id, Name, TimeZoneSidKey, LocaleSidKey, LanguageLocaleKey, EmailEncodingKey
          FROM User WHERE Id = :UserInfo.getUserId()];
System.debug('Before: ' + u.TimeZoneSidKey + ' / ' + u.LocaleSidKey);
u.TimeZoneSidKey = 'Asia/Kolkata';
u.LocaleSidKey = 'en_IN';
update u;
User after = [SELECT TimeZoneSidKey, LocaleSidKey FROM User WHERE Id = :u.Id];
System.debug('After: ' + after.TimeZoneSidKey + ' / ' + after.LocaleSidKey);
