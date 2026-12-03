#!/usr/bin/env python3
"""Generate the EquipCare 360 sample dataset (Part 4).

All dates are produced RELATIVE TO A REFERENCE DAY so the live demo keeps
working: AMC contracts that should fall inside the 90-day renewal window
still do, and warranties that should be expiring still are.

    python scripts/data/make_equipcare_data.py --today 2026-12-02

Re-run it with a new --today before a demo and reload the files.
"""
import argparse
import csv
import os
from datetime import date, datetime, timedelta

p = argparse.ArgumentParser()
p.add_argument("--today", default="2026-12-02", help="reference day, YYYY-MM-DD")
p.add_argument("--out", default="data", help="output folder")
args = p.parse_args()

TODAY = datetime.strptime(args.today, "%Y-%m-%d").date()
OUT = args.out
os.makedirs(OUT, exist_ok=True)


def d(offset):
    """A date `offset` days from the reference day."""
    return (TODAY + timedelta(days=offset)).isoformat()


def dt(offset, hh=10, mm=0):
    """A UTC date/time `offset` days from the reference day.
    The explicit ...Z form avoids the day-shift the guide warns about."""
    return (datetime.combine(TODAY + timedelta(days=offset),
                             datetime.min.time())
            .replace(hour=hh, minute=mm)).strftime("%Y-%m-%dT%H:%M:%S.000Z")


def add_months(start, months):
    """Salesforce ADDMONTHS semantics, clamped to the end of the month."""
    y, m = divmod(start.month - 1 + months, 12)
    y, m = start.year + y, m + 1
    last = [31, 29 if (y % 4 == 0 and (y % 100 or y % 400 == 0)) else 28,
            31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]
    return date(y, m, min(start.day, last))


def write(name, header, rows):
    path = os.path.join(OUT, name)
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)
    print(f"{name:<34} {len(rows):>3} rows")


# ---------------------------------------------------------------- 1 accounts
ACCOUNTS = [
    ("ACC-001", "Sunrise Manufacturing", "Gujarat", "Manufacturing", "Ahmedabad", "Gujarat"),
    ("ACC-002", "Shakti Textiles", "Gujarat", "Apparel", "Surat", "Gujarat"),
    ("ACC-003", "Deccan Auto Components", "Maharashtra", "Machinery", "Pune", "Maharashtra"),
    ("ACC-004", "Konkan Chemicals", "Maharashtra", "Chemicals", "Mumbai", "Maharashtra"),
    ("ACC-005", "Marudhar Steel Works", "Rajasthan", "Manufacturing", "Jodhpur", "Rajasthan"),
    ("ACC-006", "Aravalli Cement", "Rajasthan", "Construction", "Udaipur", "Rajasthan"),
    ("ACC-007", "Narmada Polymers", "Gujarat", "Chemicals", "Vadodara", "Gujarat"),
    ("ACC-008", "Godavari Pharma", "Maharashtra", "Biotechnology", "Nashik", "Maharashtra"),
    ("ACC-009", "Thar Industrial Gases", "Rajasthan", "Energy", "Jaipur", "Rajasthan"),
    ("ACC-010", "Saurashtra Foods", "Gujarat", "Food & Beverage", "Rajkot", "Gujarat"),
]
write("01_accounts.csv",
      ["Account_Code__c", "Name", "Region__c", "Industry", "BillingCity",
       "BillingState", "BillingCountry"],
      [list(a) + ["India"] for a in ACCOUNTS])

