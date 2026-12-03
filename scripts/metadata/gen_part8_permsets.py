"""Part 8, Step 8.4 - generate the five persona permission sets from the guide's matrix.

Every persona user gets the stock "Minimum Access - Salesforce" profile, which grants
almost nothing, and exactly one permission set that grants their job. No profile is ever
cloned: permission sets are additive, auditable one at a time, and can be changed without
touching anyone else.

Access codes per object: c r e d, plus "va" (View All records) and "ma" (Modify All
records). An empty string means no access at all.
"""
import io
import json
import os

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))), 'force-app', 'main', 'default')
OBJECTS = os.path.join(ROOT, 'objects')
OUT = os.path.join(ROOT, 'permissionsets')

PERSONAS = [
    ('EquipCare_Sales_Executive', 'EquipCare - Sales Executive',
     'Sales persona: full CRUD on Leads, Accounts, Opportunities and Quotes, read on '
     'machines, nothing on Service Visits or Inventory.'),
    ('EquipCare_Service_Engineer', 'EquipCare - Service Engineer',
     'Engineer persona: works their own Cases and Service Visits, reads machines and '
     'parts, sees no AMC pricing and none of the financial fields.'),
    ('EquipCare_Service_Manager', 'EquipCare - Service Manager',
     'Service manager persona: Modify All on Cases and Allocations, edits visits, '
     'read-only on Spare Part pricing, edits Quotes so approvals work.'),
    ('EquipCare_Inventory_Manager', 'EquipCare - Inventory Manager',
     'Inventory persona: full CRUD on Spare Parts and Inventory Transactions, read-only '
     'on visits, no Sales objects.'),
    ('EquipCare_Executive', 'EquipCare - Executive',
     'Executive persona: Read plus View All everywhere, and no Create, Edit or Delete. '
     'View All on an object is not the dangerous View All Data system permission.'),
]
KEYS = ['sales', 'eng', 'mgr', 'inv', 'exec']

# object -> access per persona, in KEYS order. Straight from the Step 8.4 matrix.
MATRIX = {
    'Lead':                     ['cred', '',     '',        '',     'r+va'],
    'Account':                  ['cred', 'r',    'r',       'r',    'r+va'],
    'Contact':                  ['cred', 'r',    'r',       '',     'r+va'],
    'Opportunity':              ['cred', '',     'r',       '',     'r+va'],
    'Quote':                    ['cred', '',     're',      '',     'r+va'],
    'Case':                     ['',     're',   'cred+ma', '',     'r+va'],
    'Machine_Model__c':         ['r',    'r',    'r',       'r',    'r+va'],
    'Installed_Machine__c':     ['r',    'r',    're+va',   'r',    'r+va'],
    'AMC_Contract__c':          ['r',    '',     'r',       '',     'r+va'],
    'Service_Visit__c':         ['',     'cre',  'cred',    'r',    'r+va'],
    'Service_Part_Usage__c':    ['',     'cr',   'cred',    'r',    'r+va'],
    'Machine_Reading__c':       ['r',    'r',    'cr',      '',     'r+va'],
    'Machine_Health__c':        ['r',    'r',    'r',       '',     'r+va'],
    'Maintenance_Plan__c':      ['',     'r',    'cred',    '',     'r+va'],
    'Engineer_Skill__c':        ['',     '',     'cred',    '',     'r+va'],
    'Engineer_Allocation__c':   ['',     'r',    'cred+ma', '',     'r+va'],
    'Spare_Part__c':            ['',     'r',    'r',       'cred', 'r+va'],
    'Inventory_Transaction__c': ['',     '',     'r',       'cred', 'r+va'],
}

# The five (eight, counting the derived ones) financial fields from Part 2. Part 8 opens
# them to the Service Manager and the Executive; everyone else stays blind to margin.
FINANCIAL = {
    'Installed_Machine__c.Sale_Value__c',
    'Installed_Machine__c.Total_Labour_Cost__c',
    'Installed_Machine__c.Total_Parts_Cost__c',
    'Installed_Machine__c.Total_AMC_Revenue__c',
    'Installed_Machine__c.Profit__c',
    'AMC_Contract__c.Annual_Fee__c',
    'Service_Part_Usage__c.Unit_Cost_At_Use__c',
    'Service_Part_Usage__c.Total_Cost__c',
}
FINANCIAL_OK = {'mgr', 'exec'}

# Controllers each persona's screens call. Services and triggers need no entry: they are
# reached through a controller or run as the system.
CLASSES = {
    'sales': ['MachineTimelineController', 'MachineHealthController', 'MachineLookupController'],
    'eng':   ['MachineTimelineController', 'MachineHealthController', 'MachineLookupController',
              'SparePartsController'],
    'mgr':   ['MachineTimelineController', 'MachineHealthController', 'MachineLookupController',
              'EngineerAssignmentController', 'SparePartsController'],
    'inv':   ['MachineTimelineController', 'MachineHealthController', 'MachineLookupController',
              'SparePartsController'],
    'exec':  ['MachineTimelineController', 'MachineHealthController', 'MachineLookupController'],
}

# Custom tabs only; standard tabs come from the app itself.
CUSTOM_TABS = {
    'Installed_Machine__c', 'Machine_Model__c', 'AMC_Contract__c', 'Service_Visit__c',
    'Engineer_Allocation__c', 'Machine_Health__c', 'Machine_Reading__c', 'Spare_Part__c',
    'Inventory_Transaction__c', 'Maintenance_Plan__c', 'Engineer_Skill__c',
    'Service_Part_Usage__c',
}
EXTRA_TABS = {
    'mgr': ['Service_Control_Room'],
    'inv': ['Inventory_Desk'],
}

