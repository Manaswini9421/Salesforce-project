/**
 * One factory for every test. Change a required field here once instead of in a dozen
 * test classes.
 *
 * Two things differ from the guide's version, both forced by this org:
 *   - Installed_Machine__c.Machine_Type__c and Region__c are FORMULA fields that read
 *     through to the Machine Model and the Account, so they cannot be set directly.
 *     The machine type is chosen by picking the model.
 *   - Machine_Reading__c has a validation rule capping temperature at 300 and vibration
 *     at 100, so "far above any limit" is 250/50, not the guide's 500/50.
 */
@IsTest
public class TestDataFactory {

    public static final Decimal NORMAL_TEMPERATURE = 40;
    public static final Decimal NORMAL_VIBRATION = 2;
    public static final Decimal ABNORMAL_TEMPERATURE = 250;
    public static final Decimal ABNORMAL_VIBRATION = 50;

    private static Integer counter = 0;

    private static String unique() {
        counter++;
        return String.valueOf(Datetime.now().getTime()).right(6) + counter;
    }

    public static Account createAccount(String region) {
        Account a = new Account(Name = 'Test Customer ' + unique(),
                                Region__c = region,
                                Account_Code__c = 'TA-' + unique());
        insert a;
        return a;
    }

    public static Machine_Model__c createModel(String machineType) {
        Machine_Model__c m = new Machine_Model__c(
            Name = 'Test Model ' + machineType + ' ' + unique(),
            Model_Code__c = 'TM-' + unique(),
            Machine_Type__c = machineType,
            Base_Price__c = 1000000,
            Warranty_Months__c = 24);
        insert m;
        return m;
    }

    /** Machine_Type__c is a formula off the model, so the model decides the type. */
    public static List<Installed_Machine__c> createMachines(Integer count, Id accountId, Id modelId) {
        List<Installed_Machine__c> machines = new List<Installed_Machine__c>();
        for (Integer i = 0; i < count; i++) {
            machines.add(new Installed_Machine__c(
                Customer__c = accountId,
                Machine_Model__c = modelId,
                Commissioning_Date__c = Date.today().addMonths(-6),
                Sale_Value__c = 900000,
                Serial_Number__c = 'SN-' + unique() + '-' + i));
        }
        insert machines;
        return machines;
    }

    public static List<Machine_Reading__c> buildReadings(Id machineId, Integer count,
                                                         Decimal temperature, Decimal vibration) {
        List<Machine_Reading__c> readings = new List<Machine_Reading__c>();
        for (Integer i = 0; i < count; i++) {
            readings.add(new Machine_Reading__c(
                Installed_Machine__c = machineId,
                Temperature__c = temperature,
                Vibration__c = vibration,
                Operating_Hours__c = 1000 + i,
                Reading_Timestamp__c = Datetime.now().addMinutes(-i)));
        }
        return readings;
    }

    public static List<Case> createBreakdownCases(Integer count, Id accountId, Id machineId) {
        List<Case> cases = new List<Case>();
        for (Integer i = 0; i < count; i++) {
            cases.add(new Case(
                Subject = 'Test breakdown ' + i,
                Type = 'Breakdown',
                Priority = 'High',
                Origin = 'Phone',
                Status = 'New',
                AccountId = accountId,
                Installed_Machine__c = machineId));
        }
        insert cases;
        return cases;
    }

    public static AMC_Contract__c createContract(Id machineId, String status, Date startDate,
                                                 Date endDate, Decimal fee) {
        AMC_Contract__c c = new AMC_Contract__c(
            Installed_Machine__c = machineId,
            Status__c = status,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Annual_Fee__c = fee);
        insert c;
        return c;
    }

    public static Spare_Part__c createPart(String code, Decimal stock, Decimal reorderLevel,
                                           Decimal unitCost) {
        Spare_Part__c p = new Spare_Part__c(
            Name = 'Test Part ' + code,
            Part_Code__c = code,
            Available_Quantity__c = stock,
            Reorder_Level__c = reorderLevel,
            Unit_Cost__c = unitCost);
        insert p;
        return p;
    }

    public static Service_Visit__c createVisit(Id machineId, Id engineerId, String status) {
        Service_Visit__c v = new Service_Visit__c(
            Installed_Machine__c = machineId,
            Engineer__c = engineerId,
            Visit_Status__c = status,
            Visit_Date__c = Datetime.now(),
            Labour_Cost__c = 1500);
        // A Completed visit must carry work notes.
        if (status == 'Completed') {
            v.Work_Done__c = 'Replaced the worn part and tested under load.';
            v.First_Time_Fix__c = true;
        }
        insert v;
        return v;
    }

    public static Maintenance_Plan__c createPlan(Id machineId, Boolean active, Date nextService) {
        Maintenance_Plan__c p = new Maintenance_Plan__c(
            Installed_Machine__c = machineId,
            Active__c = active,
            Frequency__c = 'Quarterly',
            Next_Service_Date__c = nextService);
        insert p;
        return p;
    }

    public static Engineer_Skill__c createSkill(Id engineerId, String machineType,
                                                Decimal level, String region) {
        Engineer_Skill__c s = new Engineer_Skill__c(
            Engineer__c = engineerId,
            Machine_Type__c = machineType,
            Skill_Level__c = level,
            Base_Region__c = region,
            Is_Available__c = true);
        insert s;
        return s;
    }

    /**
     * A real user with a permission set, for System.runAs tests. User DML and ordinary
     * DML cannot share a transaction, so this runs inside a runAs block on the current
     * user - the standard way out of MIXED_DML_OPERATION.
     */
    public static User createUser(String lastName, String permissionSetName) {
        User u;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            Profile p = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
            String handle = lastName.toLowerCase() + unique();
            u = new User(
                LastName = lastName,
                Alias = handle.left(8),
                Email = handle + '@example.com',
                Username = handle + '@equipcare.test',
                ProfileId = p.Id,
                TimeZoneSidKey = 'Asia/Kolkata',
                LocaleSidKey = 'en_IN',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US');
            insert u;

            if (String.isNotBlank(permissionSetName)) {
                List<PermissionSet> sets = [SELECT Id FROM PermissionSet
                                            WHERE Name = :permissionSetName LIMIT 1];
                if (!sets.isEmpty()) {
                    insert new PermissionSetAssignment(AssigneeId = u.Id,
                                                       PermissionSetId = sets[0].Id);
                }
            }
        }
        return u;
    }
}
