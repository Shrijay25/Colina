public class ApplicationIntegrationHandler{

    public static Set<Id> applicationIds = new Set<Id>();
    public static Boolean jobQueued = false;

    public static void collect(Set<Id> appIds) {
        if (appIds != null) {
            applicationIds.addAll(appIds);
        }
    }

    public static void enqueueIfNeeded() {
        if (!jobQueued && !applicationIds.isEmpty()) {
            jobQueued = true;
            System.enqueueJob(
                new ApplicationIntegrationQueueable(
                    applicationIds,
                    'INSA__Application__c'
                )
            );
        }
    }
}