#!/usr/bin/env python3
"""Generate the Part 3 Dynamic Forms Lightning record pages.

A `flexipage:fieldSection` nests three levels deep, which is the part that is
easy to get wrong:

    main Region
      └─ flexipage:fieldSection   columns -> "Facet-<Section>-Columns"
           Facet-<Section>-Columns
             └─ flexipage:column  body    -> "Facet-<Section>-ColumnN"
                  Facet-<Section>-ColumnN
                    └─ fieldInstance ...

`columns` takes the NAME OF A FACET, not a number of columns. Passing a number
deploys as "The facet 2 is defined by a component in the FlexiPage but not
actually used", because Salesforce looks for a facet literally named "2".
"""
import os

ROOT = r"C:\Users\manas\OneDrive\Desktop\sfproject\force-app\main\default\flexipages"
HDR = '<?xml version="1.0" encoding="UTF-8"?>\n'


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def field_xml(api, behavior, ident):
    prop = ""
    if behavior:
        prop = ("            <fieldInstanceProperties>\n"
                "               <name>uiBehavior</name>\n"
                f"               <value>{behavior}</value>\n"
                "            </fieldInstanceProperties>\n")
    return ("      <itemInstances>\n"
            "         <fieldInstance>\n" + prop +
            f"            <fieldItem>Record.{api}</fieldItem>\n"
            f"            <identifier>{ident}</identifier>\n"
            "         </fieldInstance>\n"
            "      </itemInstances>\n")


def build_page(page_name, label, sobject, sections):
    """sections = [(section_key, section_label, visibility|None, [col1, col2])]
       where each col is a list of (fieldApiName, uiBehavior|None)."""
    facets = []          # facet regions, emitted before the main region
    main_items = []      # componentInstances for the main region

    for key, sec_label, visibility, columns in sections:
        col_facet_names = []
        for ci, col in enumerate(columns, start=1):
            if not col:
                continue
            fname = f"Facet-{key}-Column{ci}"
            col_facet_names.append(fname)
            body = "".join(
                field_xml(api, beh, f"Record{key}C{ci}F{fi}")
                for fi, (api, beh) in enumerate(col))
            facets.append("   <flexiPageRegions>\n" + body +
                          f"      <name>{fname}</name>\n"
                          "      <type>Facet</type>\n"
                          "   </flexiPageRegions>\n")

        cols_facet = f"Facet-{key}-Columns"
        cols_body = ""
        for ci, fname in enumerate(col_facet_names, start=1):
            cols_body += ("      <itemInstances>\n"
                          "         <componentInstance>\n"
                          "            <componentInstanceProperties>\n"
                          "               <name>body</name>\n"
                          f"               <value>{fname}</value>\n"
                          "            </componentInstanceProperties>\n"
                          "            <componentName>flexipage:column</componentName>\n"
                          f"            <identifier>{key}_column{ci}</identifier>\n"
                          "         </componentInstance>\n"
                          "      </itemInstances>\n")
        facets.append("   <flexiPageRegions>\n" + cols_body +
                      f"      <name>{cols_facet}</name>\n"
                      "      <type>Facet</type>\n"
                      "   </flexiPageRegions>\n")

        vis = ""
        if visibility:
            left, op, right = visibility
            vis = ("            <visibilityRule>\n"
                   "               <criteria>\n"
                   f"                  <leftValue>{esc(left)}</leftValue>\n"
                   f"                  <operator>{op}</operator>\n"
                   f"                  <rightValue>{esc(right)}</rightValue>\n"
                   "               </criteria>\n"
                   "            </visibilityRule>\n")

        main_items.append(
            "      <itemInstances>\n"
            "         <componentInstance>\n"
            "            <componentInstanceProperties>\n"
            "               <name>columns</name>\n"
            f"               <value>{cols_facet}</value>\n"
            "            </componentInstanceProperties>\n"
            "            <componentInstanceProperties>\n"
            "               <name>label</name>\n"
            f"               <value>{esc(sec_label)}</value>\n"
            "            </componentInstanceProperties>\n"
            "            <componentName>flexipage:fieldSection</componentName>\n"
            f"            <identifier>{key}_fieldSection</identifier>\n"
            + vis +
            "         </componentInstance>\n"
            "      </itemInstances>\n")

    xml = (HDR + '<FlexiPage xmlns="http://soap.sforce.com/2006/04/metadata">\n'
           + "".join(facets) +
           "   <flexiPageRegions>\n"
           "      <itemInstances>\n"
           "         <componentInstance>\n"
           "            <componentName>force:highlightsPanel</componentName>\n"
           "            <identifier>force_highlightsPanel</identifier>\n"
           "         </componentInstance>\n"
           "      </itemInstances>\n"
           "      <name>header</name>\n"
           "      <type>Region</type>\n"
           "   </flexiPageRegions>\n"
           "   <flexiPageRegions>\n" + "".join(main_items) +
           "      <name>main</name>\n"
           "      <type>Region</type>\n"
           "   </flexiPageRegions>\n"
           "   <flexiPageRegions>\n"
           "      <itemInstances>\n"
           "         <componentInstance>\n"
           "            <componentName>force:relatedListContainer</componentName>\n"
           "            <identifier>force_relatedListContainer</identifier>\n"
           "         </componentInstance>\n"
           "      </itemInstances>\n"
           "      <name>sidebar</name>\n"
           "      <type>Region</type>\n"
           "   </flexiPageRegions>\n"
           f"   <masterLabel>{esc(label)}</masterLabel>\n"
           f"   <sobjectType>{sobject}</sobjectType>\n"
           "   <template>\n"
           "      <name>flexipage:recordHomeTemplateDesktop</name>\n"
           "      <properties>\n"
           "         <name>enablePageActionConfig</name>\n"
           "         <value>false</value>\n"
           "      </properties>\n"
           "   </template>\n"
           "   <type>RecordPage</type>\n"
           "</FlexiPage>\n")

    os.makedirs(ROOT, exist_ok=True)
    with open(os.path.join(ROOT, f"{page_name}.flexipage-meta.xml"), "w",
              encoding="utf-8") as f:
        f.write(xml)


