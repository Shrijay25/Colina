public without sharing class CARInfoGathering {
    
    /* ===================================================
GET QUESTIONS + EXISTING RESPONSES
=================================================== */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getQuestions(Id recordId) {
        
        if (recordId == null) {
            return new List<Map<String, Object>>();
        }
        
        INSA__Application__c app = [
            SELECT INSA__Product_Type__c,
            INSA__Status__c,
            INSA__Stage__c
            FROM INSA__Application__c
            WHERE Id = :recordId
            LIMIT 1
        ];
        
        if (String.isBlank(app.INSA__Product_Type__c)) {
            return new List<Map<String, Object>>();
        }
        
        List<LOB_Questions__c> highSeq = [
            SELECT Id, Question_Label__c, Question_Sequence__c,
            Data_Type__c, Picklist_Values__c
            FROM LOB_Questions__c
            WHERE Info_Form_Only__c = true
            AND LOB__c = :app.INSA__Product_Type__c
            AND Question_Sequence__c >= 9000
            ORDER BY Question_Sequence__c
        ];
        
        List<LOB_Questions__c> normalSeq = [
            SELECT Id, Question_Label__c, Question_Sequence__c,
            Data_Type__c, Picklist_Values__c
            FROM LOB_Questions__c
            WHERE Info_Form_Only__c = true
            AND LOB__c = :app.INSA__Product_Type__c
            AND Question_Sequence__c < 9000
            AND Hidden__c = false
            ORDER BY Question_Sequence__c
        ];
        
        highSeq.addAll(normalSeq);
        
        Map<Id, Submission_Response__c> responseMap =
            new Map<Id, Submission_Response__c>();
        
        for (Submission_Response__c sr : [
            SELECT Id, LOB_Question__c, Answer__c
            FROM Submission_Response__c
            WHERE Application__c = :recordId
        ]) {
            responseMap.put(sr.LOB_Question__c, sr);
        }
        
        List<Map<String, Object>> result = new List<Map<String, Object>>();
        
        for (LOB_Questions__c q : highSeq) {
            
            Map<String, Object> wrap = new Map<String, Object>();
            
            wrap.put('Id', q.Id);
            wrap.put('Question_Label__c', q.Question_Label__c);
            wrap.put('Data_Type__c', q.Data_Type__c);
            wrap.put('Picklist_Values__c', q.Picklist_Values__c);
            wrap.put('Question_Sequence__c', q.Question_Sequence__c);
            wrap.put('appStatus', app.INSA__Status__c);
            wrap.put('appStage', app.INSA__Stage__c);
            
            if (responseMap.containsKey(q.Id)) {
                wrap.put('existingResponseId', responseMap.get(q.Id).Id);
                wrap.put('existingAnswer', responseMap.get(q.Id).Answer__c);
            }
            
            result.add(wrap);
        }
        
        return result;
    }
    
    
    /* ===================================================
SAVE RESPONSES (NO DUPLICATE SAFE)
=================================================== */
    @AuraEnabled
    public static void saveResponses(
        Id applicationId, List<Map<String, String>> responses ) 
    
    {
        System.debug('Responses coming from LWC: ' + responses);
        
        if (applicationId == null) {
            throw new AuraHandledException('Application Id missing.');
        }
        
        if (responses == null || responses.isEmpty()) {
            throw new AuraHandledException('No responses received.');
        }

        
       List< INSA__Proposal__c> proposals  = [
            SELECT Id
            FROM INSA__Proposal__c
            WHERE INSA__Application__c = :applicationId  
            ORDER BY CreatedDate
            LIMIT 1
        ];
         if (proposals.isEmpty()) {
            throw new AuraHandledException('No Proposal found for this Application.');
        }

        Id proposalId = proposals[0].Id;


        Set<Id> questionIds = new Set<Id>();
        
        for (Map<String, String> r : responses) {
            if (!String.isBlank(r.get('questionId'))) {
                questionIds.add((Id)r.get('questionId'));
            }
        }
        
        Map<Id, LOB_Questions__c> questionMap =
            new Map<Id, LOB_Questions__c>(
                [SELECT Id, Data_Type__c, Question_Sequence__c
                 FROM LOB_Questions__c
                 WHERE Id IN :questionIds]
            );
        
        /* ⭐ VERY IMPORTANT  
Fetch existing responses once
*/
        Map<Id, Submission_Response__c> existingMap =
            new Map<Id, Submission_Response__c>();
        
        for (Submission_Response__c sr : [
            SELECT Id, LOB_Question__c
            FROM Submission_Response__c
            WHERE Application__c = :applicationId
        ]) {
            existingMap.put(sr.LOB_Question__c, sr);
        }
        
        List<Submission_Response__c> toInsert = new List<Submission_Response__c>();
        List<Submission_Response__c> toUpdate = new List<Submission_Response__c>();
        
        Boolean hasValidAnswer = false;
        
        for (Map<String, String> item : responses) {
            
            String qId = item.get('questionId');
            String ans = item.get('answer');
            
            if (String.isBlank(qId)) continue;

            LOB_Questions__c qObj = questionMap.get((Id)qId);
            
            Submission_Response__c existing = existingMap.get((Id)qId);
            
            String dataType =
                questionMap.containsKey((Id)qId)
                ? questionMap.get((Id)qId).Data_Type__c
                : null;


            
            /* ⭐ CLEAR VALUE CASE */
            if (String.isBlank(ans)) {
                
                if (existing != null) {
                    toUpdate.add(
                        new Submission_Response__c(
                            Id = existing.Id,
                            Answer__c = null,
                            Answer_Datatype__c = dataType
                        )
                    );
                }
                
                continue;
            }
            
            hasValidAnswer = true;
            
            if (existing != null) {
                
                toUpdate.add(
                    new Submission_Response__c(
                        Id = existing.Id,
                        Answer__c = ans,
                        Answer_Datatype__c = dataType
                    )
                );
                
            } else {
                
                toInsert.add(
                    new Submission_Response__c(
                        Application__c = applicationId,
                        Proposal__c = proposalId,                
                        LOB_Question__c = qId,
                        Answer__c = ans,
                        Answer_Datatype__c = dataType
                    )
                );
            }
        }
        
        if (!hasValidAnswer) {
            throw new AuraHandledException(
                'Please fill at least one answer.'
            );
        }
        
        if (!toInsert.isEmpty()) insert toInsert;
        if (!toUpdate.isEmpty()) update toUpdate;
        sendNotificationIfAllowed(applicationId);
    }

    @AuraEnabled(cacheable=true)
    public static Boolean isAgentSectionDisabled() {
    return FeatureManagement.checkPermission('Disable_Agent_Section');

   
}
public static void sendNotificationIfAllowed(Id applicationId) {

    Boolean canNotify = isAgentSectionDisabled();

    if (!canNotify) {
        return;
    }

    INSA__Application__c app = [
        SELECT Id, Name, OwnerId
        FROM INSA__Application__c
        WHERE Id = :applicationId
        LIMIT 1
    ];

    if (app == null || app.OwnerId == null) return;

    CustomNotificationType notificationType = [
        SELECT Id
        FROM CustomNotificationType
        WHERE DeveloperName = 'Form_Submission_Notification'
        LIMIT 1
    ];

    Messaging.CustomNotification notification = new Messaging.CustomNotification();

    notification.setTitle('Information Gathering Form Updated Successfully');

    notification.setBody(
        'The Information Gathering form for Application ' + app.Name +
    ' has been submitted by the customer. Please review it.'
    );

    notification.setNotificationTypeId(notificationType.Id);
    notification.setTargetId(app.Id);

    Set<String> recipients = new Set<String>{app.OwnerId};

    notification.send(recipients);
}


}