/**
 * Controller for the machineHealthDashboard component.
 * getHealth is read-only and cacheable; simulateReading writes, so it is imperative.
 * The insert fires MachineReadingTrigger in the same transaction, so by the time the
 * component asks again the health record is already updated - the button demonstrates
 * the real pipeline, not a mock.
 */
public with sharing class MachineHealthController {

    public class HealthSnapshot {
        @AuraEnabled public Id machineId;
        @AuraEnabled public String machineCode;
        @AuraEnabled public String machineType;
        @AuraEnabled public String healthStatus;
        @AuraEnabled public Boolean qualityFlag;
        @AuraEnabled public Decimal healthScore;
        @AuraEnabled public String riskLevel;
        @AuraEnabled public String reason;
        @AuraEnabled public Datetime lastAssessment;
        @AuraEnabled public Decimal temperature;
        @AuraEnabled public Decimal vibration;
        @AuraEnabled public Decimal operatingHours;
        @AuraEnabled public Datetime readingTime;
        @AuraEnabled public Decimal maxTemperature;
        @AuraEnabled public Decimal maxVibration;
    }

    @AuraEnabled(cacheable=true)
    public static HealthSnapshot getHealth(Id machineId) {
        try {
            Installed_Machine__c m = [SELECT Id, Machine_Code__c, Machine_Type__c, Health_Status__c,
                                             Quality_Review_Flag__c
                                      FROM Installed_Machine__c WHERE Id = :machineId
                                      WITH USER_MODE LIMIT 1];

            HealthSnapshot s = new HealthSnapshot();
            s.machineId = m.Id;
            s.machineCode = m.Machine_Code__c;
            s.machineType = m.Machine_Type__c;
            s.healthStatus = m.Health_Status__c;
            s.qualityFlag = m.Quality_Review_Flag__c;

            List<Machine_Health__c> health = [SELECT Health_Score__c, Risk_Level__c, Reason__c, Last_Assessment__c
                                              FROM Machine_Health__c WHERE Installed_Machine__c = :machineId
                                              WITH USER_MODE ORDER BY LastModifiedDate DESC LIMIT 1];
            if (!health.isEmpty()) {
                s.healthScore = health[0].Health_Score__c;
                s.riskLevel = health[0].Risk_Level__c;
                s.reason = health[0].Reason__c;
                s.lastAssessment = health[0].Last_Assessment__c;
            }

            List<Machine_Reading__c> readings = [SELECT Temperature__c, Vibration__c, Operating_Hours__c,
                                                        Reading_Timestamp__c
                                                 FROM Machine_Reading__c WHERE Installed_Machine__c = :machineId
                                                 WITH USER_MODE ORDER BY Reading_Timestamp__c DESC LIMIT 1];
            if (!readings.isEmpty()) {
                s.temperature = readings[0].Temperature__c;
                s.vibration = readings[0].Vibration__c;
                s.operatingHours = readings[0].Operating_Hours__c;
                s.readingTime = readings[0].Reading_Timestamp__c;
            }

            Machine_Threshold__mdt t = MachineThresholdProvider.forType(m.Machine_Type__c);
            if (t != null) {
                s.maxTemperature = t.Max_Temperature__c;
                s.maxVibration = t.Max_Vibration__c;
            }
            return s;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // scenario: Normal, Warning or Abnormal. Builds a reading from the machine type's limits,
    // so the demo reacts exactly like a real sensor reading would.
    @AuraEnabled
    public static void simulateReading(Id machineId, String scenario) {
        try {
            Installed_Machine__c m = [SELECT Id, Machine_Type__c FROM Installed_Machine__c
                                      WHERE Id = :machineId WITH USER_MODE LIMIT 1];
            Machine_Threshold__mdt t = MachineThresholdProvider.forType(m.Machine_Type__c);
            if (t == null) {
                throw new AuraHandledException('No threshold is configured for ' + m.Machine_Type__c);
            }

            Decimal factor = 0.60;
            if (scenario == 'Warning') { factor = 0.90; }
            if (scenario == 'Abnormal') { factor = 1.15; }

            Decimal hours = 1000;
            List<Machine_Reading__c> last = [SELECT Operating_Hours__c FROM Machine_Reading__c
                                             WHERE Installed_Machine__c = :machineId
                                             WITH USER_MODE ORDER BY Reading_Timestamp__c DESC LIMIT 1];
            if (!last.isEmpty() && last[0].Operating_Hours__c != null) {
                hours = last[0].Operating_Hours__c + 8;
            }

            insert as user new Machine_Reading__c(
                Installed_Machine__c = machineId,
                Temperature__c = (t.Max_Temperature__c * factor).setScale(1),
                Vibration__c = (t.Max_Vibration__c * factor).setScale(2),
                Operating_Hours__c = hours,
                Reading_Timestamp__c = Datetime.now());
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}
