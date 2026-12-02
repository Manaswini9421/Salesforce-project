#!/usr/bin/env python3
"""Generate EquipCare 360 Part 2 metadata (objects, fields, tabs, CMT, GVS)."""
import os, shutil

ROOT = r"C:\Users\manas\OneDrive\Desktop\sfproject\force-app\main\default"
HDR = '<?xml version="1.0" encoding="UTF-8"?>\n'

def w(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)

def esc(s):
    return (s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
             .replace('"', "&quot;"))

# ---------------------------------------------------------------- value sets
GVS = {
    "Machine_Types": ("Machine Types",
        ["Air Compressor", "CNC Machine", "Hydraulic Press",
         "Industrial Pump", "Vacuum Dryer"]),
    "Regions": ("Regions", ["Gujarat", "Maharashtra", "Rajasthan"]),
}
for api, (lbl, vals) in GVS.items():
    body = "".join(
        f"    <customValue>\n        <fullName>{esc(v)}</fullName>\n"
        f"        <default>false</default>\n        <label>{esc(v)}</label>\n"
        f"    </customValue>\n" for v in vals)
    w(os.path.join(ROOT, "globalValueSets", f"{api}.globalValueSet-meta.xml"),
      HDR + '<GlobalValueSet xmlns="http://soap.sforce.com/2006/04/metadata">\n'
      + body + f"    <masterLabel>{lbl}</masterLabel>\n    <sorted>false</sorted>\n"
      "</GlobalValueSet>\n")