# --------------------------------------------------------------- 2 contacts
CONTACTS = [
    ("ACC-001", "Rohit", "Desai", "Plant Head", "rohit.desai@sunrisemfg.example.in", "+91 79 2550 1001"),
    ("ACC-001", "Meera", "Shah", "Maintenance Manager", "meera.shah@sunrisemfg.example.in", "+91 79 2550 1002"),
    ("ACC-002", "Alpesh", "Trivedi", "Operations Lead", "alpesh.trivedi@shaktitex.example.in", "+91 261 244 2001"),
    ("ACC-002", "Kavita", "Rana", "Procurement Officer", "kavita.rana@shaktitex.example.in", "+91 261 244 2002"),
    ("ACC-003", "Sameer", "Kulkarni", "Works Manager", "sameer.kulkarni@deccanauto.example.in", "+91 20 2612 3001"),
    ("ACC-003", "Anita", "Deshpande", "Quality Head", "anita.deshpande@deccanauto.example.in", "+91 20 2612 3002"),
    ("ACC-004", "Faisal", "Shaikh", "Site Engineer", "faisal.shaikh@konkanchem.example.in", "+91 22 2834 4001"),
    ("ACC-005", "Devendra", "Rathore", "Plant Head", "devendra.rathore@marudharsteel.example.in", "+91 291 251 5001"),
    ("ACC-005", "Sunita", "Chouhan", "Shift Supervisor", "sunita.chouhan@marudharsteel.example.in", "+91 291 251 5002"),
    ("ACC-006", "Mahesh", "Jain", "Maintenance Manager", "mahesh.jain@aravallicement.example.in", "+91 294 241 6001"),
    ("ACC-007", "Priya", "Nair", "Production Manager", "priya.nair@narmadapoly.example.in", "+91 265 235 7001"),
    ("ACC-008", "Girish", "Pawar", "Facilities Head", "girish.pawar@godavaripharma.example.in", "+91 253 227 8001"),
    ("ACC-008", "Rekha", "Bhosale", "Compliance Officer", "rekha.bhosale@godavaripharma.example.in", "+91 253 227 8002"),
    ("ACC-009", "Arjun", "Shekhawat", "Plant Engineer", "arjun.shekhawat@tharigases.example.in", "+91 141 220 9001"),
    ("ACC-010", "Nisha", "Vora", "Operations Head", "nisha.vora@saurashtrafoods.example.in", "+91 281 246 1001"),
]
write("02_contacts.csv",
      ["Account.Account_Code__c", "FirstName", "LastName", "Title", "Email", "Phone"],
      CONTACTS)

# --------------------------------------------------------- 3 machine models
# (code, name, type, base price, warranty months)
MODELS = [
    ("MM-AC500", "ABC AirMax 500", "Air Compressor", 1000000, 12),
    ("MM-CNC200", "ABC PrecisionCNC 200", "CNC Machine", 2280000, 24),
    ("MM-HP750", "ABC HydroPress 750", "Hydraulic Press", 1650000, 18),
    ("MM-IP300", "ABC FlowPump 300", "Industrial Pump", 420000, 12),
    ("MM-VD400", "ABC VacuDry 400", "Vacuum Dryer", 780000, 18),
]
MODEL_TYPE = {m[0]: m[2] for m in MODELS}
MODEL_MONTHS = {m[0]: m[4] for m in MODELS}
MODEL_PRICE = {m[0]: m[3] for m in MODELS}
write("03_machine_models.csv",
      ["Model_Code__c", "Name", "Machine_Type__c", "Base_Price__c", "Warranty_Months__c"],
      MODELS)

# ------------------------------------------------------------- 4 spare parts
# Exactly two rows satisfy Low_Stock__c (Available <= Reorder):
# SP-014 Vibration Sensor and SP-019 Vacuum Gasket.
PARTS = [
    ("SP-001", "Air Filter Element", 48, 12, 1250),
    ("SP-002", "Compressor Oil 20L", 36, 10, 3400),
    ("SP-003", "Drive Belt V-Type", 60, 15, 850),
    ("SP-004", "Pressure Switch", 25, 8, 2750),
    ("SP-005", "Spindle Bearing", 18, 6, 7800),
    ("SP-006", "CNC Tool Holder", 22, 8, 5400),
    ("SP-007", "Coolant Pump", 14, 5, 6200),
    ("SP-008", "Hydraulic Seal Kit", 40, 12, 2100),
    ("SP-009", "Hydraulic Hose 2m", 33, 10, 1650),
    ("SP-010", "Pressure Relief Valve", 19, 6, 4300),
    ("SP-011", "Impeller Assembly", 16, 5, 8900),
    ("SP-012", "Mechanical Seal", 28, 9, 3150),
    ("SP-013", "Motor Coupling", 31, 10, 2450),
    ("SP-014", "Vibration Sensor", 3, 10, 9600),
    ("SP-015", "Temperature Probe", 26, 8, 4750),
    ("SP-016", "Control Board", 11, 4, 18500),
    ("SP-017", "Vacuum Pump Oil 5L", 44, 12, 2900),
    ("SP-018", "Heating Element", 17, 6, 6800),
    ("SP-019", "Vacuum Gasket", 2, 8, 1950),
    ("SP-020", "Door Interlock Switch", 29, 9, 3600),
]
write("04_spare_parts.csv",
      ["Part_Code__c", "Name", "Available_Quantity__c", "Reorder_Level__c", "Unit_Cost__c"],
      PARTS)

