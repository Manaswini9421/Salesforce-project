"""Part 9, Step 9.2 - the EquipCare 360 reports.

Conventions learned the hard way and worth writing down:
  * a custom report type is referenced with a `__c` suffix: Machines_with_Cases__c
  * a column on the base object is  Installed_Machine__c$Field__c
  * a column on a child is          Installed_Machine__c.Relationship__r$Field__c
  * the FILE NAME becomes the report's API name, so it carries no spaces; the display
    name lives in <name>
"""
import io
import os

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))), 'force-app', 'main', 'default')
OUT = os.path.join(ROOT, 'reports', 'EquipCare_360')

M = 'Installed_Machine__c'
AMC = 'Installed_Machine__c.AMC_Contracts__r'
CASES = 'Installed_Machine__c.Cases__r'
VISITS = 'Installed_Machine__c.Service_Visits__r'
HEALTH = 'Installed_Machine__c.Machine_Health_Records__r'
SV = 'Service_Visit__c'
PARTS = 'Service_Visit__c.Part_Usages__r'

REPORTS = [
    dict(api='Upcoming_Warranty_Expiries', name='Upcoming Warranty Expiries',
         description='Machines whose warranty ends inside 90 days. This is the list the scheduled renewal Flow works from.',
         type='Machines_with_AMC_Contracts__c', format='Tabular',
         columns=[(M + '$Machine_Code__c', None), (M + '$Customer__c', None),
                  (M + '$Region__c', None), (M + '$Warranty_End_Date__c', None),
                  (M + '$Warranty_Status__c', None)],
         filters=[(M + '$Warranty_End_Date__c', 'equals', 'NEXT_N_DAYS:90'),
                  (M + '$Warranty_Status__c', 'equals', 'In Warranty')],
         sort=(M + '$Warranty_End_Date__c', 'Asc')),

    dict(api='AMC_Renewals_Due_Next_90_Days', name='AMC Renewals Due (Next 90 Days)',
         description='The renewal pipeline: active AMC contracts ending inside 90 days, grouped by region.',
         type='Machines_with_AMC_Contracts__c', format='Summary',
         group=[(AMC + '$Region__c', 'Asc')],
         columns=[(M + '$Customer__c', None), (M + '$Machine_Code__c', None),
                  (AMC + '$End_Date__c', None), (AMC + '$Annual_Fee__c', 'Sum'),
                  (AMC + '$Renewal_Priority_Score__c', None)],
         filters=[(AMC + '$End_Date__c', 'equals', 'NEXT_N_DAYS:90'),
                  (AMC + '$Status__c', 'equals', 'Active')]),

    dict(api='Machine_Failures_by_Model', name='Machine Failures by Model',
         description='Breakdown Cases in the last 12 months grouped by model, then by machine. Several flagged machines sharing a model points at a batch defect rather than bad luck.',
         type='Machines_with_Cases__c', format='Summary',
         group=[(M + '$Machine_Model__c', 'Asc'), (M + '$Machine_Code__c', 'Asc')],
         columns=[(CASES + '$CaseNumber', None), (CASES + '$Subject', None),
                  (CASES + '$CreatedDate', None), (CASES + '$Status', None)],
         filters=[(CASES + '$Type', 'equals', 'Breakdown'),
                  (CASES + '$CreatedDate', 'equals', 'LAST_N_DAYS:365')]),

    dict(api='Engineer_Performance_and_First_Time_Fix_Rate',
         name='Engineer Performance and First-Time Fix',  # 40-char cap; guide's label is 43
         description='Completed visits per engineer with a First-Time Fix % summary formula. The row-level 1/0 column exists because a summary formula can only combine numbers that are already summaries.',
         type='Machines_with_Service_Visits__c', format='Summary',
         group=[(VISITS + '$Engineer__c', 'Asc')],
         columns=[(M + '$Machine_Code__c', None), (VISITS + '$Name', None),
                  (VISITS + '$Visit_Date__c', None), (VISITS + '$First_Time_Fix__c', None),
                  (VISITS + '$First_Time_Fix_Num__c', 'Sum'),
                  (VISITS + '$Labour_Cost__c', 'Sum')],
         aggregate=('Service_Visit__c.First_Time_Fix_Num__c:SUM / RowCount',
                    'First-Time Fix %'),
         filters=[(VISITS + '$Visit_Status__c', 'equals', 'Completed')]),

    dict(api='Spare_Parts_Consumption_and_Low_Stock',
         name='Spare-Parts Consumption and Low Stock',
         description='What was consumed in the last 90 days, by part, next to what is left on the shelf.',
         type='Service_Visits_with_Parts__c', format='Summary',
         group=[(PARTS + '$Spare_Part__c', 'Asc')],
         columns=[(SV + '$Name', None), (SV + '$Visit_Date__c', None),
                  (PARTS + '$Quantity_Used__c', 'Sum'), (PARTS + '$Total_Cost__c', 'Sum')],
         filters=[(SV + '$Visit_Date__c', 'equals', 'LAST_N_DAYS:90')]),

    dict(api='SLA_Breaches_4_Hour_Escalations', name='SLA Breaches (4-Hour Escalations)',
         description='Cases the 4-hour escalation Flow marked breached, grouped by region then priority. This is the evidence that the escalation actually fires.',
         type='Machines_with_Cases__c', format='Summary',
         group=[(M + '$Region__c', 'Asc'), (CASES + '$Priority', 'Asc')],
         columns=[(CASES + '$CaseNumber', None), (M + '$Machine_Code__c', None),
                  (CASES + '$Subject', None), (CASES + '$CreatedDate', None),
                  (CASES + '$Status', None)],
         filters=[(CASES + '$SLA_Breached__c', 'equals', 'true')]),

    dict(api='Machine_Profitability_Revenue_vs_Cost',
         name='Machine Profitability (Revenue vs Cost)',
         description='AMC revenue against service cost per machine. The financial columns are blank for anyone who is not an admin, Service Manager or Executive - that is the field-level security working, not a fault.',
         type='Machines_with_AMC_Contracts__c', format='Summary',
         group=[(M + '$Machine_Code__c', 'Asc')],
         columns=[(M + '$Customer__c', None), (M + '$Total_AMC_Revenue__c', 'Sum'),
                  (M + '$Total_Parts_Cost__c', 'Sum'), (M + '$Total_Labour_Cost__c', 'Sum'),
                  (M + '$Profit__c', 'Sum')],
         filters=[]),

    dict(api='Machine_Risk_Tiers', name='Machine Risk Tiers',
         description='Health scores bucketed into the same bands the Apex uses: Critical 0-40, Warning 41-70, Healthy 71-100. A bucket needs no field and no deployment, and a report builder can change it without a developer.',
         type='Machines_with_Health__c', format='Summary',
         group=[('BucketField_Risk_Tier', 'Asc')],
         columns=[(M + '$Machine_Code__c', None), (M + '$Customer__c', None),
                  (HEALTH + '$Health_Score__c', None), (HEALTH + '$Risk_Level__c', None)],
         filters=[],
         bucket=dict(name='BucketField_Risk_Tier', label='Risk Tier',
                     source=HEALTH + '$Health_Score__c',
                     ranges=[('Critical', None, '41'),
                             ('Warning', '41', '71'),
                             ('Healthy', '71', None)])),
]