# ---------------------------------------------------------------- field XML
def field(api, label, **k):
    """Build one CustomField XML body."""
    t = k["type"]
    L = [f"    <fullName>{api}</fullName>"]
    if k.get("externalId"):
        L.append("    <externalId>true</externalId>")
    if k.get("trackHistory"):
        L.append("    <trackHistory>true</trackHistory>")
    L.append(f"    <label>{esc(label)}</label>")

    if t == "Text":
        L.append(f"    <length>{k['length']}</length>")
        L.append(f"    <required>{str(k.get('required', False)).lower()}</required>")
        L.append("    <type>Text</type>")
        L.append(f"    <unique>{str(k.get('unique', False)).lower()}</unique>")
        if k.get("unique"):
            L.append("    <caseSensitive>false</caseSensitive>")
    elif t == "LongTextArea":
        L.append(f"    <length>{k['length']}</length>")
        L.append("    <type>LongTextArea</type>")
        L.append("    <visibleLines>5</visibleLines>")
    elif t == "Checkbox":
        L.append(f"    <defaultValue>{str(k.get('default', False)).lower()}</defaultValue>")
        L.append("    <type>Checkbox</type>")
    elif t in ("Number", "Currency"):
        if "default" in k:
            L.append(f"    <defaultValue>{k['default']}</defaultValue>")
        L.append(f"    <precision>{k['precision']}</precision>")
        L.append(f"    <required>{str(k.get('required', False)).lower()}</required>")
        L.append(f"    <scale>{k['scale']}</scale>")
        L.append(f"    <type>{t}</type>")
        if t == "Number":
            L.append(f"    <unique>{str(k.get('unique', False)).lower()}</unique>")
    elif t in ("Date", "DateTime"):
        if "default" in k:
            L.append(f"    <defaultValue>{k['default']}</defaultValue>")
        L.append(f"    <required>{str(k.get('required', False)).lower()}</required>")
        L.append(f"    <type>{t}</type>")
    elif t == "AutoNumber":
        L.append(f"    <displayFormat>{k['format']}</displayFormat>")
        L.append("    <externalId>false</externalId>")
        L.append(f"    <startingNumber>{k.get('start', 1)}</startingNumber>")
        L.append("    <type>AutoNumber</type>")
    elif t == "Picklist":
        L.append(f"    <required>{str(k.get('required', False)).lower()}</required>")
        L.append("    <type>Picklist</type>")
        if "gvs" in k:
            L.append("    <valueSet>\n        <restricted>true</restricted>\n"
                     f"        <valueSetName>{k['gvs']}</valueSetName>\n    </valueSet>")
        else:
            vals = "".join(
                f"                <value>\n                    <fullName>{esc(v)}</fullName>\n"
                f"                    <default>{str(v == k.get('default')).lower()}</default>\n"
                f"                    <label>{esc(v)}</label>\n                </value>\n"
                for v in k["values"])
            L.append("    <valueSet>\n        <restricted>true</restricted>\n"
                     "        <valueSetDefinition>\n            <sorted>false</sorted>\n"
                     + vals + "        </valueSetDefinition>\n    </valueSet>")
    elif t == "Lookup":
        L.append(f"    <deleteConstraint>{k.get('deleteConstraint', 'SetNull')}</deleteConstraint>")
        L.append(f"    <referenceTo>{k['refTo']}</referenceTo>")
        L.append(f"    <relationshipLabel>{esc(k['relLabel'])}</relationshipLabel>")
        L.append(f"    <relationshipName>{k['relName']}</relationshipName>")
        L.append(f"    <required>{str(k.get('required', False)).lower()}</required>")
        L.append("    <type>Lookup</type>")
    elif t == "MasterDetail":
        L.append(f"    <referenceTo>{k['refTo']}</referenceTo>")
        L.append(f"    <relationshipLabel>{esc(k['relLabel'])}</relationshipLabel>")
        L.append(f"    <relationshipName>{k['relName']}</relationshipName>")
        L.append(f"    <relationshipOrder>{k.get('order', 0)}</relationshipOrder>")
        L.append("    <reparentableMasterDetail>false</reparentableMasterDetail>")
        L.append("    <type>MasterDetail</type>")
        L.append("    <writeRequiresMasterRead>false</writeRequiresMasterRead>")
    elif t == "Formula":
        L.append(f"    <formula>{esc(k['formula'])}</formula>")
        L.append(f"    <formulaTreatBlanksAs>{k.get('blanks', 'BlankAsZero')}</formulaTreatBlanksAs>")
        if k["returns"] in ("Currency", "Number", "Percent"):
            L.append(f"    <precision>{k.get('precision', 18)}</precision>")
            L.append(f"    <scale>{k.get('scale', 2)}</scale>")
        L.append("    <required>false</required>")
        L.append(f"    <type>{k['returns']}</type>")
    elif t == "Summary":
        L.append(f"    <summarizedField>{k['sumField']}</summarizedField>")
        L.append(f"    <summaryForeignKey>{k['fk']}</summaryForeignKey>")
        L.append(f"    <summaryOperation>{k.get('op', 'sum')}</summaryOperation>")
        L.append("    <type>Summary</type>")
    else:
        raise ValueError(t)
    return HDR + '<CustomField xmlns="http://soap.sforce.com/2006/04/metadata">\n' \
         + "\n".join(L) + "\n</CustomField>\n"

# fields that must NOT get explicit FLS (always visible / not permissionable)
NO_FLS = {"MasterDetail"}
READ_ONLY = {"Formula", "Summary", "AutoNumber"}

ALL_FIELDS = []   # (object, api, type, required, locked)

def emit(obj, api, label, locked=False, **k):
    w(os.path.join(ROOT, "objects", obj, "fields", f"{api}.field-meta.xml"),
      field(api, label, **k))
    ALL_FIELDS.append((obj, api, k["type"], k.get("required", False), locked))

