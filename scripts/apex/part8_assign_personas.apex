// Part 8, Step 8.5 - managers, permission sets and public groups.
// The Manager field matters twice: it is the approver for the Quote discount approval
// from Part 5, and it documents who reports to whom.

Map<String, Id> users = new Map<String, Id>();
for (User u : [SELECT Id, Name FROM User WHERE Username LIKE '%@equipcare.manaswini.demo']) {
    users.put(u.Name, u.Id);
}
Map<String, Id> sets = new Map<String, Id>();
for (PermissionSet p : [SELECT Id, Name FROM PermissionSet WHERE Name LIKE 'EquipCare_%']) {
    sets.put(p.Name, p.Id);
}
Map<String, Id> groups = new Map<String, Id>();
for (Group g : [SELECT Id, DeveloperName FROM Group WHERE Type = 'Regular']) {
    groups.put(g.DeveloperName, g.Id);
}

List<String> engineers = new List<String>{
    'Manaswini Prathuru', 'Neha Joshi', 'Vikram Singh', 'Pooja Mehta', 'Sanjay Kulkarni' };

Map<String, String> managerOf = new Map<String, String>{
    'Ananya Rao' => 'Karan Malhotra',
    'Karan Malhotra' => 'Rohan Gupta',
    'Divya Menon' => 'Rohan Gupta' };
for (String e : engineers) { managerOf.put(e, 'Karan Malhotra'); }

List<User> toUpdate = new List<User>();
for (String name : managerOf.keySet()) {
    toUpdate.add(new User(Id = users.get(name), ManagerId = users.get(managerOf.get(name))));
}
update toUpdate;
System.debug('Set Manager on ' + toUpdate.size() + ' users');

Map<String, String> setOf = new Map<String, String>{
    'Ananya Rao' => 'EquipCare_Sales_Executive',
    'Karan Malhotra' => 'EquipCare_Service_Manager',
    'Divya Menon' => 'EquipCare_Inventory_Manager',
    'Rohan Gupta' => 'EquipCare_Executive' };
for (String e : engineers) { setOf.put(e, 'EquipCare_Service_Engineer'); }

Set<String> already = new Set<String>();
for (PermissionSetAssignment a : [SELECT AssigneeId, PermissionSetId FROM PermissionSetAssignment]) {
    already.add(a.AssigneeId + '|' + a.PermissionSetId);
}
List<PermissionSetAssignment> psa = new List<PermissionSetAssignment>();
for (String name : setOf.keySet()) {
    Id uid = users.get(name);
    Id pid = sets.get(setOf.get(name));
    if (uid != null && pid != null && !already.contains(uid + '|' + pid)) {
        psa.add(new PermissionSetAssignment(AssigneeId = uid, PermissionSetId = pid));
    }
}
if (!psa.isEmpty()) { insert psa; }
System.debug('Assigned ' + psa.size() + ' permission sets');

Map<String, String> groupOf = new Map<String, String>{
    'Karan Malhotra' => 'Service_Managers',
    'Divya Menon' => 'Inventory_Managers',
    'Rohan Gupta' => 'Executives' };
for (String e : engineers) { groupOf.put(e, 'Service_Engineers'); }

Set<String> inGroup = new Set<String>();
for (GroupMember m : [SELECT GroupId, UserOrGroupId FROM GroupMember]) {
    inGroup.add(m.UserOrGroupId + '|' + m.GroupId);
}
List<GroupMember> members = new List<GroupMember>();
for (String name : groupOf.keySet()) {
    Id uid = users.get(name);
    Id gid = groups.get(groupOf.get(name));
    if (uid != null && gid != null && !inGroup.contains(uid + '|' + gid)) {
        members.add(new GroupMember(UserOrGroupId = uid, GroupId = gid));
    }
}
if (!members.isEmpty()) { insert members; }
System.debug('Added ' + members.size() + ' group memberships');

for (User u : [SELECT Name, UserRole.Name, Manager.Name, IsActive FROM User
               WHERE Username LIKE '%@equipcare.manaswini.demo' ORDER BY UserRole.Name, Name]) {
    System.debug(u.Name + '  role=' + u.UserRole.Name + '  manager=' + u.Manager.Name
                 + '  active=' + u.IsActive);
}
