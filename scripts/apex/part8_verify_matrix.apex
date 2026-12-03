// Part 8 - read the deployed permission sets back out of the org and print the Step 8.4
// matrix as the org actually sees it. This is the objective half of the proof; Login As
// is the human half.
Map<Id, String> setName = new Map<Id, String>();
for (PermissionSet p : [SELECT Id, Label FROM PermissionSet WHERE Name LIKE 'EquipCare_%']) {
    setName.put(p.Id, p.Label.replace('EquipCare - ', ''));
}
List<String> order = new List<String>{
    'Sales Executive', 'Service Engineer', 'Service Manager', 'Inventory Manager', 'Executive' };

Map<String, Map<String, String>> grid = new Map<String, Map<String, String>>();
for (ObjectPermissions o : [SELECT ParentId, SobjectType, PermissionsCreate, PermissionsRead,
                                   PermissionsEdit, PermissionsDelete, PermissionsViewAllRecords,
                                   PermissionsModifyAllRecords
                            FROM ObjectPermissions WHERE ParentId IN :setName.keySet()]) {
    String code = '';
    if (o.PermissionsCreate) { code += 'C'; }
    if (o.PermissionsRead) { code += 'R'; }
    if (o.PermissionsEdit) { code += 'E'; }
    if (o.PermissionsDelete) { code += 'D'; }
    if (o.PermissionsModifyAllRecords) { code += ' MA'; }
    else if (o.PermissionsViewAllRecords) { code += ' VA'; }
    if (!grid.containsKey(o.SobjectType)) { grid.put(o.SobjectType, new Map<String, String>()); }
    grid.get(o.SobjectType).put(setName.get(o.ParentId), code);
}

System.debug('OBJECT | ' + String.join(order, ' | '));
List<String> objs = new List<String>(grid.keySet());
objs.sort();
for (String o : objs) {
    List<String> cells = new List<String>();
    for (String p : order) {
        String v = grid.get(o).get(p);
        cells.add(String.isBlank(v) ? '-' : v);
    }
    System.debug(o + ' | ' + String.join(cells, ' | '));
}

System.debug('--- financial fields, readable by persona');
Set<String> fin = new Set<String>{
    'Installed_Machine__c.Sale_Value__c', 'Installed_Machine__c.Profit__c',
    'AMC_Contract__c.Annual_Fee__c', 'Service_Part_Usage__c.Total_Cost__c' };
for (FieldPermissions f : [SELECT ParentId, Field, PermissionsRead FROM FieldPermissions
                           WHERE ParentId IN :setName.keySet() AND Field IN :fin
                           ORDER BY Field]) {
    if (f.PermissionsRead) {
        System.debug('  READABLE  ' + f.Field + '  by ' + setName.get(f.ParentId));
    }
}
