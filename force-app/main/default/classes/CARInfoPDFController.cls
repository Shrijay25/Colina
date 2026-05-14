public with sharing class CARInfoPDFController {
@AuraEnabled
public static void savePDFToRecord(Id recordId){

    PageReference pdfPage = Page.CARInfoPDF;
    pdfPage.getParameters().put('id', recordId);

    Blob pdfBlob;

    if(!Test.isRunningTest()){
        pdfBlob = pdfPage.getContent();
    }else{
        pdfBlob = Blob.valueOf('Test PDF');
    }

    ContentVersion cv = new ContentVersion();

    cv.Title = 'CAR Quotation Form';
    cv.PathOnClient = 'CAR_Quotation_Form.pdf';
    cv.VersionData = pdfBlob;
    cv.FirstPublishLocationId = recordId;

    insert cv;

}
    public class QuestionWrapper {

        public String label {get;set;}
        public String answer {get;set;}
        public Decimal seq {get;set;}

        public QuestionWrapper(String l,String a,Decimal s){

            label = l;
            answer = a;
            seq = s;

        }
    }

    public List<QuestionWrapper> agentResponses {get;set;}
    public List<QuestionWrapper> normalResponses {get;set;}

    public CARInfoPDFController(){

        Id recordId = ApexPages.currentPage().getParameters().get('id');

        INSA__Application__c app = [
            SELECT INSA__Product_Type__c
            FROM INSA__Application__c
            WHERE Id = :recordId
        ];

        List<LOB_Questions__c> questions = [

            SELECT
            Id,
            Question_Label__c,
            Question_Sequence__c

            FROM LOB_Questions__c

            WHERE Info_Form_Only__c = true
            AND LOB__c = :app.INSA__Product_Type__c

            ORDER BY Question_Sequence__c
        ];

        Map<Id,Submission_Response__c> responseMap = new Map<Id,Submission_Response__c>();

        for(Submission_Response__c sr : [

            SELECT Id,Answer__c,LOB_Question__c

            FROM Submission_Response__c

            WHERE Application__c = :recordId
        ]){
            responseMap.put(sr.LOB_Question__c,sr);
        }

        agentResponses = new List<QuestionWrapper>();
        normalResponses = new List<QuestionWrapper>();

        for(LOB_Questions__c q : questions){

            String ans = '';

            if(responseMap.containsKey(q.Id)){
                ans = responseMap.get(q.Id).Answer__c;
            }

            QuestionWrapper wrap = new QuestionWrapper(
                q.Question_Label__c,
                ans,
                q.Question_Sequence__c
            );

            if(q.Question_Sequence__c >= 9000){
                agentResponses.add(wrap);
            }
            else{
                normalResponses.add(wrap);
            }

        }

    }

}