public with sharing class LOBQuestionService {

    /* ===================================================
       GET QUESTIONS + EXISTING RESPONSES
    =================================================== */
    @AuraEnabled(cacheable=true)
    public static List<Map<String,Object>> getQuestions(Id recordId) {

        if (recordId == null) {
            return new List<Map<String,Object>>();
        }

        INSA__Application__c app = [
            SELECT INSA__Product_Type__c
            FROM INSA__Application__c
            WHERE Id = :recordId
            LIMIT 1
        ];

        if (String.isBlank(app.INSA__Product_Type__c)) {
            return new List<Map<String,Object>>();
        }

        List<LOB_Questions__c> questions = [
            SELECT Id,
                   Question_Label__c,
                   Data_Type__c,
                   Picklist_Values__c
            FROM LOB_Questions__c
            WHERE Info_Form_Only__c = true
            AND LOB__c = :app.INSA__Product_Type__c
        ];

        Map<Id, Submission_Response__c> responseMap = new Map<Id, Submission_Response__c>();

        for (Submission_Response__c sr : [
            SELECT Id, LOB_Question__c, Answer__c
            FROM Submission_Response__c
            WHERE Application__c = :recordId
        ]) {
            responseMap.put(sr.LOB_Question__c, sr);
        }

        List<Map<String,Object>> result = new List<Map<String,Object>>();

        for (LOB_Questions__c q : questions) {

            Map<String,Object> wrapper = new Map<String,Object>();

            wrapper.put('Id', q.Id);
            wrapper.put('Question_Label__c', q.Question_Label__c);
            wrapper.put('Data_Type__c', q.Data_Type__c);
            wrapper.put('Picklist_Values__c', q.Picklist_Values__c);

            if (responseMap.containsKey(q.Id)) {
                wrapper.put('existingResponseId', responseMap.get(q.Id).Id);
                wrapper.put('existingAnswer', responseMap.get(q.Id).Answer__c);
            }

            result.add(wrapper);
        }

        return result;
    }


    /* ===================================================
       SAVE (INSERT + UPDATE) + FIRST PROPOSAL LINK
    =================================================== */
   @AuraEnabled
public static void saveResponses(
    Id applicationId,
    List<Map<String,String>> responses
) {

    if (applicationId == null) {
        throw new AuraHandledException('Application Id missing.');
    }

    if (responses == null || responses.isEmpty()) {
        throw new AuraHandledException('No responses received.');
    }

    // 🔥 FIRST PROPOSAL
    INSA__Proposal__c firstProposal = [
        SELECT Id
        FROM INSA__Proposal__c
        ORDER BY CreatedDate ASC
        LIMIT 1
    ];

    if (firstProposal == null) {
        throw new AuraHandledException('No Proposal found in system.');
    }

    // Collect Question Ids
    Set<Id> questionIds = new Set<Id>();
    for (Map<String,String> item : responses) {
        if (!String.isBlank(item.get('questionId'))) {
            questionIds.add((Id)item.get('questionId'));
        }
    }

    Map<Id, LOB_Questions__c> questionMap =
        new Map<Id, LOB_Questions__c>(
            [SELECT Id, Data_Type__c
             FROM LOB_Questions__c
             WHERE Id IN :questionIds]
        );

    List<Submission_Response__c> toInsert = new List<Submission_Response__c>();
    List<Submission_Response__c> toUpdate = new List<Submission_Response__c>();

    Boolean hasValidAnswer = false;

    for (Map<String,String> item : responses) {

        String questionId = item.get('questionId');
        String answer = item.get('answer');
        String responseId = item.get('responseId');

        if (String.isBlank(questionId)) continue;

        // 🔥 Skip blank answers
        if (String.isBlank(answer)) continue;

        hasValidAnswer = true;

        String dataType = questionMap.containsKey((Id)questionId)
            ? questionMap.get((Id)questionId).Data_Type__c
            : null;

        if (!String.isBlank(responseId)) {

            toUpdate.add(new Submission_Response__c(
                Id = responseId,
                Answer__c = answer,
                Answer_Datatype__c = dataType
            ));

        } else {

            toInsert.add(new Submission_Response__c(
                Application__c = applicationId,
                Proposal__c = firstProposal.Id,
                LOB_Question__c = questionId,
                Answer__c = answer,
                Answer_Datatype__c = dataType
            ));
        }
    }

    if (!hasValidAnswer) {
        throw new AuraHandledException('Please fill at least one answer.');
    }

    if (!toInsert.isEmpty()) insert toInsert;
    if (!toUpdate.isEmpty()) update toUpdate;
}
}