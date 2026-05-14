public without sharing class InfoGatheringMasterController {


    @AuraEnabled(cacheable=true)
    public static INSA__Application__c getApplicationInfo(Id applicationId) {

        if (applicationId == null) {
            return null;
        }

        return [
            SELECT Id,
                   INSA__Product_Type__c
            FROM INSA__Application__c
            WHERE Id = :applicationId
            LIMIT 1
        ];
    }

}