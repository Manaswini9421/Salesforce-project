"""Pull field describes for every object in the Part 8 matrix.

The permission set generator needs to know which fields are *permissionable* - Salesforce
rejects a permission set that mentions a master-detail or always-required field, and a
field that is permissionable but left out is simply invisible to the persona. Standard
fields count: granting only the custom ones is what made the engineer's timeline fail.
"""
import json
import os
import subprocess
import sys

OBJECTS = ['Lead', 'Account', 'Contact', 'Opportunity', 'Quote', 'Case',
           'Machine_Model__c', 'Installed_Machine__c', 'AMC_Contract__c',
           'Service_Visit__c', 'Service_Part_Usage__c', 'Machine_Reading__c',
           'Machine_Health__c', 'Maintenance_Plan__c', 'Engineer_Skill__c',
           'Engineer_Allocation__c', 'Spare_Part__c', 'Inventory_Transaction__c']

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'field_describe.json')

result = {}
for obj in OBJECTS:
    proc = subprocess.run(
        ['sf', 'api', 'request', 'rest',
         '/services/data/v62.0/sobjects/%s/describe' % obj,
         '--target-org', 'equipcare'],
        capture_output=True, text=True, shell=True)
    body = proc.stdout
    start = body.find('{')
    if start < 0:
        print('FAILED', obj, proc.stderr[:200], file=sys.stderr)
        continue
    data = json.loads(body[start:])
    result[obj] = [
        {'name': f['name'], 'permissionable': f.get('permissionable', False),
         'updateable': f.get('updateable', False), 'custom': f.get('custom', False),
         'compound': f.get('compoundFieldName') or ''}
        for f in data['fields']
    ]
    n = sum(1 for f in result[obj] if f['permissionable'])
    print('%-26s %3d permissionable of %3d' % (obj, n, len(result[obj])))

with open(OUT, 'w') as fh:
    json.dump(result, fh, indent=1, sort_keys=True)
print('written to', OUT)
