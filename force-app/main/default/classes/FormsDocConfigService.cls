/** 
 * @description Service to resolve document group configuration by Object + Product Type
 * Uses Custom Metadata: Forms_Doc_Config__mdt (to be created) with fields:
 *  - Object_API_Name__c (Text)
 *  - Product_Type__c (Text)
 *  - Group_Name__c (Text)
 *  - Allowed_Extensions__c (Text, CSV like .pdf,.jpg)
 *  - Min_Files__c (Number)
 *  - Max_Files__c (Number)
 *  - Sequence__c (Number)
 *  - Scope__c (Text) optional
 */
public without sharing class FormsDocConfigService {
    public class DocumentGroupDTO {
        @AuraEnabled public String groupName;
        @AuraEnabled public String allowedExtensions;
        @AuraEnabled public Integer minFiles;
        @AuraEnabled public Integer maxFiles;
        @AuraEnabled public Integer sequence;
    }

    @AuraEnabled(cacheable=true)
    public static List<DocumentGroupDTO> getDocumentGroups(String objectApiName, String productType) {
        if (String.isBlank(objectApiName) || String.isBlank(productType)) {
            return new List<DocumentGroupDTO>();
        }
        // Query Custom Metadata. Note: CMDT queries ignore FLS by design, safe to expose as read-only config.
        List<Forms_Doc_Config__mdt> rows = [
            SELECT Group_Name__c, Allowed_Extensions__c, Min_Files__c, Max_Files__c, Sequence__c, Scope__c,
                   Object_API_Name__c, Product_Type__c
            FROM Forms_Doc_Config__mdt
            WHERE Object_API_Name__c = :objectApiName
              AND Product_Type__c = :productType
            ORDER BY Sequence__c NULLS LAST, Group_Name__c
        ];

        List<DocumentGroupDTO> outList = new List<DocumentGroupDTO>();
        for (Forms_Doc_Config__mdt r : rows) {
            DocumentGroupDTO d = new DocumentGroupDTO();
            d.groupName = r.Group_Name__c;
            d.allowedExtensions = r.Allowed_Extensions__c;
            d.minFiles = (Integer) (r.Min_Files__c == null ? 0 : r.Min_Files__c);
            d.maxFiles = (Integer) (r.Max_Files__c == null ? 10 : r.Max_Files__c);
            d.sequence = (Integer) (r.Sequence__c == null ? 0 : r.Sequence__c);
            outList.add(d);
        }
        return outList;
    }
}