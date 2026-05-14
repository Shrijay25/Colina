global class ApplicationQuestionnaireCustomOverride
    extends INSA.IRecordOverridingHandler {

    /* ================= BEFORE INSERT ================= */
    global override void recordsOverriding(List<SObject> records) {

        if (records == null || records.isEmpty()) {
            return;
        }

        Map<Id, SObject> tempMap = new Map<Id, SObject>();

        for (SObject sObj : records) {
            if (sObj.Id != null) {
                tempMap.put(sObj.Id, sObj);
            }
        }

        processApplicationQuestionnaires(tempMap);
    }

    /* ================= BEFORE UPDATE ================= */
    global override void recordsOverriding(Map<Id, SObject> newMap) {

		system.debug('newMap-->'+newMap);

        processApplicationQuestionnaires(newMap);
    }

    /* ================= CORE LOGIC ================= */
    private static void processApplicationQuestionnaires(
        Map<Id, SObject> appMap
    ) {

        /* Step 1: Collect Product Types */
        Set<String> productTypes = new Set<String>();

        for (SObject sObj : appMap.values()) {
            String productType = (String)sObj.get('INSA__Product_Type__c');
            if (String.isNotBlank(productType)) {
                productTypes.add(productType);
            }
        }

        if (productTypes.isEmpty()) {
            return;
        }

        /* Step 2: Product → Questionnaire Name */
        Map<String, String> productToQuestionnaire = new Map<String, String>();
        for (String pt : productTypes) {
            productToQuestionnaire.put(
                pt,
                pt.toLowerCase().replace(' ', '_')
            );
        }
		system.debug('productToQuestionnaire--->'+productToQuestionnaire);
        /* Step 3: Fetch Questionnaires */
        Map<String, Id> questionnaireByName = new Map<String, Id>();

        for (INSA__Application_Questionnaire__c q : [
            SELECT Id, INSA__Questionnaire_Name__c,INSA__Field_Set__c
            FROM INSA__Application_Questionnaire__c
            WHERE INSA__Field_Set__c
                  IN :productToQuestionnaire.values()
        ]) {
            questionnaireByName.put(q.INSA__Field_Set__c, q.Id);
        }

        /* Step 4: Assign Questionnaire */
        for (Id appId : appMap.keySet()) {

            SObject sObj = appMap.get(appId);
            String productType = (String)sObj.get('INSA__Product_Type__c');

            if (String.isBlank(productType)) {
                continue;
            }

            String questionnaireName =
                productToQuestionnaire.get(productType);
				system.debug('questionnaireByName--->'+questionnaireByName);
            if (questionnaireByName.containsKey(questionnaireName)) {
                sObj.put(
                    'INSA__Application_Questionnaire__c',
                    questionnaireByName.get(questionnaireName)
                );
            }
        }
    }
}