# LightningExperienceUser is not optional: "Minimum Access - Salesforce" does not grant it,
# and without it a persona lands on "Lightning Experience is enabled for your organization,
# but not yet for you" the moment you log in as them.
BASE_PERMS = ['LightningExperienceUser', 'RunReports', 'ViewPublicReports', 'ViewPublicDashboards']
EXTRA_PERMS = {'mgr': ['CreateCustomizeReports'], 'exec': ['CreateCustomizeReports']}

# Step 8.7 hardening.
CUSTOM_PERMISSIONS = {'mgr': ['Simulate_IoT_Readings']}


DESCRIBE = json.load(io.open(
    os.path.join(os.path.dirname(os.path.abspath(__file__)), 'field_describe.json'),
    encoding='utf-8'))


def scan_fields(obj):
    """Return (editable, readonly) field names, straight from the org's own describe.

    Only `permissionable` fields may appear in a permission set: master-detail and
    always-required fields are rejected outright. Equally important, a permissionable
    field that is simply LEFT OUT is invisible to the persona - and because the standard
    fields on Case, Account and Opportunity are permissionable too, granting only the
    custom ones is what made every WITH USER_MODE query fail with the opaque
    "Variable does not exist: tmpVar1".
    """
    editable, readonly = [], []
    for f in DESCRIBE.get(obj, []):
        if not f['permissionable']:
            continue
        # Components of a compound field (BillingStreet, BillingPostalCode and the rest
        # of BillingAddress) describe as permissionable but cannot be named individually:
        # "Invalid field permission field name". Access follows the parent compound field.
        if f.get('compound'):
            continue
        (editable if f['updateable'] else readonly).append(f['name'])
    return sorted(editable), sorted(readonly)


def build(api, label, description, key):
    idx = KEYS.index(key)
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<PermissionSet xmlns="http://soap.sforce.com/2006/04/metadata">',
             '    <applicationVisibilities>',
             '        <application>EquipCare_360</application>',
             '        <visible>true</visible>',
             '    </applicationVisibilities>']

    for cls in sorted(CLASSES[key]):
        lines += ['    <classAccesses>',
                  '        <apexClass>%s</apexClass>' % cls,
                  '        <enabled>true</enabled>',
                  '    </classAccesses>']

    # Step 8.7 - only the Service Manager may log a simulated reading. The admin gets it
    # through the separate EquipCare - Demo Simulation set, because System Administrator
    # does not receive custom permissions automatically.
    if key in CUSTOM_PERMISSIONS:
        for perm in CUSTOM_PERMISSIONS[key]:
            lines += ['    <customPermissions>',
                      '        <enabled>true</enabled>',
                      '        <name>%s</name>' % perm,
                      '    </customPermissions>']

    lines += ['    <description>%s</description>' % description,
              '    <hasActivationRequired>false</hasActivationRequired>',
              '    <label>%s</label>' % label]

    # The schema is a sequence: every fieldPermissions element must come before the
    # first objectPermissions, not interleaved object by object.
    field_lines, object_lines = [], []
    for obj in sorted(MATRIX):
        access = MATRIX[obj][idx]
        if not access:
            continue
        perms = access.split('+')[0]
        flags = access.split('+')[1:]
        editable_fields, readonly_fields = scan_fields(obj)
        can_edit = 'e' in perms or 'c' in perms

        for field in sorted(editable_fields + readonly_fields):
            full = '%s.%s' % (obj, field)
            allowed = full not in FINANCIAL or key in FINANCIAL_OK
            edit = can_edit and allowed and field in editable_fields
            field_lines += ['    <fieldPermissions>',
                            '        <editable>%s</editable>' % str(edit).lower(),
                            '        <field>%s</field>' % full,
                            '        <readable>%s</readable>' % str(allowed).lower(),
                            '    </fieldPermissions>']

        object_lines += ['    <objectPermissions>',
                         '        <allowCreate>%s</allowCreate>' % str('c' in perms).lower(),
                         '        <allowDelete>%s</allowDelete>' % str('d' in perms).lower(),
                         '        <allowEdit>%s</allowEdit>' % str('e' in perms).lower(),
                         '        <allowRead>%s</allowRead>' % str('r' in perms).lower(),
                         '        <modifyAllRecords>%s</modifyAllRecords>' % str('ma' in flags).lower(),
                         '        <object>%s</object>' % obj,
                         '        <viewAllRecords>%s</viewAllRecords>' % str(
                             ('va' in flags) or ('ma' in flags)).lower(),
                         '    </objectPermissions>']

    lines += field_lines + object_lines

    tabs = sorted(o for o in MATRIX if o in CUSTOM_TABS and MATRIX[o][idx])
    for tab in tabs + EXTRA_TABS.get(key, []):
        lines += ['    <tabSettings>',
                  '        <tab>%s</tab>' % tab,
                  '        <visibility>Visible</visibility>',
                  '    </tabSettings>']

    for perm in BASE_PERMS + EXTRA_PERMS.get(key, []):
        lines += ['    <userPermissions>',
                  '        <enabled>true</enabled>',
                  '        <name>%s</name>' % perm,
                  '    </userPermissions>']

    lines += ['</PermissionSet>', '']
    path = os.path.join(OUT, api + '.permissionset-meta.xml')
    io.open(path, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines))
    return path


if __name__ == '__main__':
    for (api, label, desc), key in zip(PERSONAS, KEYS):
        print(os.path.basename(build(api, label, desc, key)))