def obj_xml(label, plural, name_type, name_label, fmt=None,
            reports=True, search=True, history=False, activities=False,
            sharing="ReadWrite", compact=None, searchFields=None,
            recordPage=None):
    if name_type == "AutoNumber":
        nf = ("    <nameField>\n"
              f"        <displayFormat>{fmt}</displayFormat>\n"
              f"        <label>{esc(name_label)}</label>\n"
              "        <type>AutoNumber</type>\n    </nameField>\n")
    else:
        nf = ("    <nameField>\n"
              f"        <label>{esc(name_label)}</label>\n"
              "        <type>Text</type>\n    </nameField>\n")
    override = ""
    if recordPage:
        override = ("    <actionOverrides>\n"
                    "        <actionName>View</actionName>\n"
                    f"        <content>{recordPage}</content>\n"
                    "        <formFactor>Large</formFactor>\n"
                    "        <skipRecordTypeSelect>false</skipRecordTypeSelect>\n"
                    "        <type>Flexipage</type>\n"
                    "    </actionOverrides>\n")
    return (HDR + '<CustomObject xmlns="http://soap.sforce.com/2006/04/metadata">\n'
        + override +
        "    <allowInChatterGroups>false</allowInChatterGroups>\n"
        + (f"    <compactLayoutAssignment>{compact}</compactLayoutAssignment>\n"
           if compact else "")
        + "    <deploymentStatus>Deployed</deploymentStatus>\n"
        f"    <enableActivities>{str(activities).lower()}</enableActivities>\n"
        "    <enableBulkApi>true</enableBulkApi>\n"
        "    <enableFeeds>false</enableFeeds>\n"
        f"    <enableHistory>{str(history).lower()}</enableHistory>\n"
        f"    <enableReports>{str(reports).lower()}</enableReports>\n"
        f"    <enableSearch>{str(search).lower()}</enableSearch>\n"
        "    <enableSharing>true</enableSharing>\n"
        "    <enableStreamingApi>true</enableStreamingApi>\n"
        f"    <label>{esc(label)}</label>\n"
        + nf +
        f"    <pluralLabel>{esc(plural)}</pluralLabel>\n"
        + ("    <searchLayouts>\n" + "".join(
            f"        <searchResultsAdditionalFields>{f}</searchResultsAdditionalFields>\n"
            for f in searchFields) + "    </searchLayouts>\n" if searchFields else "")
        + f"    <sharingModel>{sharing}</sharingModel>\n"
        "    <visibility>Public</visibility>\n"
        "</CustomObject>\n")

def obj(name, **k):
    w(os.path.join(ROOT, "objects", name, f"{name}.object-meta.xml"), obj_xml(**k))

# ================================================================ ACCOUNT
emit("Account", "Region__c", "Region", type="Picklist", gvs="Regions")
emit("Account", "Account_Code__c", "Account Code", type="Text", length=20,
     unique=True, externalId=True)

# ================================================================ MACHINE MODEL
obj("Machine_Model__c", label="Machine Model", plural="Machine Models",
    name_type="Text", name_label="Model Name")
emit("Machine_Model__c", "Model_Code__c", "Model Code", type="Text", length=20,
     unique=True, externalId=True)
emit("Machine_Model__c", "Machine_Type__c", "Machine Type", type="Picklist",
     gvs="Machine_Types", required=True)
emit("Machine_Model__c", "Base_Price__c", "Base Price", type="Currency",
     precision=14, scale=2)
emit("Machine_Model__c", "Warranty_Months__c", "Warranty Months", type="Number",
     precision=3, scale=0, default=12, required=True)

# ================================================================ SPARE PART
obj("Spare_Part__c", label="Spare Part", plural="Spare Parts",
    name_type="Text", name_label="Part Name", history=True, activities=True,
    searchFields=["Part_Code__c", "Available_Quantity__c"])
emit("Spare_Part__c", "Part_Code__c", "Part Code", type="Text", length=30,
     unique=True, externalId=True)
emit("Spare_Part__c", "Available_Quantity__c", "Available Quantity", type="Number",
     precision=8, scale=0, default=0, trackHistory=True)
emit("Spare_Part__c", "Reorder_Level__c", "Reorder Level", type="Number",
     precision=8, scale=0)
emit("Spare_Part__c", "Unit_Cost__c", "Unit Cost", type="Currency",
     precision=12, scale=2)
emit("Spare_Part__c", "Low_Stock__c", "Low Stock", type="Formula",
     returns="Checkbox", formula="Available_Quantity__c <= Reorder_Level__c")

# ================================================================ INSTALLED MACHINE
obj("Installed_Machine__c", label="Installed Machine", plural="Installed Machines",
    name_type="AutoNumber", name_label="Machine Number", fmt="IM-{0000}",
    history=True, activities=True, compact="Installed_Machine_Compact",
    searchFields=["Machine_Code__c", "Customer__c", "Health_Status__c"],
    recordPage="Installed_Machine_Page")
