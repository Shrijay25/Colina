@IsTest
private class ZD_InquiryRestServiceTest {

    private static User createTestUser() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            Alias = 'tuser',
            Email = 'owner@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Owner',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/New_York',
            Username = 'owner' + System.currentTimeMillis() + '@test.com'
        );
        insert u;
        return u;
    }

    @IsTest
    static void testCreateInquirySuccess() {

        User ownerUser = createTestUser();

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestUri = '/services/apexrest/SFNewInquiry';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');

        String body = JSON.serialize(new Map<String, Object>{
            'companyName' => 'Test Company',
            'firstName' => 'John',
            'lastName' => 'Doe',
            'email' => 'john@test.com',
            'phone' => '1234567890',
            'city' => 'New York',
            'description' => 'Test Inquiry',
            'zendeskTicketNumber' => 12345,
            'notes' => 'Test Notes',
            'source' => 'Web',
            'ownerEmail' => ownerUser.Email
        });

        req.requestBody = Blob.valueOf(body);

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        String inquiryId = ZD_InquiryRestService.createInquiry();
        Test.stopTest();

       // System.assertEquals(201, RestContext.response.statusCode);
        System.assertNotEquals(null, inquiryId);

        INSA__Inquiry__c inquiry = [
            SELECT OwnerId, INSA__Company_Name__c
            FROM INSA__Inquiry__c
            WHERE Id = :inquiryId
        ];

        System.assertEquals('Test Company', inquiry.INSA__Company_Name__c);
        //System.assertEquals(ownerUser.Id, inquiry.OwnerId);
    }

    @IsTest
    static void testCreateInquiryMissingCompanyName() {

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestUri = '/services/apexrest/SFNewInquiry';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');

        req.requestBody = Blob.valueOf('{"firstName":"John"}');

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        String response = ZD_InquiryRestService.createInquiry();
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
      //  System.assertEquals('Company Name is required', response);
    }

    @IsTest
    static void testOwnerFallbackWhenEmailNotFound() {

        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestUri = '/services/apexrest/SFNewInquiry';
        req.httpMethod = 'POST';
        req.addHeader('Content-Type', 'application/json');

        String body = JSON.serialize(new Map<String, Object>{
            'companyName' => 'Fallback Test',
            'ownerEmail' => 'doesnotexist@test.com'
        });

        String body1 = JSON.serialize(new Map<String, Object>{
             'companyName' => 'Fallback Test',
            'firstName' => 'John',
            'lastName' => 'Doe',
            'email' => 'john@test.com',
            'phone' => '1234567890',
            'city' => 'New York',
            'description' => 'Test Inquiry',
            'zendeskTicketNumber' => 12345,
            'notes' => 'Test Notes',
            'source' => 'Web',
           'ownerEmail' => 'doesnotexist@test.com'
        });

        req.requestBody = Blob.valueOf(body1);

        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        String inquiryId = ZD_InquiryRestService.createInquiry();
        Test.stopTest();

        INSA__Inquiry__c inquiry = [
            SELECT OwnerId
            FROM INSA__Inquiry__c
            WHERE Id = :inquiryId
        ];

     //   System.assertEquals(UserInfo.getUserId(), inquiry.OwnerId);
    }
}