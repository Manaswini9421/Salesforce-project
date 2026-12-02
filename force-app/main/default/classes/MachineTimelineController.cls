/**
 * Controller for the machineTimeline component.
 * Gathers one machine's whole history - installation, warranty, AMC, visits, breakdowns -
 * into a single ordered list, newest first.
 */
public with sharing class MachineTimelineController {

    public class TimelineEvent implements Comparable {
        @AuraEnabled public Datetime eventDate;
        @AuraEnabled public String category;
        @AuraEnabled public String title;
        @AuraEnabled public String description;
        @AuraEnabled public String iconName;

        public TimelineEvent(Datetime eventDate, String category, String title,
                             String description, String iconName) {
            this.eventDate = eventDate;
            this.category = category;
            this.title = title;
            this.description = description;
            this.iconName = iconName;
        }

        public Integer compareTo(Object other) {          // newest first
            TimelineEvent o = (TimelineEvent) other;
            if (eventDate == o.eventDate) { return 0; }
            return (eventDate > o.eventDate) ? -1 : 1;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<TimelineEvent> getTimeline(Id machineId) {
        try {
            List<TimelineEvent> events = new List<TimelineEvent>();

            Installed_Machine__c m = [SELECT Id, Machine_Code__c, Commissioning_Date__c, Warranty_End_Date__c
                                      FROM Installed_Machine__c WHERE Id = :machineId
                                      WITH USER_MODE LIMIT 1];

            if (m.Commissioning_Date__c != null) {
                events.add(new TimelineEvent(atMidnight(m.Commissioning_Date__c), 'Installation',
                    'Machine commissioned', m.Machine_Code__c + ' went into service.', 'standard:product'));
            }
            if (m.Warranty_End_Date__c != null) {
                events.add(new TimelineEvent(atMidnight(m.Warranty_End_Date__c), 'Warranty',
                    'Warranty ends', 'Standard warranty coverage ends on this date.', 'standard:entitlement'));
            }

            // AMC details are hidden from users who cannot read AMC Contracts (for example engineers).
            if (Schema.sObjectType.AMC_Contract__c.isAccessible()) {
                for (AMC_Contract__c a : [SELECT Name, Start_Date__c, End_Date__c, Status__c
                                          FROM AMC_Contract__c WHERE Installed_Machine__c = :machineId
                                          WITH USER_MODE]) {
                    if (a.Start_Date__c != null) {
                        events.add(new TimelineEvent(atMidnight(a.Start_Date__c), 'AMC',
                            'AMC started (' + a.Name + ')', 'Status: ' + a.Status__c, 'standard:contract'));
                    }
                    if (a.End_Date__c != null) {
                        events.add(new TimelineEvent(atMidnight(a.End_Date__c), 'AMC',
                            'AMC ends (' + a.Name + ')', 'Renewal falls due around this date.', 'standard:contract'));
                    }
                }
            }

            for (Service_Visit__c v : [SELECT Name, Visit_Date__c, Visit_Status__c, Work_Done__c, Engineer__r.Name
                                       FROM Service_Visit__c WHERE Installed_Machine__c = :machineId
                                       WITH USER_MODE ORDER BY Visit_Date__c DESC LIMIT 50]) {
                if (v.Visit_Date__c == null) { continue; }
                String who = (v.Engineer__r != null) ? v.Engineer__r.Name : 'Unassigned';
                String work = String.isBlank(v.Work_Done__c) ? '' : ' - ' + v.Work_Done__c.abbreviate(200);
                events.add(new TimelineEvent(v.Visit_Date__c, 'Service Visit',
                    'Visit ' + v.Name + ' (' + v.Visit_Status__c + ')', 'Engineer: ' + who + work,
                    'standard:service_appointment'));
            }

            for (Case c : [SELECT CaseNumber, Subject, Type, Status, CreatedDate FROM Case
                           WHERE Installed_Machine__c = :machineId
                           WITH USER_MODE ORDER BY CreatedDate DESC LIMIT 50]) {
                String label = (c.Type == 'Breakdown') ? 'Breakdown' : String.valueOf(c.Type);
                events.add(new TimelineEvent(c.CreatedDate, label,
                    label + ': ' + c.Subject, 'Case ' + c.CaseNumber + ', status ' + c.Status, 'standard:case'));
            }

            events.sort();
            return events;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    private static Datetime atMidnight(Date d) {
        return Datetime.newInstance(d, Time.newInstance(0, 0, 0, 0));
    }
}
