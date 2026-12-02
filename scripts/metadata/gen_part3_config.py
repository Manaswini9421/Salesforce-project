#!/usr/bin/env python3
"""Generate EquipCare 360 Part 3 metadata: validation rules, list views,
compact layout. Page layouts and Lightning pages are handled separately."""
import os

ROOT = r"C:\Users\manas\OneDrive\Desktop\sfproject\force-app\main\default"
HDR = '<?xml version="1.0" encoding="UTF-8"?>\n'


def w(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


# ------------------------------------------------------------ validation rules
# (object, rule name, error condition formula, error display field, message)
READING_RANGE = (
    "OR(\n"
    "  AND(NOT(ISBLANK(Temperature__c)),  OR(Temperature__c < -50, Temperature__c > 300)),\n"
    "  AND(NOT(ISBLANK(Vibration__c)),    OR(Vibration__c < 0, Vibration__c > 100)),\n"
    "  AND(NOT(ISBLANK(Operating_Hours__c)), Operating_Hours__c < 0)\n"
    ")"
)

RULES = [
    ("AMC_Contract__c", "End_Date_After_Start_Date",
     "End_Date__c < Start_Date__c",
     "End_Date__c", "End Date cannot be before Start Date."),

    ("Service_Part_Usage__c", "Quantity_Must_Be_Positive",
     "Quantity_Used__c <= 0",
     "Quantity_Used__c", "Quantity used must be greater than 0."),

    ("Installed_Machine__c", "Machine_Code_Format",
     'AND(NOT(ISBLANK(Machine_Code__c)), NOT(REGEX(Machine_Code__c, "EQ-[0-9]{4,}")))',
     "Machine_Code__c", "Machine Code must look like EQ-1001."),

    ("Machine_Reading__c", "Reading_In_Valid_Range",
     READING_RANGE,
     None, "Reading is outside the possible sensor range."),

    ("Spare_Part__c", "No_Negative_Stock",
     "OR(Available_Quantity__c < 0, Reorder_Level__c < 0)",
     "Available_Quantity__c", "Stock and reorder level cannot be negative."),

    ("Engineer_Skill__c", "Skill_Level_1_to_5",
     "OR(Skill_Level__c < 1, Skill_Level__c > 5)",
     "Skill_Level__c", "Skill level must be between 1 and 5."),

    ("Service_Visit__c", "Completed_Needs_Work_Notes",
     'AND(ISPICKVAL(Visit_Status__c, "Completed"), ISBLANK(Work_Done__c))',
     "Work_Done__c", "Describe the work done before completing the visit."),

    ("Case", "Breakdown_Needs_Machine",
     'AND(ISPICKVAL(Type, "Breakdown"), ISBLANK(Installed_Machine__c))',
     "Installed_Machine__c", "Select the machine that broke down."),
]

for obj, name, formula, field, message in RULES:
    display = f"    <errorDisplayField>{field}</errorDisplayField>\n" if field else ""
    w(os.path.join(ROOT, "objects", obj, "validationRules",
                   f"{name}.validationRule-meta.xml"),
      HDR + '<ValidationRule xmlns="http://soap.sforce.com/2006/04/metadata">\n'
      f"    <fullName>{name}</fullName>\n"
      "    <active>true</active>\n"
      f"    <errorConditionFormula>{esc(formula)}</errorConditionFormula>\n"
      + display +
      f"    <errorMessage>{esc(message)}</errorMessage>\n"
      "</ValidationRule>\n")

# ---------------------------------------------------------------- list views
def listview(obj, api, label, columns, filters=None, scope="Everything",
             queue=None, logic=None):
    cols = "".join(f"    <columns>{c}</columns>\n" for c in columns)
    flt = ""
    for f, op, v in (filters or []):
        val = f"        <value>{esc(str(v))}</value>\n" if v is not None else ""
        flt += (f"    <filters>\n        <field>{f}</field>\n"
                f"        <operation>{op}</operation>\n{val}    </filters>\n")
    q = f"    <queue>{queue}</queue>\n" if queue else ""
    bl = f"    <booleanFilter>{logic}</booleanFilter>\n" if logic else ""
    w(os.path.join(ROOT, "objects", obj, "listViews", f"{api}.listView-meta.xml"),
      HDR + '<ListView xmlns="http://soap.sforce.com/2006/04/metadata">\n'
      f"    <fullName>{api}</fullName>\n" + bl + cols +
      f"    <filterScope>{scope}</filterScope>\n" + flt +
      f"    <label>{esc(label)}</label>\n" + q + "</ListView>\n")


listview("AMC_Contract__c", "AMC_Expiring_in_90_Days", "AMC Expiring in 90 Days",
         ["NAME", "Installed_Machine__c", "End_Date__c", "Days_Remaining__c",
          "Status__c", "Annual_Fee__c"],
         [("Status__c", "equals", "Active"),
          ("Days_Remaining__c", "lessOrEqual", "90")])

listview("Installed_Machine__c", "Machines_At_Risk", "Machines At Risk",
         ["NAME", "Machine_Code__c", "Customer__c", "Machine_Type__c",
          "Health_Status__c", "Warranty_Status__c"],
         [("Health_Status__c", "notEqual", "Healthy")])

listview("Installed_Machine__c", "Quality_Flagged", "Quality Flagged",
         ["NAME", "Machine_Code__c", "Customer__c", "Machine_Model__c",
          "Health_Status__c", "Quality_Review_Flag__c"],
         [("Quality_Review_Flag__c", "equals", "1")])

listview("Spare_Part__c", "Low_Stock", "Low Stock",
         ["NAME", "Part_Code__c", "Available_Quantity__c", "Reorder_Level__c",
          "Unit_Cost__c", "Low_Stock__c"],
         [("Low_Stock__c", "equals", "1")])

# Owner = the Unassigned Service Cases queue. filterScope Queue is the
# supported way to express "owned by this queue".
listview("Case", "Unassigned_Cases", "Unassigned Cases",
         ["CASES.CASE_NUMBER", "CASES.SUBJECT", "CASES.TYPE", "CASES.STATUS",
          "CASES.PRIORITY", "CASES.CREATED_DATE"],
         scope="Queue", queue="Unassigned_Service_Cases")

# ------------------------------------------------------------- compact layout
w(os.path.join(ROOT, "objects", "Installed_Machine__c", "compactLayouts",
               "Installed_Machine_Compact.compactLayout-meta.xml"),
  HDR + '<CompactLayout xmlns="http://soap.sforce.com/2006/04/metadata">\n'
  "    <fullName>Installed_Machine_Compact</fullName>\n"
  "    <fields>Machine_Code__c</fields>\n"
  "    <fields>Customer__c</fields>\n"
  "    <fields>Health_Status__c</fields>\n"
  "    <fields>Warranty_Status__c</fields>\n"
  "    <label>Installed Machine Compact</label>\n"
  "</CompactLayout>\n")

print("validation rules:", len(RULES))
print("list views      : 5")
print("compact layouts : 1")
