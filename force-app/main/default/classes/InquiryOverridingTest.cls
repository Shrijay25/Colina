@IsTest
global class InquiryOverridingTest {

    @IsTest
    static void testRecordsRouting() {
        // Arrange
        InquiryOverriding handler = new InquiryOverriding();
        List<SObject> records = new List<SObject>();

        // Act
        Test.startTest();
        handler.recordsRouting(records);
        Test.stopTest();

        // Assert
        System.assert(true); // method executed without error
    }
}