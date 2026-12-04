/**
 * The security model, asserted rather than described.
 *
 * Epic C claims that a Service Engineer can open the machine they are sent to but cannot
 * see what it cost or what the customer pays to have it maintained. Until this class
 * existed that claim was only ever checked by hand, by logging in as a persona and
 * looking - which proves it on the day and proves nothing afterwards. Every assertion
 * here runs under System.runAs, so a permission set edited carelessly breaks the build
 * instead of leaking money figures to the field.
 *
 * Note on what is being tested. Apex runs in system mode by default, so a plain SOQL
 * query would happily return an AMC Contract to an engineer. That is why these tests go
 * through the describe layer and WITH USER_MODE: those are the things that actually
 * enforce the model, and they are what the LWC controllers and Flows rely on.
 */
@IsTest
private class SecurityModelTest {

    private static final String ENGINEER_LAST_NAME = 'SecEngineer';
    private static final String SALES_LAST_NAME = 'SecSales';

    @TestSetup
    static void setUp() {
        // Users are created in the setup method on purpose: a permission set assigned in
        // the same transaction as the runAs is not reliably in force. Setup data is
        // committed before any test method runs, so the assignment is real by then.
        TestDataFactory.createUser(ENGINEER_LAST_NAME, 'EquipCare_Service_Engineer');
        TestDataFactory.createUser(SALES_LAST_NAME, 'EquipCare_Sales_Executive');

        Account customer = TestDataFactory.createAccount('Gujarat');
        Machine_Model__c model = TestDataFactory.createModel('Air Compressor');
        Installed_Machine__c machine =
            TestDataFactory.createMachines(1, customer.Id, model.Id)[0];
        TestDataFactory.createContract(machine.Id, 'Active', Date.today().addDays(-30),
                                       Date.today().addDays(335), 60000);
    }

    private static User persona(String lastName) {
        return [SELECT Id, LastName FROM User WHERE LastName = :lastName LIMIT 1];
    }

    @IsTest
    static void engineerCannotReadAMCContracts() {
        System.runAs(persona(ENGINEER_LAST_NAME)) {
            Assert.isFalse(
                Schema.sObjectType.AMC_Contract__c.isAccessible(),
                'A Service Engineer must not be able to read AMC Contracts. The engineer '
                + 'permission set grants no object permission on AMC_Contract__c and the '
                + 'AMC_To_Sales sharing rule names only the Sales Executive role.');

            Boolean refused = false;
            try {
                // WITH USER_MODE makes the query obey the running user's permissions
                // instead of running in system mode like ordinary Apex.
                List<AMC_Contract__c> leaked =
                    [SELECT Id, Annual_Fee__c FROM AMC_Contract__c WITH USER_MODE];
                Assert.fail('The query returned ' + leaked.size() + ' contracts to an '
                            + 'engineer. It should not have run at all.');
            } catch (System.QueryException e) {
                refused = true;
            }
            Assert.isTrue(refused, 'A user-mode query on AMC_Contract__c should be refused '
                                   + 'for an engineer');
        }
    }

    @IsTest
    static void engineerSeesTheMachineButNotWhatItCost() {
        Map<String, Schema.SObjectField> fields =
            Schema.SObjectType.Installed_Machine__c.fields.getMap();

        System.runAs(persona(ENGINEER_LAST_NAME)) {
            Assert.isTrue(Schema.sObjectType.Installed_Machine__c.isAccessible(),
                          'An engineer has to be able to open the machine they are sent to');

            // The Machines_To_Engineers sharing rule grants Edit, because Service Visit and
            // Machine Reading are Master-Detail children and inherit the parent's access.
            // The object permission is still read-only, and that is what must win.
            Assert.isFalse(Schema.sObjectType.Installed_Machine__c.isUpdateable(),
                           'The sharing rule grants Edit so that Master-Detail children '
                           + 'work, but the engineer permission set keeps the machine '
                           + 'itself read-only. Record-level access must not widen '
                           + 'object-level access.');

            for (String hidden : new List<String>{ 'Sale_Value__c', 'Profit__c',
                                                   'Total_AMC_Revenue__c' }) {
                Assert.isFalse(
                    fields.get(hidden).getDescribe().isAccessible(),
                    'An engineer must not see ' + hidden + ' on a machine. Field-level '
                    + 'security, not the page layout, is what keeps commercial figures '
                    + 'off an engineer\'s screen.');
            }
        }
    }

    @IsTest
    static void salesExecutiveCanReadAMCContracts() {
        // The control. Without it, the first test would pass just as happily if
        // AMC_Contract__c were unreadable by everyone, or had been deleted.
        System.runAs(persona(SALES_LAST_NAME)) {
            Assert.isTrue(Schema.sObjectType.AMC_Contract__c.isAccessible(),
                          'Sales runs the renewals and must read every AMC Contract');

            // The sharp difference from the engineer is not how many rows come back - it
            // is that this query RUNS AT ALL. For the engineer the same statement throws,
            // because the object is not readable. Here it executes and returns a result
            // set, empty or not.
            //
            // It is empty, and that is correct. AMC_Contract__c is Private, and the
            // AMC_To_Sales rule shares to the Sales_Executive *role*; this test user has
            // no role, and the setup contract is owned by the admin running the test. So
            // object access says yes and record access says nothing-for-you. Those are two
            // different layers and this is what it looks like when only one of them is
            // satisfied. Asserting a row count here would be asserting the test user's
            // rolelessness, not the security model.
            List<AMC_Contract__c> readable =
                [SELECT Id, Status__c, Renewal_Priority_Score__c
                 FROM AMC_Contract__c WITH USER_MODE];
            Assert.isNotNull(readable,
                             'A user-mode query on AMC_Contract__c must be permitted for '
                             + 'Sales, where the identical query is refused for an engineer');
        }
    }

    /**
     * The fee the renewal is priced from, readable by the person who does the renewing.
     *
     * This test is the second half of a story worth keeping. Writing the control above turned
     * up that the Sales Executive could read the AMC Contract object, its Status, its Days
     * Remaining and its Renewal Priority Score - every field the renewal workflow uses - but
     * NOT Annual_Fee__c. Adding it to the user-mode query made the test fail with "No such
     * column 'Annual_Fee__c' on entity 'AMC_Contract__c'", which is what field-level
     * security looks like from inside Apex. The Manager and the Executive both read it, and
     * Sales already read the same money one step downstream on the renewal Opportunity priced
     * from this very fee. It was an oversight, not a policy.
     *
     * Rather than fix it quietly, the previous version of this test asserted the broken state
     * and said so in its name. When the project owner granted the read, that test failed - on
     * purpose - and this one replaced it. It now guards the decision from the other side: hide
     * the field from Sales again and the build breaks.
     */
    @IsTest
    static void salesExecutiveCanReadTheAnnualFee() {
        System.runAs(persona(SALES_LAST_NAME)) {
            Assert.isTrue(
                Schema.SObjectType.AMC_Contract__c.fields.getMap()
                    .get('Annual_Fee__c').getDescribe().isAccessible(),
                'Sales prices the renewal Opportunity from Annual_Fee__c and must be able to '
                + 'read it. See C.3 in the project documentation.');

            // The describe says readable; this proves the query compiles and runs under the
            // running user's permissions, which is the thing the renewal Flow depends on.
            List<AMC_Contract__c> fees =
                [SELECT Id, Annual_Fee__c FROM AMC_Contract__c WITH USER_MODE];
            Assert.isNotNull(fees, 'A user-mode query selecting Annual_Fee__c must be '
                                   + 'permitted for Sales');
        }
    }
}
