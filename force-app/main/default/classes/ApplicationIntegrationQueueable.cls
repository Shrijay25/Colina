public class ApplicationIntegrationQueueable
    implements Queueable, Database.AllowsCallouts {

    private Set<Id> recordIds;
    private String sourceObject;

    public ApplicationIntegrationQueueable(Set<Id> recIds, String objName) {
        this.recordIds = recIds;
        this.sourceObject = objName;
    }

    public void execute(QueueableContext context) {

        Set<Id> applicationIds = getApplicationIds(recordIds, sourceObject);
        if (applicationIds.isEmpty()) return;

        List<INSA__Application__c> apps = [
            SELECT Id, BE_ClientId__c, Update_with_BE__c
            FROM INSA__Application__c
            WHERE Id IN :applicationIds
        ];

        List<INSA__Application__c> updates = new List<INSA__Application__c>();

        for (INSA__Application__c app : apps) {

            String jsonPayload =
                BrokerageJsonPayloadService.buildJSON(app.Id);

            BrokerEdgeAPICalloutService.BE_ResponseWrapper resp =
                BrokerEdgeAPICalloutService.sendToBrokerEdge(jsonPayload);

            if (resp != null) {
                if (resp.ResponseCode == 200) {
                    app.BE_ClientId__c = resp.ClientId;
                    app.Update_with_BE__c = true;
                }
                else if (resp.ResponseCode == 500) {
                    app.BE_ClientId__c = resp.ClientId;
                    app.Update_with_BE__c = false;
                }
            }

            updates.add(app);
        }

        if (!updates.isEmpty()) {
            ApplicationTriggerControl.disableTrigger = true;
            update updates;
            ApplicationTriggerControl.disableTrigger = false;
        }
    }

    
    private static Set<Id> getApplicationIds(Set<Id> recordIds, String sourceObject) {

        Set<Id> applicationIds = new Set<Id>();

        if (recordIds == null || recordIds.isEmpty()) {
            return applicationIds;
        }

        if (sourceObject == 'INSA__Application__c') {
            applicationIds.addAll(recordIds);
            return applicationIds;
        }

        if (sourceObject == 'Account') {
            for (INSA__Application__c app : [
                SELECT Id
                FROM INSA__Application__c
                WHERE INSA__Client__c IN :recordIds
            ]) {
                applicationIds.add(app.Id);
            }
            return applicationIds;
        }

        if (sourceObject == 'Contact') {

            Set<Id> primaryContactIds = new Set<Id>();

            for (Contact c : [
                SELECT Id, Secondary_Contact__c, Primary_Contact__c
                FROM Contact
                WHERE Id IN :recordIds
            ]) {
                if (c.Secondary_Contact__c == true &&
                    c.Primary_Contact__c != null) {
                    primaryContactIds.add(c.Primary_Contact__c);
                }
            }

            if (!primaryContactIds.isEmpty()) {
                for (INSA__Application__c app : [
                    SELECT Id
                    FROM INSA__Application__c
                    WHERE INSA__Applicant__c IN :primaryContactIds
                ]) {
                    applicationIds.add(app.Id);
                }
                return applicationIds;
            }

       
            for (INSA__Application__c app : [
                SELECT Id
                FROM INSA__Application__c
                WHERE INSA__Applicant__c IN :recordIds
            ]) {
                applicationIds.add(app.Id);
            }
        }

        return applicationIds;
    }
}