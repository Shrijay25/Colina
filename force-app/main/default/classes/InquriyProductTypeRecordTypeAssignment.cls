//@description :  This class overrides the Insura package class to assign custom record types and queues based on the product type.

global with sharing class InquriyProductTypeRecordTypeAssignment implements INSA.IRoutingHandler{
    

 global void recordsRouting(List<SObject> records) {
    try {
        if (records.isEmpty()) return;

   
        Map<String, Schema.RecordTypeInfo> rtInfo =
            records[0].getSObjectType().getDescribe().getRecordTypeInfosByName();

        Map<String, Id> rtNameToId = new Map<String, Id>();
        for (Schema.RecordTypeInfo rti : rtInfo.values()) {
            rtNameToId.put(rti.getName().toLowerCase(), rti.getRecordTypeId());
        }

      
        Map<String, Id> queueNameToId = new Map<String, Id>();

        for (Group q : [
            SELECT Id, Name
            FROM Group
            WHERE Type = 'Queue'
              AND Name LIKE '%Sales Team%'
        ]) {
            queueNameToId.put(q.Name.toLowerCase(), q.Id);
        }

        
        for (SObject obj : records) {

            String productType = ((String)obj.get('INSA__Product_Type__c'));
            if (productType == null) continue;

            productType = productType.toLowerCase();
            Id matchedRTId = null;
            Id matchedQueueId = null;

    
            for (String rtName : rtNameToId.keySet()) {
                if (rtName.contains(productType)) {
                    matchedRTId = rtNameToId.get(rtName);
                    break;
                }
            }

            for (String qName : queueNameToId.keySet()) {
                if (qName.contains(productType)) {
                    matchedQueueId = queueNameToId.get(qName);
                    break;
                }
            }

            if (matchedRTId != null) {
                obj.put('RecordTypeId', matchedRTId);
            }
            if (matchedQueueId != null) {
                obj.put('OwnerId', matchedQueueId);
            }
        }

    } catch (Exception ex) {
        throw ex;
    }
}

}