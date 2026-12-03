// Rename the first engineer persona from Rakesh Patel to Manaswini Prathuru.
// Username, Alias and CommunityNickname move with the name so the Login As banner and
// every screenshot read consistently. Engineer_Skill__c rows reference the user by Id,
// so no data reload is needed; Case and Service Visit ownership is unaffected.
// Already applied once; the guard makes a re-run harmless rather than a QueryException.
List<User> found = [SELECT Id, FirstName, LastName, Username, Alias, CommunityNickname, Email, IsActive
                    FROM User WHERE Username = 'rakesh.patel@equipcare.manaswini.demo' LIMIT 1];
if (found.isEmpty()) {
    System.debug('Nothing to do - the rename has already been applied.');
    return;
}
User u = found[0];
System.debug('Before: ' + u.FirstName + ' ' + u.LastName + '  ' + u.Username
             + '  alias=' + u.Alias + '  active=' + u.IsActive);

u.FirstName = 'Manaswini';
u.LastName = 'Prathuru';
u.Alias = 'mprathur';
u.CommunityNickname = 'manaswini.prathuru';
u.Username = 'manaswini.prathuru@equipcare.manaswini.demo';
update u;

User after = [SELECT Name, Username, Alias, IsActive, UserRole.Name, Manager.Name
              FROM User WHERE Id = :u.Id];
System.debug('After:  ' + after.Name + '  ' + after.Username + '  alias=' + after.Alias
             + '  role=' + after.UserRole.Name + '  manager=' + after.Manager.Name
             + '  active=' + after.IsActive);

System.debug('Skills still linked: ' + [SELECT COUNT() FROM Engineer_Skill__c WHERE Engineer__c = :u.Id]);
System.debug('Cases owned: ' + [SELECT COUNT() FROM Case WHERE OwnerId = :u.Id]);
System.debug('Visits assigned: ' + [SELECT COUNT() FROM Service_Visit__c WHERE Engineer__c = :u.Id]);