IM = "Installed_Machine__c"
emit(IM, "Machine_Code__c", "Machine Code", type="Text", length=20,
     unique=True, externalId=True)
emit(IM, "Machine_Seq__c", "Machine Sequence", type="AutoNumber",
     format="{0000}", start=2001)
emit(IM, "Serial_Number__c", "Serial Number", type="Text", length=50)
emit(IM, "Customer__c", "Customer", type="Lookup", refTo="Account",
     relName="Installed_Machines", relLabel="Installed Machines",
     deleteConstraint="Restrict", trackHistory=True)
emit(IM, "Machine_Model__c", "Machine Model", type="Lookup", refTo="Machine_Model__c",
     relName="Installed_Machines", relLabel="Installed Machines", required=True,
     deleteConstraint="Restrict")
emit(IM, "Commissioning_Date__c", "Commissioning Date", type="Date", trackHistory=True)
emit(IM, "Warranty_End_Date__c", "Warranty End Date", type="Formula", returns="Date",
     blanks="BlankAsBlank",
     formula="IF(OR(ISBLANK(Commissioning_Date__c), ISBLANK(Machine_Model__r.Warranty_Months__c)), "
             "NULL, ADDMONTHS(Commissioning_Date__c, Machine_Model__r.Warranty_Months__c) - 1)")
emit(IM, "Warranty_Status__c", "Warranty Status", type="Formula", returns="Text",
     blanks="BlankAsBlank",
     formula='IF(ISBLANK(Warranty_End_Date__c), "Not Commissioned", '
             'IF(Warranty_End_Date__c >= TODAY(), "In Warranty", "Expired"))')
emit(IM, "Health_Status__c", "Health Status", type="Picklist",
     values=["Healthy", "Warning", "Critical"], default="Healthy", trackHistory=True)
emit(IM, "Quality_Review_Flag__c", "Quality Review Flag", type="Checkbox",
     trackHistory=True)
emit(IM, "Warranty_Renewal_Opp_Created__c", "Warranty Renewal Opp Created",
     type="Checkbox")
emit(IM, "Machine_Type__c", "Machine Type", type="Formula", returns="Text",
     formula="TEXT(Machine_Model__r.Machine_Type__c)")
emit(IM, "Region__c", "Region", type="Formula", returns="Text",
     formula="TEXT(Customer__r.Region__c)")
emit(IM, "Sale_Value__c", "Sale Value", type="Currency", precision=14, scale=2,
     locked=True)
emit(IM, "Total_Parts_Cost__c", "Total Parts Cost", type="Currency",
     precision=14, scale=2, locked=True)
emit(IM, "Total_AMC_Revenue__c", "Total AMC Revenue", type="Currency",
     precision=14, scale=2, locked=True)

# ================================================================ AMC CONTRACT
obj("AMC_Contract__c", label="AMC Contract", plural="AMC Contracts",
    name_type="AutoNumber", name_label="AMC Number", fmt="AMC-{0000}",
    history=True, activities=True)
AM = "AMC_Contract__c"
emit(AM, "Installed_Machine__c", "Installed Machine", type="Lookup", refTo=IM,
     relName="AMC_Contracts", relLabel="AMC Contracts", required=True,
     deleteConstraint="Restrict")
emit(AM, "Start_Date__c", "Start Date", type="Date", required=True)
emit(AM, "End_Date__c", "End Date", type="Date", required=True, trackHistory=True)
emit(AM, "Annual_Fee__c", "Annual Fee", type="Currency", precision=14, scale=2,
     locked=True, trackHistory=True)
emit(AM, "Status__c", "Status", type="Picklist",
     values=["Draft", "Active", "Expired", "Renewed", "Cancelled"],
     default="Active", trackHistory=True)
emit(AM, "Days_Remaining__c", "Days Remaining", type="Formula", returns="Number",
     precision=18, scale=0, formula="End_Date__c - TODAY()")
