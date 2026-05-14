public without sharing class ProposalFormController {

    public String currentPage {get;set;}
    public String recordId {get;set;}
    public Boolean showDocumentTab {get;set;}

    public ProposalFormController() {

        String pageParam = ApexPages.currentPage().getParameters().get('page');
        String refParam  = ApexPages.currentPage().getParameters().get('ref');
        String idParam   = ApexPages.currentPage().getParameters().get('id');

        if(idParam != null){
            recordId = idParam;
        }
        else if(refParam != null){
            try{
                recordId = ColinaUtilityClass.getDecodedId(refParam);
            }catch(Exception e){
                System.debug(e);
            }
        }

        decidePage(pageParam, recordId);
    }

    private void decidePage(String pageParam, String recordId){

        String objectName;

        if(recordId != null){
            objectName = ((Id)recordId).getSObjectType()
                                       .getDescribe()
                                       .getName();
        }

        if(pageParam == 'proposal' || objectName == 'INSA__Proposal__c'){
            currentPage = 'contractorAllRiskPDF';
             showDocumentTab = true;
        }
        else if(pageParam == 'application'|| objectName == 'INSA__Application__c'){
            currentPage = 'CARInfoPDF';
             showDocumentTab = false;
        }
        else{
            currentPage = 'ErrorPage';
             showDocumentTab = false;
        }
    }
     @AuraEnabled(cacheable=true)
public static LOB_Questions__c getLOBQuestions(Id proposalId) {
 
    if (proposalId == null) {
        return null;
    }
 
    INSA__Proposal__c proposal = [
        SELECT Id, Carrier_Name__c, INSA__Product_Type__c
        FROM INSA__Proposal__c
        WHERE Id = :proposalId
        LIMIT 1
    ];
 
    return [
        SELECT Id, Carrier__c,LOB__c
        FROM LOB_Questions__c
        WHERE Carrier__c = :proposal.Carrier_Name__c OR LOB__c = :proposal.INSA__Product_Type__c
        LIMIT 1
    ];
}


  @AuraEnabled(cacheable=true)
    public static Map<String, String> getProposalDetails(Id recordId) {

        if (recordId == null) {
            return null;
        }

        INSA__Proposal__c proposal = [
            SELECT Id,
                   Carrier_Name__c,
                   INSA__Product_Type__c
            FROM INSA__Proposal__c
            WHERE Id = :recordId
            LIMIT 1
        ];

        Map<String, String> result = new Map<String, String>();
        result.put('carrier', proposal.Carrier_Name__c);
        result.put('lob', proposal.INSA__Product_Type__c);

        return result;
    }
}