# ------------------------------------------------------- 5 installed machines
# (code, serial, account, model, commissioning offset in days from TODAY)
# EQ-1001 is the demo machine: 12-month warranty ending 29 days from now.
# EQ-1002 has a 24-month warranty ending 70 days from now.
MACHINES = [
    ("EQ-1001", "SN-2400037", "ACC-001", "MM-AC500", -335),   # 12m -> ends +29
    ("EQ-1002", "SN-2400074", "ACC-001", "MM-CNC200", -659),  # 24m -> ends +70
    ("EQ-1003", "SN-2400112", "ACC-002", "MM-HP750", -520),
    ("EQ-1004", "SN-2400158", "ACC-002", "MM-AC500", -210),
    ("EQ-1005", "SN-2400193", "ACC-003", "MM-IP300", -400),
    ("EQ-1006", "SN-2400221", "ACC-003", "MM-VD400", -150),
    ("EQ-1007", "SN-2400264", "ACC-004", "MM-CNC200", -730),
    ("EQ-1008", "SN-2400298", "ACC-004", "MM-AC500", -95),
    ("EQ-1009", "SN-2400331", "ACC-005", "MM-CNC200", -480),
    ("EQ-1010", "SN-2400376", "ACC-005", "MM-HP750", -300),
    ("EQ-1011", "SN-2400404", "ACC-006", "MM-IP300", -620),
    ("EQ-1012", "SN-2400447", "ACC-006", "MM-VD400", -270),
    ("EQ-1013", "SN-2400482", "ACC-007", "MM-AC500", -60),
    ("EQ-1014", "SN-2400519", "ACC-007", "MM-CNC200", -845),
    ("EQ-1015", "SN-2400553", "ACC-008", "MM-HP750", -390),
    ("EQ-1016", "SN-2400587", "ACC-008", "MM-IP300", -180),
    ("EQ-1017", "SN-2400610", "ACC-009", "MM-VD400", -540),
    ("EQ-1018", "SN-2400648", "ACC-009", "MM-AC500", -720),
    ("EQ-1019", "SN-2400683", "ACC-010", "MM-CNC200", -250),
    ("EQ-1020", "SN-2400715", "ACC-010", "MM-IP300", -130),
]
MACHINE_MODEL = {m[0]: m[3] for m in MACHINES}
MACHINE_ACCOUNT = {m[0]: m[2] for m in MACHINES}

rows = []
for code, serial, acct, model, off in MACHINES:
    commissioned = TODAY + timedelta(days=off)
    # Sale value drifts a little from list price, as real deals do.
    price = MODEL_PRICE[model] + ((hash(code) % 11) - 5) * 10000
    rows.append([code, serial, acct, model, commissioned.isoformat(),
                 price, "Healthy"])
write("05_installed_machines.csv",
      ["Machine_Code__c", "Serial_Number__c", "Customer__r.Account_Code__c",
       "Machine_Model__r.Model_Code__c",
       "Commissioning_Date__c", "Sale_Value__c", "Health_Status__c"], rows)

# ------------------------------------------------------------ 6 AMC contracts
# Four contracts fall inside the 90-day renewal window (30, 45, 60, 88).
# 91 days deliberately falls just outside, to prove the rule is exact.
# The last one already expired, so it must NOT be Active.
AMCS = [
    ("EQ-1003", 30, 60000, "Active"),
    ("EQ-1004", 45, 95000, "Active"),
    ("EQ-1005", 60, 45000, "Active"),
    ("EQ-1007", 88, 110000, "Active"),
    ("EQ-1006", 91, 60000, "Active"),    # just outside the window
    ("EQ-1008", 120, 60000, "Active"),
    ("EQ-1009", 200, 95000, "Active"),
    ("EQ-1010", 250, 75000, "Active"),
    ("EQ-1011", 300, 45000, "Active"),
    ("EQ-1012", -40, 60000, "Expired"),  # already expired
]
rows = [[code, d(off - 365), d(off), fee, status] for code, off, fee, status in AMCS]
write("06_amc_contracts.csv",
      ["Installed_Machine__r.Machine_Code__c", "Start_Date__c", "End_Date__c", "Annual_Fee__c", "Status__c"], rows)