emit(AM, "Renewal_Opp_Created__c", "Renewal Opp Created", type="Checkbox")
emit(AM, "Renewal_Priority_Score__c", "Renewal Priority Score", type="Number",
     precision=5, scale=0)
emit(AM, "Region__c", "Region", type="Formula", returns="Text",
     formula="TEXT(Installed_Machine__r.Customer__r.Region__c)")

# ================================================================ MAINTENANCE PLAN
obj("Maintenance_Plan__c", label="Maintenance Plan", plural="Maintenance Plans",
    name_type="AutoNumber", name_label="Plan Number", fmt="MP-{0000}")
MP = "Maintenance_Plan__c"
emit(MP, "Installed_Machine__c", "Installed Machine", type="Lookup", refTo=IM,
     relName="Maintenance_Plans", relLabel="Maintenance Plans")
emit(MP, "Frequency__c", "Frequency", type="Picklist",
     values=["Monthly", "Quarterly", "Half-Yearly", "Yearly"])
emit(MP, "Next_Service_Date__c", "Next Service Date", type="Date")
emit(MP, "Active__c", "Active", type="Checkbox", default=True)
emit(MP, "Overdue__c", "Overdue", type="Checkbox")

# ================================================================ MACHINE READING
obj("Machine_Reading__c", label="Machine Reading", plural="Machine Readings",
    name_type="AutoNumber", name_label="Reading Number", fmt="RD-{00000}",
    sharing="ControlledByParent")
MR = "Machine_Reading__c"
emit(MR, "Installed_Machine__c", "Installed Machine", type="MasterDetail", refTo=IM,
     relName="Machine_Readings", relLabel="Machine Readings")
emit(MR, "Temperature__c", "Temperature (C)", type="Number", precision=6, scale=1)
emit(MR, "Vibration__c", "Vibration (mm/s)", type="Number", precision=7, scale=2)
emit(MR, "Operating_Hours__c", "Operating Hours", type="Number", precision=11, scale=1)
emit(MR, "Reading_Timestamp__c", "Reading Timestamp", type="DateTime", default="NOW()")

# ================================================================ MACHINE HEALTH
obj("Machine_Health__c", label="Machine Health", plural="Machine Health Records",
    name_type="AutoNumber", name_label="Health Number", fmt="MH-{0000}",
    history=True)
MH = "Machine_Health__c"
emit(MH, "Installed_Machine__c", "Installed Machine", type="Lookup", refTo=IM,
     relName="Machine_Health_Records", relLabel="Machine Health Records")
emit(MH, "Health_Score__c", "Health Score", type="Number", precision=3, scale=0,
     trackHistory=True)
emit(MH, "Risk_Level__c", "Risk Level", type="Picklist",
     values=["Low", "Medium", "High", "Critical"], trackHistory=True)
emit(MH, "Last_Assessment__c", "Last Assessment", type="DateTime")
emit(MH, "Reason__c", "Reason", type="Text", length=255)

# ================================================================ ENGINEER SKILL
obj("Engineer_Skill__c", label="Engineer Skill", plural="Engineer Skills",
    name_type="AutoNumber", name_label="Skill Number", fmt="ES-{0000}")
ES = "Engineer_Skill__c"
emit(ES, "Engineer__c", "Engineer", type="Lookup", refTo="User",
     relName="Engineer_Skills", relLabel="Engineer Skills")
emit(ES, "Machine_Type__c", "Machine Type", type="Picklist", gvs="Machine_Types")
emit(ES, "Skill_Level__c", "Skill Level", type="Number", precision=1, scale=0)
emit(ES, "Years_Experience__c", "Years Experience", type="Number", precision=5, scale=1)
emit(ES, "Base_Region__c", "Base Region", type="Picklist", gvs="Regions")
emit(ES, "Is_Available__c", "Is Available", type="Checkbox", default=True)

# ================================================================ ENGINEER ALLOCATION
obj("Engineer_Allocation__c", label="Engineer Allocation",
    plural="Engineer Allocations", name_type="AutoNumber",
    name_label="Allocation Number", fmt="EA-{0000}", history=True)
