trigger ProposalCalloutTrigger on INSA__Proposal__c (after update) {

    Boolean isTriggerActive = System.Label.TriggerIsActive == 'True';
    if (!isTriggerActive) return;

    if (ApplicationTriggerControl.disableTrigger) return;

    Set<Id> proposalIds = new Set<Id>();

    for (INSA__Proposal__c proposal : Trigger.new) {
        proposalIds.add(proposal.Id);
    }

    if (proposalIds.isEmpty()) return;

    ProposalIntegrationHandler.collect(proposalIds);
    ProposalIntegrationHandler.enqueueIfNeeded();
}