# --------------------------------------------------------- 7 machine readings
# Three readings each for EQ-1001..EQ-1010. The final reading is what the
# Part 6 health service will score, so it is the one that matters:
#   EQ-1004 ends critical on temperature (Air Compressor limit 95)
#   EQ-1009 ends critical on vibration  (CNC Machine limit 4.5)
#   EQ-1006 ends in the warning band    (Vacuum Dryer, 80% of limit)
READINGS = {
    "EQ-1001": [(62.0, 2.1, 4120), (64.5, 2.3, 4260), (63.0, 2.2, 4395)],
    "EQ-1002": [(48.0, 1.6, 2980), (49.5, 1.7, 3110), (50.0, 1.8, 3250)],
    "EQ-1003": [(70.0, 3.1, 6640), (71.5, 3.2, 6780), (72.0, 3.3, 6915)],
    "EQ-1004": [(78.0, 2.8, 1850), (88.5, 3.4, 1990), (102.5, 4.1, 2130)],
    "EQ-1005": [(55.0, 2.4, 5320), (56.5, 2.6, 5460), (57.0, 2.5, 5600)],
    "EQ-1006": [(68.0, 2.9, 1240), (73.0, 3.2, 1380), (76.5, 3.4, 1520)],
    "EQ-1007": [(52.0, 1.9, 8810), (53.5, 2.0, 8950), (54.0, 2.1, 9090)],
    "EQ-1008": [(60.0, 2.2, 740), (61.5, 2.3, 880), (62.0, 2.4, 1015)],
    "EQ-1009": [(45.0, 3.0, 5980), (47.0, 4.4, 6120), (49.5, 6.2, 6260)],
    "EQ-1010": [(66.0, 3.0, 3870), (67.5, 3.1, 4010), (68.0, 3.2, 4150)],
}
rows = []
for code, triples in READINGS.items():
    for i, (temp, vib, hours) in enumerate(triples):
        rows.append([code, dt(-20 + i * 9, 9 + i, 15), temp, vib, hours])
write("07_machine_readings.csv",
      ["Installed_Machine__r.Machine_Code__c", "Reading_Timestamp__c", "Temperature__c",
       "Vibration__c", "Operating_Hours__c"], rows)

# ------------------------------------------------------------------ 8 cases
# EQ-1007 has three Breakdowns inside 90 days, which is what trips the
# 3-failure rule in Part 6. EQ-1005 has two, EQ-1001 has one.
CASES = [
    ("EQ-1007", -75, "Breakdown", "Spindle stalled mid-cycle",
     "Operator reported the spindle stopping under load. Emergency stop used.", "Closed", "High", "Phone"),
    ("EQ-1007", -40, "Breakdown", "Coolant leak at spindle head",
     "Coolant pooling under the machine, production halted for the shift.", "Closed", "High", "Phone"),
    ("EQ-1007", -12, "Breakdown", "Tool changer jammed",
     "Tool changer failed to index. Third failure on this machine in 90 days.", "Working", "High", "Email"),
    ("EQ-1005", -60, "Breakdown", "Pump losing suction",
     "Discharge pressure dropped below spec during the night shift.", "Closed", "Medium", "Phone"),
    ("EQ-1005", -20, "Breakdown", "Mechanical seal weeping",
     "Visible drip from the seal housing, flagged at daily inspection.", "Working", "Medium", "Web"),
    ("EQ-1001", -30, "Breakdown", "Unloader valve not releasing",
     "Compressor not unloading at cut-out pressure.", "Closed", "Medium", "Phone"),
    ("EQ-1003", -55, "Preventive Maintenance", "Scheduled 6-month service",
     "Routine hydraulic service and seal inspection.", "Closed", "Low", "Web"),
    ("EQ-1006", -25, "Preventive Maintenance", "Vacuum pump oil change",
     "Planned oil change and gasket inspection.", "Closed", "Low", "Web"),
    ("EQ-1010", -8, "Preventive Maintenance", "Quarterly press inspection",
     "Scheduled inspection of ram alignment and relief valve.", "New", "Low", "Web"),
    ("EQ-1009", -5, "Mechanical", "Unusual vibration reported",
     "Operator reports increased vibration at high spindle speed.", "New", "Medium", "Phone"),
]
rows = [[MACHINE_ACCOUNT[code], code, subj, desc, typ, status, prio, origin, dt(off, 11, 30)]
        for code, off, typ, subj, desc, status, prio, origin in CASES]