EA = "Engineer_Allocation__c"
emit(EA, "Case__c", "Case", type="Lookup", refTo="Case",
     relName="Engineer_Allocations", relLabel="Engineer Allocations")
emit(EA, "Engineer__c", "Engineer", type="Lookup", refTo="User",
     relName="Engineer_Allocations", relLabel="Engineer Allocations")
emit(EA, "Match_Score__c", "Match Score", type="Number", precision=7, scale=2)
for fapi, flbl in [("Skill_Score__c", "Skill Score"),
                   ("Availability_Score__c", "Availability Score"),
                   ("Location_Score__c", "Location Score"),
                   ("Workload_Score__c", "Workload Score")]:
    emit(EA, fapi, flbl, type="Number", precision=7, scale=2)
emit(EA, "Assignment_Date__c", "Assignment Date", type="DateTime")
emit(EA, "Status__c", "Status", type="Picklist",
     values=["Recommended", "Assigned", "Rejected", "Completed"], trackHistory=True)

# ================================================================ SERVICE VISIT
obj("Service_Visit__c", label="Service Visit", plural="Service Visits",
    name_type="AutoNumber", name_label="Visit Number", fmt="SV-{00000}",
    history=True, activities=True, sharing="ControlledByParent")
SV = "Service_Visit__c"
emit(SV, "Installed_Machine__c", "Installed Machine", type="MasterDetail", refTo=IM,
     relName="Service_Visits", relLabel="Service Visits")
emit(SV, "Case__c", "Case", type="Lookup", refTo="Case",
     relName="Service_Visits", relLabel="Service Visits")
emit(SV, "Engineer__c", "Engineer", type="Lookup", refTo="User",
     relName="Service_Visits_Engineer", relLabel="Service Visits (Engineer)")
emit(SV, "Visit_Date__c", "Visit Date", type="DateTime")
emit(SV, "Visit_Status__c", "Visit Status", type="Picklist",
     values=["Scheduled", "In Progress", "Completed", "Cancelled"], trackHistory=True)
emit(SV, "Work_Done__c", "Work Done", type="LongTextArea", length=5000)
emit(SV, "Labour_Cost__c", "Labour Cost", type="Currency", precision=12, scale=2)
emit(SV, "First_Time_Fix__c", "First Time Fix", type="Checkbox")

# ================================================================ SERVICE PART USAGE
obj("Service_Part_Usage__c", label="Service Part Usage",
    plural="Service Part Usages", name_type="AutoNumber",
    name_label="Usage Number", fmt="SPU-{00000}",
    sharing="ControlledByParent")
SPU = "Service_Part_Usage__c"
emit(SPU, "Service_Visit__c", "Service Visit", type="MasterDetail", refTo=SV,
     relName="Part_Usages", relLabel="Part Usages", order=0)
emit(SPU, "Spare_Part__c", "Spare Part", type="MasterDetail", refTo="Spare_Part__c",
     relName="Usages", relLabel="Usages", order=1)
emit(SPU, "Quantity_Used__c", "Quantity Used", type="Number", precision=6, scale=0,
     required=True)
emit(SPU, "Unit_Cost_At_Use__c", "Unit Cost At Use", type="Currency",
     precision=12, scale=2, locked=True)
emit(SPU, "Total_Cost__c", "Total Cost", type="Formula", returns="Currency",
     precision=18, scale=2, locked=True,
     formula="Quantity_Used__c * Unit_Cost_At_Use__c")

# ================================================================ INVENTORY TRANSACTION
obj("Inventory_Transaction__c", label="Inventory Transaction",
    plural="Inventory Transactions", name_type="AutoNumber",
    name_label="Transaction Number", fmt="IT-{00000}",
    sharing="ControlledByParent")
IT = "Inventory_Transaction__c"
emit(IT, "Spare_Part__c", "Spare Part", type="MasterDetail", refTo="Spare_Part__c",
     relName="Transactions", relLabel="Transactions")
