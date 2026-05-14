@IsTest
private class ApplicationQuestionnaireOverrideTest {

    // Utility: Build Application SObject with required fields used by handler
    private static SObject newApplication(String productType) {
        // The handler treats incoming records as generic SObject and accesses:
        // - Product_Type__c (String)
        // - INSA__Application_Questionnaire__c (Lookup/Id) to be set
        // Use a custom object API name that matches your org setup. If the actual object is different,
        // update 'Application__c' accordingly.
        SObject app = (SObject) Type.forName('INSA__Application__c').newInstance();
        app.put('INSA__Product_Type__c', productType);
        return app;
    }

    @TestSetup
    static void setupData() {
        // Create Application Questionnaires that would be matched by the logic
        // The handler normalizes Product_Type__c to lowercase and underscores.
        // We do not know the exact picklist values allowed for Product_Type__c in this org.
        // To avoid INVALID_OR_NULL_FOR_RESTRICTED_PICKLIST during DML, we avoid DML in before-insert tests,
        // and for before-update tests we insert records WITHOUT setting Product_Type__c, then set the field in-memory.
        List<INSA__Application_Questionnaire__c> questionnaires = new List<INSA__Application_Questionnaire__c>{
            new INSA__Application_Questionnaire__c(
                INSA__Questionnaire_Name__c = 'Auto',
                INSA__Field_Set__c = 'auto'
            ),
            new INSA__Application_Questionnaire__c(
                INSA__Questionnaire_Name__c = 'Home Owners',
                INSA__Field_Set__c = 'home_owners'
            )
        };
        insert questionnaires;
    }

    @IsTest
    static void testBeforeInsertStyleRecordsOverriding_HappyPath() {
        // Arrange
        ApplicationQuestionnaireCustomOverride handler = new ApplicationQuestionnaireCustomOverride();

        // Build pseudo "before insert" list: records have no Ids
        // Avoid DML so restricted picklist validation does not apply here.
        List<SObject> newRecords = new List<SObject>{
            newApplication('Auto'),
            newApplication('Home Owners'),
            newApplication('Unknown Product') // no matching questionnaire expected
        };

        // Act
        Test.startTest();
        handler.recordsOverriding(newRecords);
        Test.stopTest();

        // Assert: Find questionnaires from DB by their normalized keys
        Map<String, Id> expectedByFieldSet = new Map<String, Id>();
        for (INSA__Application_Questionnaire__c q : [
            SELECT Id, INSA__Field_Set__c FROM INSA__Application_Questionnaire__c
        ]) {
            expectedByFieldSet.put(q.INSA__Field_Set__c, q.Id);
        }

        // For 'Auto' -> 'auto'
        System.assertEquals(
            expectedByFieldSet.get('auto'),
            (Id)newRecords[0].get('INSA__Application_Questionnaire__c'),
            'Auto product should map to questionnaire with field set "auto"'
        );

        // For 'Home Owners' -> 'home_owners'
        System.assertEquals(
            expectedByFieldSet.get('home_owners'),
            (Id)newRecords[1].get('INSA__Application_Questionnaire__c'),
            'Home Owners product should map to questionnaire with field set "home_owners"'
        );

        // Unknown product should not be assigned
        System.assertEquals(
            null,
            (Id)newRecords[2].get('INSA__Application_Questionnaire__c'),
            'Unknown product should not map to any questionnaire'
        );
    }

    @IsTest
    static void testBeforeUpdateStyleRecordsOverriding_HappyPath() {
        // Arrange
        ApplicationQuestionnaireCustomOverride handler = new ApplicationQuestionnaireCustomOverride();

        // Simulate "before update" map with Ids present
        // Create temporary SObjects with fake Ids using Test.createStubId if available,
        // otherwise use a real insert of a lightweight Application__c record to obtain an Id.
        // Using real record creation to ensure valid Ids for the map key, but DO NOT set Product_Type__c during DML
        // to avoid restricted picklist failures. Then set the field in-memory for the handler to process.
        SObject a1 = newApplication(null);
        SObject a2 = newApplication(null);
        SObject a3 = newApplication(null); // blank product -> should be skipped

        insert new List<SObject>{ a1, a2, a3 };

        // Now set Product_Type__c only in-memory (no DML), as the handler reads from SObject values.
        a1.put('INSA__Product_Type__c', 'Auto');
        a2.put('INSA__Product_Type__c', 'Home Owners');
        a3.put('INSA__Product_Type__c', '');

        Map<Id, SObject> newMap = new Map<Id, SObject>{
            (Id)a1.get('Id') => a1,
            (Id)a2.get('Id') => a2,
            (Id)a3.get('Id') => a3
        };

        // Act
        Test.startTest();
        handler.recordsOverriding(newMap);
        Test.stopTest();

        // Assert
        Map<String, Id> expectedByFieldSet = new Map<String, Id>();
        for (INSA__Application_Questionnaire__c q : [
            SELECT Id, INSA__Field_Set__c FROM INSA__Application_Questionnaire__c
        ]) {
            expectedByFieldSet.put(q.INSA__Field_Set__c, q.Id);
        }

        System.assertEquals(
            expectedByFieldSet.get('auto'),
            (Id)a1.get('INSA__Application_Questionnaire__c'),
            'Auto product should map to questionnaire with field set "auto"'
        );
        System.assertEquals(
            expectedByFieldSet.get('home_owners'),
            (Id)a2.get('INSA__Application_Questionnaire__c'),
            'Home Owners product should map to questionnaire with field set "home_owners"'
        );
        System.assertEquals(
            null,
            (Id)a3.get('INSA__Application_Questionnaire__c'),
            'Blank product should be skipped and not assigned'
        );
    }

    @IsTest
    static void testNullOrEmptyGuards() {
        ApplicationQuestionnaireCustomOverride handler = new ApplicationQuestionnaireCustomOverride();

        // 1) Null list for before-insert overload
        Test.startTest();
        handler.recordsOverriding((List<SObject>)null);
        Test.stopTest();
        System.assert(true, 'No exception expected for null list');

        // 2) Empty list
        Test.startTest();
        handler.recordsOverriding(new List<SObject>());
        Test.stopTest();
        System.assert(true, 'No exception expected for empty list');

        // 3) For before-update path: map with records lacking Product_Type__c or not matching anything
        // Create a real record to have an Id for the map key
        SObject a = newApplication(null);
        insert a;

        Map<Id, SObject> newMap = new Map<Id, SObject>{
            (Id)a.get('Id') => a
        };

        Test.startTest();
        handler.recordsOverriding(newMap);
        Test.stopTest();

        System.assertEquals(
            null,
            (Id)a.get('INSA__Application_Questionnaire__c'),
            'Record without product type should not be assigned'
        );
    }

    @IsTest
    static void testBulkBehavior() {
        // Verify bulk safety: many records processed in one call
        ApplicationQuestionnaireCustomOverride handler = new ApplicationQuestionnaireCustomOverride();

        Integer N = 50;
        List<SObject> bulkList = new List<SObject>();
        for (Integer i = 0; i < N; i++) {
            if (Math.mod(i, 2) == 0) {
                bulkList.add(newApplication('Auto'));
            } else {
                bulkList.add(newApplication('Home Owners'));
            }
        }

        Test.startTest();
        handler.recordsOverriding(bulkList);
        Test.stopTest();

        // All should be assigned based on alternating product types
        for (Integer i = 0; i < N; i++) {
            Id qId = (Id)bulkList[i].get('INSA__Application_Questionnaire__c');
            System.assertNotEquals(null, qId, 'Each bulk record should be assigned a questionnaire');
        }
    }
}