write("08_cases.csv",
      ["Account.Account_Code__c", "Installed_Machine__r.Machine_Code__c", "Subject", "Description", "Type",
       "Status", "Priority", "Origin", "CreatedDate"], rows)

# ------------------------------------------------------- 9 maintenance plans
PLANS = [
    ("EQ-1001", "Quarterly", 18), ("EQ-1002", "Half-Yearly", 45),
    ("EQ-1003", "Quarterly", -6), ("EQ-1004", "Monthly", 9),
    ("EQ-1005", "Quarterly", 27), ("EQ-1006", "Half-Yearly", 63),
    ("EQ-1007", "Monthly", -3), ("EQ-1008", "Yearly", 140),
    ("EQ-1009", "Quarterly", 35), ("EQ-1010", "Half-Yearly", 72),
]
write("09_maintenance_plans.csv",
      ["Installed_Machine__r.Machine_Code__c", "Frequency__c", "Next_Service_Date__c", "Active__c"],
      [[c, f, d(off), "true"] for c, f, off in PLANS])

# ------------------------------------------------------- 10 engineer skills
# Engineer__c is a lookup to User, so the Ids can only be filled in once the
# five users exist. Paste each engineer's Id into the UserId column.
SKILLS = [
    ("Manaswini Prathuru", "Air Compressor", 5, 9.5, "Gujarat", "true"),
    ("Manaswini Prathuru", "Industrial Pump", 4, 9.5, "Gujarat", "true"),
    ("Manaswini Prathuru", "Vacuum Dryer", 3, 9.5, "Gujarat", "true"),
    ("Neha Joshi", "CNC Machine", 5, 7.0, "Maharashtra", "true"),
    ("Neha Joshi", "Hydraulic Press", 4, 7.0, "Maharashtra", "true"),
    ("Neha Joshi", "Air Compressor", 3, 7.0, "Maharashtra", "true"),
    ("Vikram Singh", "Hydraulic Press", 5, 11.0, "Rajasthan", "true"),
    ("Vikram Singh", "CNC Machine", 3, 11.0, "Rajasthan", "true"),
    ("Vikram Singh", "Industrial Pump", 4, 11.0, "Rajasthan", "true"),
    ("Pooja Mehta", "Vacuum Dryer", 5, 5.5, "Gujarat", "true"),
    ("Pooja Mehta", "Air Compressor", 4, 5.5, "Gujarat", "false"),
    ("Pooja Mehta", "CNC Machine", 2, 5.5, "Gujarat", "true"),
    ("Sanjay Kulkarni", "Industrial Pump", 5, 13.0, "Maharashtra", "true"),
    ("Sanjay Kulkarni", "Vacuum Dryer", 4, 13.0, "Maharashtra", "true"),
    ("Sanjay Kulkarni", "Hydraulic Press", 3, 13.0, "Maharashtra", "true"),
]
write("10_engineer_skills_TEMPLATE.csv",
      ["EngineerName", "UserId__PASTE_HERE", "Machine_Type__c", "Skill_Level__c",
       "Years_Experience__c", "Base_Region__c", "Is_Available__c"],
      [[n, "", t, lvl, yrs, reg, avail] for n, t, lvl, yrs, reg, avail in SKILLS])

# ------------------------------------------------------------------- summary
print()
print(f"Reference day: {TODAY}")
eq1001 = TODAY + timedelta(days=-335)
print("EQ-1001 commissioned", eq1001,
      "-> warranty ends", add_months(eq1001, 12) - timedelta(days=1),
      f"({(add_months(eq1001, 12) - timedelta(days=1) - TODAY).days} days away)")
eq1002 = TODAY + timedelta(days=-659)
print("EQ-1002 commissioned", eq1002,
      "-> warranty ends", add_months(eq1002, 24) - timedelta(days=1),
      f"({(add_months(eq1002, 24) - timedelta(days=1) - TODAY).days} days away)")
print("AMCs inside the 90-day window:",
      sum(1 for _, off, _, st in AMCS if 0 <= off <= 90 and st == "Active"))
print("Low-stock spare parts:", sum(1 for p_ in PARTS if p_[2] <= p_[3]))
print("EQ-1007 breakdown cases:",
      sum(1 for c in CASES if c[0] == "EQ-1007" and c[2] == "Breakdown"))