emit(IT, "Quantity__c", "Quantity", type="Number", precision=8, scale=0)
emit(IT, "Transaction_Type__c", "Transaction Type", type="Picklist",
     values=["In", "Out"])
emit(IT, "Transaction_Date__c", "Transaction Date", type="Date", default="TODAY()")
emit(IT, "Service_Visit__c", "Service Visit", type="Lookup", refTo=SV,
     relName="Inventory_Transactions", relLabel="Inventory Transactions")

# ============================== ROLL-UPS (need the child objects to exist first)
emit(IM, "Total_Labour_Cost__c", "Total Labour Cost", type="Summary", locked=True,
     sumField=f"{SV}.Labour_Cost__c", fk=f"{SV}.Installed_Machine__c", op="Sum")
emit(SV, "Parts_Cost__c", "Parts Cost", type="Summary", locked=True,
     sumField=f"{SPU}.Total_Cost__c", fk=f"{SPU}.Service_Visit__c", op="Sum")
emit("Spare_Part__c", "Total_Used__c", "Total Used", type="Summary",
     sumField=f"{SPU}.Quantity_Used__c", fk=f"{SPU}.Spare_Part__c", op="Sum")
emit(IM, "Profit__c", "Profit", type="Formula", returns="Currency",
     precision=18, scale=2, locked=True,
     formula="Sale_Value__c + Total_AMC_Revenue__c - Total_Labour_Cost__c "
             "- Total_Parts_Cost__c")

# ================================================================ STANDARD OBJECTS
emit("Case", "Installed_Machine__c", "Installed Machine", type="Lookup", refTo=IM,
     relName="Cases", relLabel="Cases")
emit("Case", "SLA_Breached__c", "SLA Breached", type="Checkbox")
emit("Case", "Machine_Model__c", "Machine Model", type="Lookup",
     refTo="Machine_Model__c", relName="Cases", relLabel="Cases")

emit("Opportunity", "Machine_Model__c", "Machine Model", type="Lookup",
     refTo="Machine_Model__c", relName="Opportunities", relLabel="Opportunities")
emit("Opportunity", "Source_Machine__c", "Source Machine", type="Lookup", refTo=IM,
     relName="Opportunities", relLabel="Opportunities")
emit("Opportunity", "Source_AMC__c", "Source AMC", type="Lookup", refTo=AM,
     relName="Opportunities", relLabel="Opportunities")

emit("Quote", "Proposed_Amount__c", "Proposed Amount", type="Currency",
     precision=14, scale=2)
emit("Quote", "Source_AMC__c", "Source AMC", type="Lookup", refTo=AM,
     relName="Quotes", relLabel="Quotes")

# ================================================================ TABS
TABS = [IM, "Machine_Model__c", AM, SV, EA, MH, MR, "Spare_Part__c", IT, MP, ES, SPU]
for t in TABS:
    w(os.path.join(ROOT, "tabs", f"{t}.tab-meta.xml"),
      HDR + '<CustomTab xmlns="http://soap.sforce.com/2006/04/metadata">\n'
      "    <customObject>true</customObject>\n"
      "    <motif>Custom20: Gear</motif>\n</CustomTab>\n")

# ================================================================ CUSTOM METADATA TYPE
MT = "Machine_Threshold__mdt"
w(os.path.join(ROOT, "objects", MT, f"{MT}.object-meta.xml"),
  HDR + '<CustomObject xmlns="http://soap.sforce.com/2006/04/metadata">\n'
  "    <label>Machine Threshold</label>\n"
  "    <pluralLabel>Machine Thresholds</pluralLabel>\n"
  "    <visibility>Public</visibility>\n</CustomObject>\n")

def mdt_field(api, label, **k):
    w(os.path.join(ROOT, "objects", MT, "fields", f"{api}.field-meta.xml"),
      field(api, label, **k))

# Custom metadata types reject global value sets, so this one picklist is local.
# Its values are kept identical to the Machine_Types global value set by hand.
mdt_field("Machine_Type__c", "Machine Type", type="Picklist",
          values=GVS["Machine_Types"][1])
