// Part 8, Step 8.5 - the four non-engineer personas, plus role / permission set / group /
// manager wiring for all nine users.
//
// Developer Edition gives four Salesforce licences and three are already spent (two admins
// and Manaswini Prathuru), so the personas are created INACTIVE. An inactive user costs no
// licence. Step 8.6 then activates exactly one at a time to run its Login As row.

Id minAccess = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1].Id;
Map<String, Id> roles = new Map<String, Id>();
for (UserRole r : [SELECT Id, DeveloperName FROM UserRole]) { roles.put(r.DeveloperName, r.Id); }

Map<String, String> toCreate = new Map<String, String>{
    'Rohan Gupta'    => 'Executive',
    'Karan Malhotra' => 'Service_Manager',
    'Divya Menon'    => 'Inventory_Manager',
    'Ananya Rao'     => 'Sales_Executive'
};

Set<String> existing = new Set<String>();
for (User u : [SELECT Name FROM User]) { existing.add(u.Name); }

List<User> fresh = new List<User>();
for (String fullName : toCreate.keySet()) {
    if (existing.contains(fullName)) { continue; }
    String first = fullName.substringBefore(' ');
    String last = fullName.substringAfter(' ');
    String handle = first.toLowerCase() + '.' + last.toLowerCase();
    fresh.add(new User(
        FirstName = first,
        LastName = last,
        Alias = (first.substring(0, 1) + last).left(8).toLowerCase(),
        Email = 'prathurumanaswini@gmail.com',
        Username = handle + '@equipcare.manaswini.demo',
        ProfileId = minAccess,
        UserRoleId = roles.get(toCreate.get(fullName)),
        IsActive = false,
        TimeZoneSidKey = 'Asia/Kolkata',
        LocaleSidKey = 'en_IN',
        LanguageLocaleKey = 'en_US',
        EmailEncodingKey = 'UTF-8'));
}
if (!fresh.isEmpty()) { insert fresh; }
System.debug('Created ' + fresh.size() + ' persona users');

// Roles for the five engineers, who were created in Part 4 without one.
List<User> engineers = [SELECT Id, Name, UserRoleId FROM User
                        WHERE Username LIKE '%@equipcare.manaswini.demo'
                          AND Name NOT IN :toCreate.keySet()];
for (User u : engineers) { u.UserRoleId = roles.get('Service_Engineer'); }
if (!engineers.isEmpty()) { update engineers; }
System.debug('Gave the Service Engineer role to ' + engineers.size() + ' engineers');

for (User u : [SELECT Name, UserRole.Name, IsActive FROM User
               WHERE Username LIKE '%@equipcare.manaswini.demo' ORDER BY UserRole.Name, Name]) {
    System.debug(u.Name + '  role=' + u.UserRole.Name + '  active=' + u.IsActive);
}
