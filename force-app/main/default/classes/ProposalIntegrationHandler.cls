public class ProposalIntegrationHandler {

    public static Set<Id> proposalIds = new Set<Id>();
    public static Boolean jobQueued = false;

   
    public static void collect(Set<Id> propIds) {
        if (propIds != null && !propIds.isEmpty()) {
            proposalIds.addAll(propIds);
        }
    }

   
    public static void enqueueIfNeeded() {
        if (!jobQueued && !proposalIds.isEmpty()) {
            jobQueued = true;

            System.enqueueJob(
                new ProposalIntegrationQueueable(
                    proposalIds,
                    'INSA__Proposal__c'
                )
            );
        }
    }
}