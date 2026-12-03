"""Part 9, Step 9.1 - the five Custom Report Types.

Salesforce cannot guess custom relationships, so a CRT names the exact parent-child chain
a report may read. Every join uses an outer join ("A records may or may not have related
B records") so that a machine with no visits still appears in the report.
"""
import io
import os

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))), 'force-app', 'main', 'default')
OUT = os.path.join(ROOT, 'reportTypes')

MACHINE_COLS = [
    'Machine_Code__c', 'Serial_Number__c', 'Customer__c', 'Machine_Model__c',
    'Machine_Type__c', 'Region__c', 'Commissioning_Date__c', 'Warranty_End_Date__c',
    'Warranty_Status__c', 'Health_Status__c', 'Quality_Review_Flag__c',
    'Sale_Value__c', 'Total_AMC_Revenue__c', 'Total_Parts_Cost__c',
    'Total_Labour_Cost__c', 'Profit__c',
]

TYPES = [
    {
        'name': 'Machines_with_AMC_Contracts',
        'label': 'Machines with AMC Contracts',
        'description': 'Installed machines and the AMC contracts on them. Powers the AMC revenue, warranty expiry, renewals due and profitability reports.',
        'base': 'Installed_Machine__c',
        'base_label': 'Installed Machines',
        'children': [('AMC_Contracts__r', 'AMC_Contract__c', 'AMC Contracts', [
            'Name', 'Status__c', 'Start_Date__c', 'End_Date__c', 'Annual_Fee__c',
            'Days_Remaining__c', 'Region__c', 'Renewal_Priority_Score__c'])],
    },
    {
        'name': 'Machines_with_Cases',
        'label': 'Machines with Cases',
        'description': 'Installed machines and their Cases. Powers the failures-by-model and SLA breach reports.',
        'base': 'Installed_Machine__c',
        'base_label': 'Installed Machines',
        'children': [('Cases__r', 'Case', 'Cases', [
            'CaseNumber', 'Subject', 'Type', 'Status', 'Priority', 'Origin',
            'IsClosed', 'CreatedDate', 'ClosedDate',
            'SLA_Breached__c', 'Machine_Model__c'])],
    },
    {
        'name': 'Machines_with_Service_Visits',
        'label': 'Machines with Service Visits',
        'description': 'Installed machines and the visits made to them. Powers engineer performance and first-time fix rate.',
        'base': 'Installed_Machine__c',
        'base_label': 'Installed Machines',
        'children': [('Service_Visits__r', 'Service_Visit__c', 'Service Visits', [
            'Name', 'Visit_Date__c', 'Visit_Status__c', 'Engineer__c',
            'First_Time_Fix__c', 'First_Time_Fix_Num__c', 'Work_Done__c',
            'Labour_Cost__c', 'Parts_Cost__c'])],
    },
    {
        'name': 'Service_Visits_with_Parts',
        'label': 'Service Visits with Parts',
        'description': 'Visits and the spare parts consumed on them. Powers spare-parts consumption and low stock.',
        'base': 'Service_Visit__c',
        'base_label': 'Service Visits',
        'base_cols': ['Name', 'Visit_Date__c', 'Visit_Status__c', 'Engineer__c',
                      'Installed_Machine__c', 'First_Time_Fix__c'],
        'children': [('Part_Usages__r', 'Service_Part_Usage__c', 'Part Usages', [
            'Name', 'Spare_Part__c', 'Quantity_Used__c', 'Unit_Cost_At_Use__c',
            'Total_Cost__c'])],
    },
    {
        'name': 'Machines_with_Health',
        'label': 'Machines with Health',
        'description': 'Installed machines and their current health record. Powers the risk tier chart on the dashboard.',
        'base': 'Installed_Machine__c',
        'base_label': 'Installed Machines',
        'children': [('Machine_Health_Records__r', 'Machine_Health__c', 'Machine Health', [
            'Name', 'Health_Score__c', 'Risk_Level__c', 'Reason__c', 'Last_Assessment__c'])],
    },
]


def section(label, table, fields):
    # A custom report type with no default-checked columns is rejected when a report
    # tries to use it ("invalid report type"), so the first few are checked.
    lines = ['    <sections>']
    for i, f in enumerate(fields):
        lines += ['        <columns>',
                  '            <checkedByDefault>%s</checkedByDefault>' % ('true' if i < 4 else 'false'),
                  '            <field>%s</field>' % f,
                  '            <table>%s</table>' % table,
                  '        </columns>']
    lines += ['        <masterLabel>%s</masterLabel>' % label,
              '    </sections>']
    return lines


def build(spec):
    base = spec['base']
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<ReportType xmlns="http://soap.sforce.com/2006/04/metadata">',
             '    <baseObject>%s</baseObject>' % base,
             '    <category>other</category>',
             '    <deployed>true</deployed>',
             '    <description>%s</description>' % spec['description']]

    for rel, _child, _label, _cols in spec['children']:
        # Inner join on purpose. With an outer join Salesforce evaluates a filter on a
        # child field as "matches OR the child is null", so every parent without a child
        # comes through and the counts are nonsense. These reports are all about the
        # child records, so the parent has to have one.
        lines += ['    <join>',
                  '        <outerJoin>false</outerJoin>',
                  '        <relationship>%s</relationship>' % rel,
                  '    </join>']

    lines += ['    <label>%s</label>' % spec['label']]
    lines += section(spec['base_label'], base, spec.get('base_cols', MACHINE_COLS))
    for rel, child, label, cols in spec['children']:
        # The table on a child column is the full path from the base object, not the bare
        # relationship name: "Could not find table for path" otherwise.
        lines += section(label, base + '.' + rel, cols)
    lines += ['</ReportType>', '']

    path = os.path.join(OUT, spec['name'] + '.reportType-meta.xml')
    io.open(path, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines))
    return os.path.basename(path)


if __name__ == '__main__':
    if not os.path.isdir(OUT):
        os.makedirs(OUT)
    for spec in TYPES:
        print(build(spec))
