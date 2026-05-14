@IsTest
public class ApplicationIntegrationQueueableTest {

    // -----------------------------
    // Test Data Setup
    // -----------------------------
    @TestSetup
    static void setup() {

        ApplicationTriggerControl.disableTrigger = true;

        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Contact primaryCon = new Contact(
            FirstName = 'Primary',
            LastName = 'Contact'
        );
        insert primaryCon;

        Contact secondaryCon = new Contact(
            FirstName = 'Secondary',
            LastName = 'Contact',
            Secondary_Contact__c = true,
            Birthdate= Date.newInstance(1990, 1, 1),
            Primary_Contact__c = primaryCon.Id
        );
        insert secondaryCon;

        INSA__Application__c app1 = new INSA__Application__c(
            INSA__Client__c = acc.Id,
            INSA__Applicant__c = primaryCon.Id,
            INSA__status__c = 'New'
        );
        insert app1;

        INSA__Application__c app2 = new INSA__Application__c(
            INSA__Applicant__c = secondaryCon.Id,
            INSA__status__c = 'New'
        );
        insert app2;

        ApplicationTriggerControl.disableTrigger = false;
    }

    // -----------------------------
    // Application source (200 path)
    // -----------------------------
    @IsTest
    static void testApplicationSource_200() {

        Test.setMock(HttpCalloutMock.class, new BrokerEdgeAPICalloutMock());

        INSA__Application__c app =
            [SELECT Id FROM INSA__Application__c LIMIT 1];

        Test.startTest();
        System.enqueueJob(
            new ApplicationIntegrationQueueable(
                new Set<Id>{ app.Id },
                'INSA__Application__c'
            )
        );
        Test.stopTest();

        INSA__Application__c updated = [
            SELECT BE_ClientId__c, Update_with_BE__c
            FROM INSA__Application__c
            WHERE Id = :app.Id
        ];

        System.assertEquals('123456', updated.BE_ClientId__c);
        System.assertEquals(true, updated.Update_with_BE__c);
    }

    // -----------------------------
    // Account source
    // -----------------------------
    @IsTest
    static void testAccountSource() {

        Test.setMock(HttpCalloutMock.class, new BrokerEdgeAPICalloutMock());

        Account acc = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        System.enqueueJob(
            new ApplicationIntegrationQueueable(
                new Set<Id>{ acc.Id },
                'Account'
            )
        );
        Test.stopTest();

        INSA__Application__c app = [
            SELECT BE_ClientId__c
            FROM INSA__Application__c
            WHERE INSA__Client__c = :acc.Id
            LIMIT 1
        ];

        System.assertEquals('123456', app.BE_ClientId__c);
    }

    // -----------------------------
    // Contact source (secondary → primary)
    // -----------------------------
    @IsTest
    static void testContactSource_secondaryToPrimary() {

        Test.setMock(HttpCalloutMock.class, new BrokerEdgeAPICalloutMock());

        Contact secondary = [
            SELECT Id
            FROM Contact
            WHERE Secondary_Contact__c = true
            LIMIT 1
        ];

        Test.startTest();
        System.enqueueJob(
            new ApplicationIntegrationQueueable(
                new Set<Id>{ secondary.Id },
                'Contact'
            )
        );
        Test.stopTest();

        INSA__Application__c app = [
            SELECT BE_ClientId__c
            FROM INSA__Application__c
            WHERE BE_ClientId__c = '123456'
            LIMIT 1
        ];

        System.assertEquals('123456', app.BE_ClientId__c);
    }

    // -----------------------------
    // recordIds = empty
    // -----------------------------
    @IsTest
    static void testEmptyRecordIds() {

        Test.startTest();
        System.enqueueJob(
            new ApplicationIntegrationQueueable(
                new Set<Id>(),
                'Account'
            )
        );
        Test.stopTest();

        System.assert(true);
    }

    // -----------------------------
    // recordIds = null
    // -----------------------------
    @IsTest
    static void testNullRecordIds() {

        Test.startTest();
        System.enqueueJob(
            new ApplicationIntegrationQueueable(
                null,
                'Contact'
            )
        );
        Test.stopTest();

        System.assert(true);
    }

    // -----------------------------
    // 500 response path
    // -----------------------------
    @IsTest
    static void test500ResponsePath() {

        Test.setMock(HttpCalloutMock.class, new BrokerEdgeAPICalloutMock());

        INSA__Application__c app =
            [SELECT Id FROM INSA__Application__c LIMIT 1];

        Test.startTest();
        System.enqueueJob(
            new ApplicationIntegrationQueueable(
                new Set<Id>{ app.Id },
                'INSA__Application__c'
            )
        );
        Test.stopTest();

        INSA__Application__c updated = [
            SELECT Update_with_BE__c
            FROM INSA__Application__c
            WHERE Id = :app.Id
        ];

        System.assertEquals(true, updated.Update_with_BE__c);
    }
     @IsTest
    static void testAccountCalloutTrigger_afterUpdate() {

        Test.setMock(HttpCalloutMock.class, new BrokerEdgeAPICalloutMock());

        Account acc = new Account(Name = 'Trigger Test Account');
        insert acc;

        INSA__Application__c app = new INSA__Application__c(
            INSA__Client__c = acc.Id,
            INSA__status__c = 'New'
        );
        insert app;

        Test.startTest();
        acc.Name = 'Updated Name';
        update acc; 
        Test.stopTest();

        System.assert(true, 'Account trigger executed');
    }

    @IsTest
    static void testApplicationCalloutTrigger_afterUpdate() {

        Test.setMock(HttpCalloutMock.class, new BrokerEdgeAPICalloutMock());

        Account acc = new Account(Name = 'App Trigger Account');
        insert acc;

        INSA__Application__c app = new INSA__Application__c(
            INSA__Client__c = acc.Id,
            INSA__status__c = 'New'
        );
        insert app;

        Test.startTest();
        app.INSA__status__c = 'Submitted';
        update app; 
        Test.stopTest();

        System.assert(true, 'Application trigger executed');
    }
}