def build(spec):
    lines = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<Report xmlns="http://soap.sforce.com/2006/04/metadata">']

    if spec.get('aggregate'):
        formula, label = spec['aggregate']
        lines += ['    <aggregates>',
                  '        <calculatedFormula>%s</calculatedFormula>' % formula,
                  '        <datatype>percent</datatype>',
                  '        <developerName>FORMULA1</developerName>',
                  '        <downGroupingContext>GRAND_SUMMARY</downGroupingContext>',
                  '        <isActive>true</isActive>',
                  '        <masterLabel>%s</masterLabel>' % label,
                  '        <scale>1</scale>',
                  '    </aggregates>']

    bucket = spec.get('bucket')
    if bucket:
        lines += ['    <buckets>',
                  '        <bucketType>number</bucketType>',
                  '        <developerName>%s</developerName>' % bucket['name'],
                  '        <masterLabel>%s</masterLabel>' % bucket['label'],
                  '        <nullTreatment>z</nullTreatment>',
                  '        <sourceColumnName>%s</sourceColumnName>' % bucket['source']]
        for label, lower, upper in bucket['ranges']:
            lines += ['        <values>', '            <sourceValues>']
            if lower is not None:
                lines += ['                <from>%s</from>' % lower]
            if upper is not None:
                lines += ['                <to>%s</to>' % upper]
            lines += ['            </sourceValues>',
                      '            <value>%s</value>' % label,
                      '        </values>']
        lines += ['    </buckets>']

    for field, agg in spec['columns']:
        lines += ['    <columns>']
        if agg:
            lines += ['        <aggregateTypes>%s</aggregateTypes>' % agg]
        lines += ['        <field>%s</field>' % field,
                  '    </columns>']

    lines += ['    <description>%s</description>' % spec['description']]

    if spec['filters']:
        lines += ['    <filter>']
        for col, op, val in spec['filters']:
            lines += ['        <criteriaItems>',
                      '            <column>%s</column>' % col,
                      '            <operator>%s</operator>' % op,
                      '            <value>%s</value>' % val,
                      '        </criteriaItems>']
        lines += ['    </filter>']

    lines += ['    <format>%s</format>' % spec['format']]

    for field, order in spec.get('group', []):
        lines += ['    <groupingsDown>',
                  '        <dateGranularity>Day</dateGranularity>',
                  '        <field>%s</field>' % field,
                  '        <sortOrder>%s</sortOrder>' % order,
                  '    </groupingsDown>']

    lines += ['    <name>%s</name>' % spec['name'],
              '    <reportType>%s</reportType>' % spec['type']]

    if spec.get('sort'):
        field, order = spec['sort']
        lines += ['    <sortColumn>%s</sortColumn>' % field,
                  '    <sortOrder>%s</sortOrder>' % order]

    date_column = ('Service_Visit__c$Visit_Date__c'
                   if spec['type'] == 'Service_Visits_with_Parts__c'
                   else 'Installed_Machine__c$Commissioning_Date__c')
    lines += ['    <scope>organization</scope>',
              '    <showDetails>true</showDetails>',
              '    <timeFrameFilter>',
              '        <dateColumn>%s</dateColumn>' % date_column,
              '        <interval>INTERVAL_CUSTOM</interval>',
              '    </timeFrameFilter>',
              '</Report>', '']

    path = os.path.join(OUT, spec['api'] + '.report-meta.xml')
    io.open(path, 'w', encoding='utf-8', newline='\n').write('\n'.join(lines))
    return spec['api']


if __name__ == '__main__':
    if not os.path.isdir(OUT):
        os.makedirs(OUT)
    for spec in REPORTS:
        print(build(spec))