mdt_field("Max_Temperature__c", "Max Temperature", type="Number", precision=6, scale=1)
mdt_field("Max_Vibration__c", "Max Vibration", type="Number", precision=7, scale=2)
mdt_field("Failure_Threshold_Count__c", "Failure Threshold Count", type="Number",
          precision=2, scale=0, default=3)
mdt_field("Failure_Window_Days__c", "Failure Window Days", type="Number",
          precision=3, scale=0, default=90)
mdt_field("Warning_Percent__c", "Warning Percent", type="Number",
          precision=3, scale=0, default=80)
mdt_field("Preventive_Case_Score__c", "Preventive Case Score", type="Number",
          precision=3, scale=0, default=55)

ROWS = [
    ("Air_Compressor", "Air Compressor", 95, 7.1),
    ("CNC_Machine", "CNC Machine", 70, 4.5),
    ("Hydraulic_Press", "Hydraulic Press", 85, 6.0),
    ("Industrial_Pump", "Industrial Pump", 80, 5.5),
    ("Vacuum_Dryer", "Vacuum Dryer", 90, 4.0),
]
for dev, lbl, temp, vib in ROWS:
    vals = [("Machine_Type__c", "xsd:string", lbl),
            ("Max_Temperature__c", "xsd:double", temp),
            ("Max_Vibration__c", "xsd:double", vib),
            ("Failure_Threshold_Count__c", "xsd:double", 3),
            ("Failure_Window_Days__c", "xsd:double", 90),
            ("Warning_Percent__c", "xsd:double", 80),
            ("Preventive_Case_Score__c", "xsd:double", 55)]
    body = "".join(
        f"    <values>\n        <field>{f}</field>\n"
        f'        <value xsi:type="{ty}">{v}</value>\n    </values>\n'
        for f, ty, v in vals)
    w(os.path.join(ROOT, "customMetadata", f"Machine_Threshold.{dev}.md-meta.xml"),
      HDR + '<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" '
      'xmlns:xsd="http://www.w3.org/2001/XMLSchema" '
      'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">\n'
      f"    <label>{lbl}</label>\n    <protected>false</protected>\n"
      + body + "</CustomMetadata>\n")

# ================================================================ ADMIN PROFILE FLS
CUSTOM_OBJECTS = [IM, "Machine_Model__c", "Spare_Part__c", AM, MP, MR, MH,
                  ES, EA, SV, SPU, IT]
op = "".join(
    f"    <objectPermissions>\n        <allowCreate>true</allowCreate>\n"
    f"        <allowDelete>true</allowDelete>\n        <allowEdit>true</allowEdit>\n"
    f"        <allowRead>true</allowRead>\n        <modifyAllRecords>true</modifyAllRecords>\n"
    f"        <object>{o}</object>\n        <viewAllRecords>true</viewAllRecords>\n"
    f"    </objectPermissions>\n" for o in sorted(CUSTOM_OBJECTS))

fp = []
for o, api, ty, req, locked in sorted(ALL_FIELDS):
    if ty in NO_FLS or req:
        continue
    editable = "false" if ty in READ_ONLY else "true"
    fp.append(f"    <fieldPermissions>\n        <editable>{editable}</editable>\n"
              f"        <field>{o}.{api}</field>\n        <readable>true</readable>\n"
              f"    </fieldPermissions>\n")
tv = "".join(f"    <tabVisibilities>\n        <tab>{t}</tab>\n"
             f"        <visibility>DefaultOn</visibility>\n    </tabVisibilities>\n"
             for t in sorted(TABS))
w(os.path.join(ROOT, "profiles", "Admin.profile-meta.xml"),
  HDR + '<Profile xmlns="http://soap.sforce.com/2006/04/metadata">\n'
  "    <custom>false</custom>\n" + "".join(fp) + op +
  f"    <userLicense>Salesforce</userLicense>\n" + tv + "</Profile>\n")

print("objects :", len(CUSTOM_OBJECTS))
print("fields  :", len(ALL_FIELDS))
print("FLS rows:", len(fp))
print("tabs    :", len(TABS))
