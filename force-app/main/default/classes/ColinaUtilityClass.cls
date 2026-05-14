public without sharing class ColinaUtilityClass {

    public class ProductTypeInfo {
        @AuraEnabled public String objectApiName;
        @AuraEnabled public String productType;
    }

    @AuraEnabled(cacheable=true)
    public static String getDecodedId(String encodedId) {

        if (String.isBlank(encodedId)) return null;

        return EncodingUtil.base64Decode(encodedId).toString();
    }

    public static String getStageValue(String recordIdentifier) {

        if (String.isBlank(recordIdentifier)) {
            return null;
        }

        Id recordId;

        try {
            recordId = (Id) recordIdentifier;
        } catch (Exception e) {
            recordId = (Id) getDecodedId(recordIdentifier);
        }

        if (recordId == null) {
            return null;
        }

        String objectName = recordId.getSObjectType()
                                    .getDescribe()
                                    .getName();

        if (objectName == 'INSA__Application__c') {

            INSA__Application__c app = [
                SELECT INSA__Stage__c
                FROM INSA__Application__c
                WHERE Id = :recordId
                LIMIT 1
            ];

            return app != null ? app.INSA__Stage__c : null;

        } else if (objectName == 'INSA__Proposal__c') {

            INSA__Proposal__c prop = [
                SELECT INSA__Proposal_Status__c
                FROM INSA__Proposal__c
                WHERE Id = :recordId 
                LIMIT 1
            ];

            return prop != null ? prop.INSA__Proposal_Status__c : null;
        }

        return null;
    }
    
    /**
     * Identifies the object type from a record ID and queries for the INSA__Product_Type__c field
     * @param recordId The ID of the record to query
     * @return ProductTypeInfo object containing objectApiName and productType
     */
    @AuraEnabled
    public static ProductTypeInfo getProductType(Id recordId) {
        ProductTypeInfo result = new ProductTypeInfo();
        
        // Validate input
        if (recordId == null) {
            return result;
        }
        
        try {
            String objectName = recordId.getSObjectType()
                                        .getDescribe()
                                        .getName();
            
            result.objectApiName = objectName;
            
            // Query the appropriate object for the product type
            if (objectName == 'INSA__Application__c') {
                INSA__Application__c app = [
                    SELECT INSA__Product_Type__c
                    FROM INSA__Application__c
                    WHERE Id = :recordId
                    LIMIT 1
                ];
                result.productType = app != null ? app.INSA__Product_Type__c : null;
            } else if (objectName == 'INSA__Proposal__c') {
                INSA__Proposal__c prop = [
                    SELECT INSA__Product_Type__c
                    FROM INSA__Proposal__c
                    WHERE Id = :recordId
                    LIMIT 1
                ];
                result.productType = prop != null ? prop.INSA__Product_Type__c : null;
            } else {
                // For other objects, we might not have product type or return null
                result.productType = null;
            }
            
        } catch (Exception e) {
            // Log error and return null values
            System.debug('Error retrieving record type and product type: ' + e.getMessage());
            result.objectApiName = null;
            result.productType = null;
        }
        
        return result;
    }

     public static void showToast(String title, String message, String variant) {
        Toast_Message__e event = new Toast_Message__e(
            Title__c = title,
            Message__c = message,
            Variant__c = variant,
            User_Id__c = UserInfo.getUserId()
        );
        EventBus.publish(event);
    }


    @AuraEnabled(cacheable=true)
    public static Boolean isCurrentUser() {
        return FeatureManagement.checkPermission('Disable_Agent_Section');
    }

    public static void sendCustomNotification(
    String title,
    String body,
    Id targetId,
    Set<String> recipients
) {

    if (
        String.isBlank(title) ||
        String.isBlank(body) ||
        targetId == null ||
        recipients == null ||
        recipients.isEmpty()
    ) {
        return;
    }

    CustomNotificationType notificationType = [
        SELECT Id
        FROM CustomNotificationType
        WHERE DeveloperName =
            'Form_Submission_Notification'
        LIMIT 1
    ];

    Messaging.CustomNotification notification =
        new Messaging.CustomNotification();

    notification.setTitle(title);

    notification.setBody(body);

    notification.setNotificationTypeId(
        notificationType.Id
    );

    notification.setTargetId(targetId);

    notification.send(recipients);
}


    
}