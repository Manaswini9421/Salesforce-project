"""Adds the Region and Machine Model filters to the Executive Dashboard.

Dashboard filters are positional: the Nth <dashboardFilterColumns> on a component
maps to the Nth <dashboardFilters> on the dashboard. A component that cannot carry
a filter simply has fewer entries, so the two Case-based components are left out
and the filter skips them.

The column name depends on the report type the component's report uses:
  - a custom report type uses  Installed_Machine__c$Field__c
  - a standard object report uses  Installed_Machine__c.Field__c
"""
import io
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
DASHBOARD = os.path.join(ROOT, 'force-app', 'main', 'default', 'dashboards',
                         'EquipCare_360', 'EquipCare_360_Executive_Dashboard.dashboard-meta.xml')
REPORT_DIR = os.path.join(ROOT, 'force-app', 'main', 'default', 'reports', 'EquipCare_360')

REGIONS = ['Gujarat', 'Maharashtra', 'Rajasthan']
MODELS = ['ABC AirMax 500', 'ABC FlowPump 300', 'ABC HydroPress 750',
          'ABC PrecisionCNC 200', 'ABC VacuDry 400']

# Report types with no route to a machine: the filter cannot reach these.
UNFILTERABLE = set()   # every component now sits on a machine-based report type


def report_type(report_api_name):
    path = os.path.join(REPORT_DIR, report_api_name + '.report-meta.xml')
    text = io.open(path, encoding='utf-8').read()
    return re.search(r'<reportType>([^<]+)</reportType>', text).group(1)


def columns_for(rt):
    """The two filter columns for a report type, or None if it cannot be filtered."""
    if rt in UNFILTERABLE:
        return None
    separator = '.' if rt.startswith('CustomEntity$') else '$'
    return ['Installed_Machine__c%sRegion__c' % separator,
            'Installed_Machine__c%sMachine_Model__c' % separator]


def filter_block(name, values):
    lines = ['    <dashboardFilters>']
    for v in values:
        lines += ['        <dashboardFilterOptions>',
                  '            <operator>equals</operator>',
                  '            <values>%s</values>' % v,
                  '        </dashboardFilterOptions>']
    lines += ['        <name>%s</name>' % name,
              '    </dashboardFilters>']
    return '\n'.join(lines)


def main():
    text = io.open(DASHBOARD, encoding='utf-8').read()

    # Start from a clean slate so the script can be re-run.
    text = re.sub(r'[ \t]*<dashboardFilters>.*?</dashboardFilters>\n', '', text, flags=re.S)
    text = re.sub(r'[ \t]*<dashboardFilterColumns>.*?</dashboardFilterColumns>\n', '',
                  text, flags=re.S)

    filters = filter_block('Region', REGIONS) + '\n' + filter_block('Machine Model', MODELS)
    text = text.replace('    <dashboardType>', filters + '\n    <dashboardType>', 1)

    # Insert the per-component columns straight after <componentType>.
    out, filtered, skipped = [], 0, 0
    for block in re.split(r'(?=            <componentType>)', text):
        match = re.search(r'<report>EquipCare_360/([^<]+)</report>', block)
        if match:
            cols = columns_for(report_type(match.group(1)))
            if cols:
                entries = '\n'.join(
                    '            <dashboardFilterColumns>\n'
                    '                <column>%s</column>\n'
                    '            </dashboardFilterColumns>' % c for c in cols)
                block = re.sub(r'(            <componentType>[^<]+</componentType>\n)',
                               r'\1' + entries + '\n', block, count=1)
                filtered += 1
            else:
                skipped += 1
        out.append(block)

    io.open(DASHBOARD, 'w', encoding='utf-8', newline='\n').write(''.join(out))
    print('Two filters added. %d components filtered, %d left alone.' % (filtered, skipped))


if __name__ == '__main__':
    main()
