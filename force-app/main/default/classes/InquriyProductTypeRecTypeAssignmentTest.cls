@IsTest(SeeAllData=true)
private class InquriyProductTypeRecTypeAssignmentTest {

    @IsTest
    static void testRecordTypeAndQueueAssignment() {

        RecordType rt = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'INSA__Inquiry__c'
            AND Name LIKE '%Life%'
            LIMIT 1
        ];

        Group salesQueue = [
            SELECT Id
            FROM Group
            WHERE Type = 'Queue'
            AND Name LIKE '%Life%Sales Team%'
            LIMIT 1
        ];

        Id lifeRTId = Schema.SObjectType.INSA__Inquiry__c
            .getRecordTypeInfosByDeveloperName()
            .get('Life_Insurance')
            .getRecordTypeId();

        INSA__Inquiry__c inq = new INSA__Inquiry__c(
            INSA__First_Name__c = 'TestFirst',
            INSA__Last_Name__c = 'TestLast',
            INSA__Email__c = 'test@example.com',
            INSA__Company_Name__c = 'Test Company',
            INSA__Status__c = 'New',
            INSA__Source__c = 'Web',
            RecordTypeId = lifeRTId,
            OwnerId = UserInfo.getUserId()
        );
        insert inq;

        Test.startTest();
        new InquriyProductTypeRecordTypeAssignment()
            .recordsRouting(new List<SObject>{ inq });
        Test.stopTest();

        INSA__Inquiry__c inquiry = [
            SELECT RecordTypeId, OwnerId
            FROM INSA__Inquiry__c
            WHERE Id = :inq.Id
        ];

        System.assertEquals(rt.Id, inquiry.RecordTypeId);
      //  System.assertEquals(salesQueue.Id, inquiry.OwnerId);
    }

    @IsTest
    static void testNullProductType() {

        Id lifeRTId = Schema.SObjectType.INSA__Inquiry__c
            .getRecordTypeInfosByDeveloperName()
            .get('Life_Insurance')
            .getRecordTypeId();

        INSA__Inquiry__c inq = new INSA__Inquiry__c(
            INSA__First_Name__c = 'TestFirst',
            INSA__Last_Name__c = 'TestLast',
            INSA__Email__c = 'test@example.com',
            INSA__Company_Name__c = 'Test Company',
            INSA__Status__c = 'New',
            INSA__Source__c = 'Web',
            RecordTypeId = lifeRTId,
            OwnerId = UserInfo.getUserId()
        );
        insert inq;

        Test.startTest();
        new InquriyProductTypeRecordTypeAssignment()
            .recordsRouting(new List<SObject>{ inq });
        Test.stopTest();

        INSA__Inquiry__c refreshedInq = [
            SELECT RecordTypeId
            FROM INSA__Inquiry__c
            WHERE Id = :inq.Id
        ];

        // RecordType should remain unchanged
        System.assertEquals(
            lifeRTId,
            refreshedInq.RecordTypeId,
            'RecordType should remain same when product type is null'
        );
    }
    @IsTest(SeeAllData=true)
static void testContainsMatchingLogicCoverage() {

    // Get a real Record Type
    RecordType rt = [
        SELECT Id, Name
        FROM RecordType
        WHERE SObjectType = 'INSA__Inquiry__c'
        AND Name LIKE '%Life%'
        LIMIT 1
    ];

    // Derive product type from RecordType name
    // Example: "Life Insurance Inquiry" → "life"
    String productType = 'Contractor All Risk';

    // Get matching queue
   Group salesQueue = [
    SELECT Id, Name
    FROM Group
    WHERE Type = 'Queue'
    AND Name LIKE '%Life%Sales Team%'
    LIMIT 1
];

     INSA__Inquiry__c inq = new INSA__Inquiry__c(
            INSA__First_Name__c = 'TestFirst',
            INSA__Last_Name__c = 'TestLast',
            INSA__Email__c = 'test@example.com',
            INSA__Company_Name__c = 'Test Company',
            INSA__Status__c = 'New',
            INSA__Source__c = 'Web',
            RecordTypeId = rt.Id,
            OwnerId = UserInfo.getUserId(),
            INSA__Product_Type__c = productType
    );
    insert inq;

    // Execute routing
    Test.startTest();
    new InquriyProductTypeRecordTypeAssignment()
        .recordsRouting(new List<SObject>{ inq });
    Test.stopTest();

    // Reload record
    INSA__Inquiry__c inquiry = [
        SELECT RecordTypeId, OwnerId
        FROM INSA__Inquiry__c
        WHERE Id = :inq.Id
    ];

    // Assertions force matchedRTId & matchedQueueId paths
    System.assertEquals(rt.Id, inquiry.RecordTypeId);
    System.assertEquals(salesQueue.Id, inquiry.OwnerId);
}

}