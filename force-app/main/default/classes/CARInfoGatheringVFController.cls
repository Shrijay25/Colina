public without sharing class CARInfoGatheringVFController {
    
    public Id recordId {get;set;}
    
    public Boolean isReadOnly {get;set;}
    public Boolean showReadOnlyMessage {get;set;}
    public String readOnlyMessage {get;set;}
    public Boolean isSuccess {get;set;}
    
    public List<QuestionWrap> agentQuestions {get;set;}
    public List<QuestionWrap> normalQuestions {get;set;}
    public List<AgentRow> agentRows {get;set;}
    
    public CARInfoGatheringVFController(){
        
        recordId = ApexPages.currentPage().getParameters().get('id');
        
        agentQuestions = new List<QuestionWrap>();
        normalQuestions = new List<QuestionWrap>();
        agentRows = new List<AgentRow>();
        
        loadApplication();
        buildAgentRows();
        
        //ALWAYS run dependency after load
        evaluateDependencies();
    }
    
    /* ================= APPLICATION ================= */
    
    void loadApplication(){
        
        List<INSA__Application__c> appList = [
            SELECT INSA__Status__c,
            INSA__Stage__c,
            INSA__Product_Type__c
            FROM INSA__Application__c
            WHERE Id = :recordId
            LIMIT 1
        ];
        
        if(appList.isEmpty()){
            return;   // SAFE EXIT
        }
        
        INSA__Application__c app = appList[0];
        
        if(app.INSA__Status__c == 'Information Required'
           && app.INSA__Stage__c == 'Proposal'){
               isReadOnly = true;
               showReadOnlyMessage = true;
               readOnlyMessage = 'This form is Locked.';
           }
        
        List<Map<String,Object>> data =
            CARInfoGathering.getQuestions(recordId);
        
        for(Map<String,Object> m : data){
            
            QuestionWrap q = new QuestionWrap(m);
            
            if(q.sequence >= 9000)
                agentQuestions.add(q);
            else
                normalQuestions.add(q);
        }
    }
    /* ================= GRID ================= */
    
    void buildAgentRows(){
        
        for(Integer i=0;i<agentQuestions.size();i+=2){
            
            AgentRow r = new AgentRow();
            r.left = agentQuestions[i];
            
            if(i+1 < agentQuestions.size())
                r.right = agentQuestions[i+1];
            
            agentRows.add(r);
        }
    }
    
    /* ================= DEPENDENCY (FINAL FIXED) ================= */
    
    public void evaluateDependencies(){
        
        Map<String,String> dep = new Map<String,String>{
            'Have you had any losses or claims in the past 3 years?' 
                => 'If yes, please provide claim details',
                
                'Is Public Liability Cover required?' 
                => 'Public Liability Limit ($)',
                
                'Is location near body of water?' 
                => 'Distance from water (if applicable)'
                };
                    
                    List<QuestionWrap> allQ = new List<QuestionWrap>();
        allQ.addAll(agentQuestions);
        allQ.addAll(normalQuestions);
        
        for(String parentLabel : dep.keySet()){
            
            QuestionWrap parentQ = findQuestionFlexible(parentLabel);
            
            if(parentQ == null) continue;
            
            Boolean showDependent = false;
            
            if(parentQ.answer != null){
                
                String val = parentQ.answer.trim().toLowerCase();
                
                if(val == 'yes' || val == 'true'){
                    showDependent = true;
                }
            }
            
            QuestionWrap childQ = findQuestionFlexible(dep.get(parentLabel));
            
            if(childQ != null){
                
                childQ.showField = showDependent;
                
                if(!showDependent){
                    childQ.answer = null;
                }
            }
        }
    }
    QuestionWrap findQuestionFlexible(String label){
        
        String search = label != null ? label.trim().toLowerCase() : '';
        
        for(QuestionWrap q : agentQuestions){
            if(q.label != null && 
               q.label.trim().toLowerCase().contains(search)){
                   return q;
               }
        }
        
        for(QuestionWrap q : normalQuestions){
            if(q.label != null && 
               q.label.trim().toLowerCase().contains(search)){
                   return q;
               }
        }
        
        return null;
    }
    
    /* ================= SAVE ================= */
    
    public PageReference save(){
        
        evaluateDependencies();
        
        List<Map<String,String>> payload = new List<Map<String,String>>();
        
        for(QuestionWrap q : agentQuestions){
            
            if(!q.showField)
                q.answer = null;
            
            payload.add(q.toMap());
        }
        
        for(QuestionWrap q : normalQuestions){
            
            if(!q.showField)
                q.answer = null;
            
            payload.add(q.toMap());
        }
        
        CARInfoGathering.saveResponses(recordId, payload);
        
        ApexPages.addMessage(
            new ApexPages.Message(
                ApexPages.Severity.CONFIRM,
                'Responses saved successfully'
            )
        );
        
        return null;
    }
    
    /* ================= PDF ================= */
    
    public PageReference generatePDF(){
        
        evaluateDependencies();
        
        PageReference pdfPage = Page.CARInfoPDF;
        pdfPage.getParameters().put('id', recordId);
        
        Blob pdfBlob;
        
        if(!Test.isRunningTest()){
            pdfBlob = pdfPage.getContentAsPDF();
        }else{
            pdfBlob = Blob.valueOf('test');
        }
        
        insert new ContentVersion(
            Title = 'CAR Info Gathering',
            PathOnClient = 'CAR_Info.pdf',
            VersionData = pdfBlob,
            FirstPublishLocationId = recordId
        );
        
        // ⭐ SUCCESS FLAG
        isSuccess = true;
        
        // ⭐ MESSAGE
       /* ApexPages.addMessage(
            new ApexPages.Message(
                ApexPages.Severity.CONFIRM,
                'PDF generated successfully'
            )
        );*/
        
        // ⭐ VERY IMPORTANT → NO REDIRECT
        return null;
    }
    /* ================= WRAPPERS ================= */
    
    public class AgentRow{
        public QuestionWrap left {get;set;}
        public QuestionWrap right {get;set;}
    }
    
    public class QuestionWrap{
        
        public Id questionId {get;set;}
        public String label {get;set;}
        public String dataType {get;set;}
        public String answer {get;set;}
        public String responseId {get;set;}
        public Integer sequence {get;set;}
        public Boolean showField {get;set;}
        public List<SelectOption> options {get;set;}
        
        public QuestionWrap(Map<String,Object> m){
            
            questionId = (Id)m.get('Id');
            label = (String)m.get('Question_Label__c');
            
            String dt = (String)m.get('Data_Type__c');
            dataType = dt != null ? dt.toLowerCase() : 'text';
            
            answer = (String)m.get('existingAnswer');
            responseId = (String)m.get('existingResponseId');
            
            sequence = m.get('Question_Sequence__c') != null
                ? ((Decimal)m.get('Question_Sequence__c')).intValue()
                : 0;
            
            showField = true;
            
            options = new List<SelectOption>();
            
            if(dataType == 'picklist'
               && m.get('Picklist_Values__c') != null){
                   
                   for(String s :
                       ((String)m.get('Picklist_Values__c')).split(',')){
                           
                           options.add(new SelectOption(s.trim(), s.trim()));
                       }
               }
        }
        
        public Map<String,String> toMap(){
            
            Map<String,String> m = new Map<String,String>();
            m.put('questionId', String.valueOf(questionId));
            m.put('answer', answer);
            m.put('responseId', responseId);
            return m;
        }
        
        public Boolean getIsText(){ return dataType=='text'; }
        public Boolean getIsBoolean(){ return dataType=='boolean'; }
        public Boolean getIsNumber(){ return dataType=='number'; }
        public Boolean getIsDate(){ return dataType=='date'; }
        public Boolean getIsPicklist(){ return dataType=='picklist'; }
    }
}