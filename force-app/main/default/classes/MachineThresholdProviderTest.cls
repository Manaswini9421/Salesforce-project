@IsTest
private class MachineThresholdProviderTest {

    @IsTest
    static void returnsARowForEveryConfiguredType() {
        for (String type : new List<String>{ 'Air Compressor', 'CNC Machine', 'Hydraulic Press',
                                             'Industrial Pump', 'Vacuum Dryer' }) {
            Machine_Threshold__mdt t = MachineThresholdProvider.forType(type);
            Assert.isNotNull(t, 'Every machine type in the data should have a threshold row: ' + type);
            Assert.areEqual(type, t.Machine_Type__c, 'The row returned should match the type asked for');
        }
    }

    @IsTest
    static void unknownTypeFallsBackToTheDefaults() {
        Machine_Threshold__mdt t = MachineThresholdProvider.forType('Steam Catapult');
        Assert.isNull(t, 'An unconfigured type has no threshold row');
        // The fallbacks exist precisely so a missing row cannot break the nightly batch.
        Assert.areEqual(90, MachineThresholdProvider.windowDays(t), 'Default window is 90 days');
        Assert.areEqual(3, MachineThresholdProvider.failureCount(t), 'Default failure count is 3');
    }

    @IsTest
    static void rowWithBlankSettingsAlsoFallsBack() {
        Machine_Threshold__mdt blank = new Machine_Threshold__mdt();
        Assert.areEqual(90, MachineThresholdProvider.windowDays(blank), 'Blank window falls back to 90');
        Assert.areEqual(3, MachineThresholdProvider.failureCount(blank), 'Blank count falls back to 3');
    }
}
