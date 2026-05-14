public without sharing class contractorAllriskController {

    // ─────────────────────────────────────────────────────────────────────
    // PROPERTIES
    // ─────────────────────────────────────────────────────────────────────

    public INSA__Proposal__c proposalRec;
    public String  renderingService { get; set; }
    public Boolean isLocked         { get; set; }
    public Map<String, String> responseMap { get; set; }
    public String proposalId { get; set; }
    public String signatureDataUri { get; set; }
    public Map<Integer, List<SelectOption>> picklistMap { get; set; }
    public Boolean isSuccess { get; set; }

    private static final String LOCKED_STATUS = 'Approved';


    // ─────────────────────────────────────────────────────────────────────
    // CONSTRUCTORS
    // ─────────────────────────────────────────────────────────────────────

    public contractorAllriskController(ApexPages.StandardController controller) {
        this();

        Id pid = controller.getId();
        proposalId = pid;

        if (pid != null) {
            proposalRec = [
                SELECT Id, Name, INSA__Proposal_Status__c
                FROM INSA__Proposal__c
                WHERE Id = :pid
                LIMIT 1
            ];
        }

        initializeData(pid);
    }

    public contractorAllriskController() {

        proposalId = ApexPages.currentPage().getParameters().get('id');

        renderingService = null;
        isLocked         = false;
        signatureDataUri = null;
        picklistMap      = new Map<Integer, List<SelectOption>>();

        responseMap = new Map<String, String>();
        for (Integer i = 1; i <= 114; i++) {
            responseMap.put(String.valueOf(i), '');
        }

        if (proposalId != null) {
            initializeData(proposalId);
        }
    }


    // ─────────────────────────────────────────────────────────────────────
    // INITIALIZATION
    // ─────────────────────────────────────────────────────────────────────

    private void initializeData(Id pid) {

        if (pid == null) return;

        if (proposalRec != null) {
            isLocked = proposalRec.INSA__Proposal_Status__c == LOCKED_STATUS;
        }

        List<LOB_Questions__c> allQuestions = [
            SELECT Question_Sequence__c, Picklist_Values__c
            FROM LOB_Questions__c
        ];

        for (LOB_Questions__c q : allQuestions) {

            if (String.isBlank(q.Picklist_Values__c)) continue;

            List<SelectOption> options = new List<SelectOption>();
            options.add(new SelectOption('', '-- Select --'));

            for (String v : q.Picklist_Values__c.split(',')) {
                String val = v.trim();
                if (String.isNotBlank(val)) {
                    options.add(new SelectOption(val, val));
                }
            }

            picklistMap.put(Integer.valueOf(q.Question_Sequence__c), options);
        }

        loadResponses(pid);

        String actionParam = ApexPages.currentPage().getParameters().get('action');
        if (actionParam == 'pdf') {
            renderingService = 'pdf';
        }
    }


    // ─────────────────────────────────────────────────────────────────────
    // PDF GENERATION
    // ─────────────────────────────────────────────────────────────────────

    public PageReference generatePDF() {

        if (String.isBlank(proposalId)) {
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.ERROR, 'No proposal ID found.'
            ));
            return null;
        }

        loadResponses(proposalId);
        renderingService = 'pdf';

        return null;
    }

    public PageReference generatePDFAndSave() {

        if (String.isBlank(proposalId)) return null;

        PageReference pdfPage = Page.contractorAllRiskPDF;
        pdfPage.getParameters().put('id', proposalId);
        pdfPage.getParameters().put('action', 'pdf');

        Blob pdfBlob;

        if (!Test.isRunningTest()) {
            pdfBlob = pdfPage.getContentAsPDF();
        } else {
            pdfBlob = Blob.valueOf('Test PDF');
        }

        ContentVersion cv = new ContentVersion();
        cv.Title                  = 'Contractors Insurance Proposal';
        cv.PathOnClient           = 'Contractors_Insurance_Proposal.pdf';
        cv.VersionData            = pdfBlob;
        cv.FirstPublishLocationId = proposalId;
        insert cv;

        isSuccess = true;

        return null;
    }


    // ─────────────────────────────────────────────────────────────────────
    // LOAD RESPONSES
    // ─────────────────────────────────────────────────────────────────────

    private void loadResponses(String pid) {

        List<Submission_Response__c> responses = [
            SELECT Answer__c, LOB_Question__c
            FROM Submission_Response__c
            WHERE Proposal__c = :pid
            ORDER BY CreatedDate DESC
        ];

        if (responses.isEmpty()) return;

        Set<Id> questionIds = new Set<Id>();
        for (Submission_Response__c r : responses) {
            if (r.LOB_Question__c != null) {
                questionIds.add(r.LOB_Question__c);
            }
        }

        Map<Id, LOB_Questions__c> qMap = new Map<Id, LOB_Questions__c>([
            SELECT Id, Question_Sequence__c, Data_Type__c
            FROM LOB_Questions__c
            WHERE Id IN :questionIds
        ]);

        for (Submission_Response__c r : responses) {

            LOB_Questions__c q = qMap.get(r.LOB_Question__c);
            if (q == null || r.Answer__c == null) continue;

            String seq = String.valueOf(Integer.valueOf(q.Question_Sequence__c));

            if (String.valueOf(q.Data_Type__c).trim().equalsIgnoreCase('Signature')) {

                if (String.isNotBlank(r.Answer__c) && signatureDataUri == null) {
                    signatureDataUri = resolveSignatureDataUri(r.Answer__c);
                }

            } else {
                if (responseMap.get(seq) == '') {
                    responseMap.put(seq, r.Answer__c);
                }
            }
        }
    }


    // ─────────────────────────────────────────────────────────────────────
    // SIGNATURE HANDLING
    // ─────────────────────────────────────────────────────────────────────

    private String resolveSignatureDataUri(String rawAnswer) {

        if (String.isBlank(rawAnswer)) return null;

        try {
            // Case 1: Already a data URI — strip whitespace/newlines from
            //         the base64 payload only (Flying Saucer PDF renderer
            //         requires clean base64 with no line breaks)
            if (rawAnswer.startsWith('data:image')) {

                Integer commaIndex = rawAnswer.indexOf(',');
                if (commaIndex == -1) return null;

                String header  = rawAnswer.substring(0, commaIndex + 1);
                String payload = rawAnswer.substring(commaIndex + 1)
                                          .replaceAll('\\s', '');

                return header + payload;
            }

            // Case 2: ContentVersion Id (key prefix '068')
            if (rawAnswer.length() >= 3 && rawAnswer.substring(0, 3) == '068') {
                List<ContentVersion> cvList = [
                    SELECT Id, VersionData, FileType
                    FROM ContentVersion
                    WHERE Id = :rawAnswer
                    LIMIT 1
                ];
                if (!cvList.isEmpty()) {
                    return buildDataUri(cvList[0]);
                }
                return null;
            }

            // Case 3: ContentDocument Id (key prefix '069')
            if (rawAnswer.length() >= 3 && rawAnswer.substring(0, 3) == '069') {
                List<ContentVersion> cvList = [
                    SELECT Id, VersionData, FileType
                    FROM ContentVersion
                    WHERE ContentDocumentId = :rawAnswer
                    AND   IsLatest = true
                    LIMIT 1
                ];
                if (!cvList.isEmpty()) {
                    return buildDataUri(cvList[0]);
                }
                return null;
            }

            return null;

        } catch (Exception e) {
            System.debug('resolveSignatureDataUri ERROR: ' + e.getMessage());
            return null;
        }
    }

    private String buildDataUri(ContentVersion cv) {
        String mimeType = resolveMimeType(cv.FileType);
        // Strip all whitespace — required for Flying Saucer PDF renderer
        String base64   = EncodingUtil.base64Encode(cv.VersionData)
                            .replaceAll('\\s', '');
        return 'data:' + mimeType + ';base64,' + base64;
    }

    private String resolveMimeType(String fileType) {
        if (fileType == null) return 'image/png';
        String ft = fileType.toUpperCase();
        if (ft == 'JPG' || ft == 'JPEG') return 'image/jpeg';
        if (ft == 'GIF')                 return 'image/gif';
        if (ft == 'SVG')                 return 'image/svg+xml';
        return 'image/png';
    }


    // ─────────────────────────────────────────────────────────────────────
    // REMOTE ACTION (PDF ATTACH)
    // ─────────────────────────────────────────────────────────────────────

    @RemoteAction
    public static String generateAndAttachPdfVF(String proposalId) {

        if (String.isBlank(proposalId)) {
            throw new AuraHandledException('proposalId is required.');
        }

        PageReference pdfPage = Page.contractorAllRiskPDF;
        pdfPage.getParameters().put('id', proposalId);
        pdfPage.getParameters().put('action', 'pdf');
        pdfPage.setRedirect(false);

        Blob pdfBlob = pdfPage.getContent();

        if (pdfBlob == null || pdfBlob.size() == 0) {
            throw new AuraHandledException('PDF generation failed.');
        }

        String fileName = 'ContractorsInsuranceProposal_' + System.today().format() + '.pdf';

        ContentVersion cv = new ContentVersion();
        cv.Title        = fileName;
        cv.PathOnClient = fileName;
        cv.VersionData  = pdfBlob;
        insert cv;

        ContentVersion inserted = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
            LIMIT 1
        ];

        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = inserted.ContentDocumentId;
        cdl.LinkedEntityId    = proposalId;
        cdl.ShareType         = 'V';
        cdl.Visibility        = 'AllUsers';
        insert cdl;

        return inserted.Id;
    }
}