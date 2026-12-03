// Part 8, Step 8.6 - licence rotation.
// Developer Edition has four Salesforce licences and three are spent (two admins and
// whoever is currently active), so exactly one persona can be logged-in-able at a time.
// Edit TARGET, run, then use Login As on that user.
String TARGET = 'Manaswini Prathuru';

List<User> personas = [SELECT Id, Name, IsActive FROM User
                       WHERE Username LIKE '%@equipcare.manaswini.demo'];
List<User> changes = new List<User>();
for (User u : personas) {
    Boolean shouldBeActive = (u.Name == TARGET);
    if (u.IsActive != shouldBeActive) {
        changes.add(new User(Id = u.Id, IsActive = shouldBeActive));
    }
}
// Deactivations first, so the licence is free before the activation needs it.
List<User> toDisable = new List<User>();
List<User> toEnable = new List<User>();
for (User u : changes) { if (u.IsActive) { toEnable.add(u); } else { toDisable.add(u); } }
if (!toDisable.isEmpty()) { update toDisable; }
if (!toEnable.isEmpty()) { update toEnable; }

for (User u : [SELECT Name, Id, IsActive FROM User
               WHERE Username LIKE '%@equipcare.manaswini.demo' ORDER BY Name]) {
    System.debug((u.IsActive ? 'ACTIVE   ' : '         ') + u.Name + '  ' + u.Id);
}
