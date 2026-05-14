public class ProposalIntegrationQueueable implements Queueable, Database.AllowsCallouts {

    private Set<Id> recordIds;
    private String sourceObject;

    public ProposalIntegrationQueueable(Set<Id> recIds, String objName) {
        this.recordIds = recIds;
        this.sourceObject = objName;
    }

    public void execute(QueueableContext context) {

        // Set<Id> proposalIds = getProposalIds(recordIds, sourceObject);
        // if (proposalIds.isEmpty()) return;

        List<INSA__Proposal__c> proposals = [
            SELECT Id,BE_Quote_No__c,BE_Quote_Response__c
            FROM INSA__Proposal__c
            WHERE Id IN :recordIds
        ];

        List<INSA__Proposal__c> updates = new List<INSA__Proposal__c>();

            for (INSA__Proposal__c prop : proposals) {

        String jsonPayload = BrokerEdgeProposalPayloadService.buildJSON(prop.Id);

        BrokerEdgeProposalCalloutService.BE_ResponseWrapper resp =
            BrokerEdgeProposalCalloutService.sendToBrokerEdge(jsonPayload);

        if (resp != null) {
            if (resp.ResponseCode == 200) {
                prop.BE_Quote_No__c = resp.QuoteNo;           //  success path
                prop.BE_Quote_Response__c = resp.ResponseMessage;
            } else if (resp.ResponseCode == 500) {
                prop.BE_Quote_No__c = null;                   // ar on error
                prop.BE_Quote_Response__c = resp.ResponseMessage; // store error message
            }
        }

        updates.add(prop);
    }

        if (!updates.isEmpty()) {
            ApplicationTriggerControl.disableTrigger = true;
            update updates;
            ApplicationTriggerControl.disableTrigger = false;
        }
    }

    /*private static Set<Id> getProposalIds(Set<Id> recordIds, String sourceObject) {

        Set<Id> proposalIds = new Set<Id>();

        if (recordIds == null || recordIds.isEmpty()) {
            return proposalIds;
        }

        if (sourceObject == 'INSA__Proposal__c') {
            proposalIds.addAll(recordIds);
            return proposalIds;
        }

        return proposalIds;
    }*/
}