# ----------------------------------------------------- Installed Machine page
# Record.Name is deliberately absent: an auto-number name field is rejected
# with "isn't allowed in the main region". The highlights panel shows it.
build_page(
    "Installed_Machine_Page", "Installed Machine Page", "Installed_Machine__c",
    [
        ("machineDetails", "Machine Details", None, [
            [("Machine_Code__c", None),
             ("Serial_Number__c", None),
             ("Customer__c", None)],
            [("Machine_Model__c", "required"),
             ("Machine_Type__c", "readonly"),
             ("Region__c", "readonly")],
        ]),
        ("warrantyHealth", "Warranty and Health", None, [
            [("Commissioning_Date__c", None),
             ("Warranty_End_Date__c", "readonly"),
             ("Warranty_Status__c", "readonly")],
            [("Health_Status__c", None),
             ("Warranty_Renewal_Opp_Created__c", None)],
        ]),
        # Only appears once the machine has been flagged by MachineFailureService.
        ("qualityReview", "Quality Review",
         ("{!Record.Quality_Review_Flag__c}", "EQUAL", "true"), [
            [("Quality_Review_Flag__c", None)],
            [("Machine_Seq__c", "readonly")],
        ]),
        ("financials", "Financials", None, [
            [("Sale_Value__c", None),
             ("Total_Labour_Cost__c", "readonly"),
             ("Total_Parts_Cost__c", None)],
            [("Total_AMC_Revenue__c", None),
             ("Profit__c", "readonly")],
        ]),
    ])

# ------------------------------------------------------------------ Case page
build_page(
    "Case_Record_Page", "Case Record Page", "Case",
    [
        ("caseDetails", "Case Details", None, [
            [("Subject", None),
             ("Status", None),
             ("Priority", None)],
            [("Type", None),
             ("Origin", None),
             ("AccountId", None)],
        ]),
        ("breakdownDetails", "Breakdown Details",
         ("{!Record.Type}", "EQUAL", "Breakdown"), [
            [("Installed_Machine__c", None)],
            [("Machine_Model__c", None)],
        ]),
        ("slaAlert", "SLA Alert",
         ("{!Record.SLA_Breached__c}", "EQUAL", "true"), [
            [("SLA_Breached__c", None)],
            [],
        ]),
        ("caseDescription", "Description", None, [
            [("Description", None)],
            [],
        ]),
    ])

print("generated Installed_Machine_Page and Case_Record_Page")
