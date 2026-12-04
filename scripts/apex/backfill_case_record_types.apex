// Stamps record types on the Cases that existed before record types did.
// The before-insert trigger handles everything created from now on; this is the one-off.
Map<String, String> typeToRt = new Map<String, String>{
    'Breakdown'              => CaseRecordTypes.BREAKDOWN,
    'Mechanical'             => CaseRecordTypes.BREAKDOWN,
    'Electrical'             => CaseRecordTypes.BREAKDOWN,
    'Electronic'             => CaseRecordTypes.BREAKDOWN,
    'Structural'             => CaseRecordTypes.BREAKDOWN,
    'Preventive Maintenance' => CaseRecordTypes.PREVENTIVE_MAINTENANCE,
    'Quality Review'         => CaseRecordTypes.QUALITY_REVIEW
};

List<Case> toFix = new List<Case>();
for (Case c : [SELECT Id, Type, RecordTypeId FROM Case]) {
    String dev = typeToRt.get(c.Type);
    if (dev == null) { System.debug('No mapping for Type=' + c.Type + ' on ' + c.Id); continue; }
    Id rt = CaseRecordTypes.idFor(dev);
    if (rt != null && c.RecordTypeId != rt) {
        toFix.add(new Case(Id = c.Id, RecordTypeId = rt));
    }
}
update toFix;
System.debug('Stamped ' + toFix.size() + ' cases.');

for (AggregateResult ar : [SELECT RecordType.DeveloperName dn, COUNT(Id) c
                           FROM Case GROUP BY RecordType.DeveloperName]) {
    System.debug(ar.get('dn') + ': ' + ar.get('c'));
}
