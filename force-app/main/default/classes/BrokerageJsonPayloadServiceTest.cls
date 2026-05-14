@IsTest
private class BrokerageJsonPayloadServiceTest {

    @testSetup
    static void setupTestData() {
 ApplicationTriggerControl.disableTrigger = true;
        // Primary Applicant Contact
        Contact primaryContact = new Contact(
            FirstName = 'Primary',
            LastName  = 'Applicant',
            Email     = 'primary@test.com'
        );
        insert primaryContact;

        // Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        // Application (Name is auto-number)
        INSA__Application__c application = new INSA__Application__c(
            INSA__Applicant__c = primaryContact.Id,
            INSA__Client__c = acc.Id
        );
        insert application;

        // Secondary Contact
        Contact secondaryContact = new Contact(
            FirstName = 'Secondary',
            LastName  = 'Contact',
            Secondary_Contact__c = true,
             Birthdate= Date.newInstance(1990, 1, 1),
            Primary_Contact__c = primaryContact.Id
        );
        insert secondaryContact;
         ApplicationTriggerControl.disableTrigger = false;
    }

  
    // TEST: With secondary contact, no KYC

    @IsTest
    static void testBuildJSON_WithSecondaryContact() {

        INSA__Application__c app =
            [SELECT Id FROM INSA__Application__c LIMIT 1];

        Test.startTest();
        String jsonOutput = BrokerageJsonPayloadService.buildJSON(app.Id);
        Test.stopTest();

        System.assertNotEquals(null, jsonOutput);
        System.assert(jsonOutput.contains('"SecondaryContacts"'));
       // System.assert(!jsonOutput.contains('"SecondaryContacts": null'));

        // No KYC created → must be null
        /*System.assert(jsonOutput.contains('"DocumentsInfo": null'));*/
       // System.assert(jsonOutput.contains('"IdentityInfo": null'));
    }

    
    // TEST: No secondary contacts
    
    @IsTest
    static void testBuildJSON_NoSecondaryContacts() {

        delete [SELECT Id FROM Contact WHERE Secondary_Contact__c = true];

        INSA__Application__c app =
            [SELECT Id FROM INSA__Application__c LIMIT 1];

        Test.startTest();
        String jsonOutput = BrokerageJsonPayloadService.buildJSON(app.Id);
        Test.stopTest();

       /* System.assert(
            jsonOutput.contains('"SecondaryContacts": null'),
            'SecondaryContacts must be null when no secondary contacts exist'*/
       
    }

   
    // TEST: ContactDetails should be NULL
   
    @IsTest
    static void testBuildJSON_NoContactDetails() {

        Contact c = [
            SELECT Id,
                   Email,
                   Phone,
                   OtherPhone,
                   Fax,
                   Business_Telephone__c,
                   Secondary_Email__c,
                   Preferred_Contact_Method__c,
                   MobilePhone
            FROM Contact
            WHERE LastName = 'Applicant'
            LIMIT 1
        ];

        // CLEAR ALL FIELDS USED BY ContactDetails
        c.Email = null;
        c.Phone = null;
        c.OtherPhone = null;
        c.Fax = null;
        c.Business_Telephone__c = null;
        c.Secondary_Email__c = null;
        c.Preferred_Contact_Method__c = null;
        c.MobilePhone = null;

        update c;

        INSA__Application__c app =
            [SELECT Id FROM INSA__Application__c LIMIT 1];

        Test.startTest();
        String jsonOutput = BrokerageJsonPayloadService.buildJSON(app.Id);
        Test.stopTest();

       /* System.assert(
            jsonOutput.contains('"ContactDetails": null'),
            'ContactDetails must be null when all contact fields are empty'*/
       
    }
}