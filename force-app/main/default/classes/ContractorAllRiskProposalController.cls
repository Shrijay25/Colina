public without sharing class ContractorAllRiskProposalController {

    private static final String LOCKED_STATUS = 'Approved';

    // ── getQuestions ──────────────────────────────────────────────────────────
    @AuraEnabled//(cacheable=true)
    public static Map<String, Object> getQuestions(Id proposalId) {
        if (proposalId == null) return null;

        INSA__Proposal__c proposal = [
            SELECT Carrier_Name__c,
                   INSA__Product_Type__c,
                   INSA__Proposal_Status__c,
                   INSA__Application__c
            FROM   INSA__Proposal__c
            WHERE  Id = :proposalId
            LIMIT  1
        ];

        String carrier = proposal.Carrier_Name__c;
        String lob     = proposal.INSA__Product_Type__c;

        if (String.isBlank(carrier) || String.isBlank(lob)) return null;

        List<LOB_Questions__c> questions = [
            SELECT Id,
                   Question_Label__c,
                   Data_Type__c,
                   Required__c,
                   Hidden__c,
                   Info_Form_Only__c,
                   Carrier__c,
                   LOB__c,
                   Question_Sequence__c,
                   Picklist_Values__c
            FROM   LOB_Questions__c
            WHERE  Proposal_Only__c = true
            AND    Carrier__c       = :carrier
            AND    LOB__c           = :lob
            ORDER  BY Question_Sequence__c ASC
        ];

        return new Map<String, Object>{
            'questions'     => questions,
            'applicationId' => proposal.INSA__Application__c,
            'proposalId'    => proposalId,
            'carrier'       => carrier,
            'lob'           => lob,
            'isLocked'      => proposal.INSA__Proposal_Status__c == LOCKED_STATUS
        };
    }

    // ── saveResponses ─────────────────────────────────────────────────────────
    @AuraEnabled
    public static void saveResponses(List<Submission_Response__c> responses) {
        if (responses == null || responses.isEmpty()) return;

        Set<Id> questionIds = new Set<Id>();
        Id      proposalId  = null;

        for (Submission_Response__c r : responses) {
            if (r.LOB_Question__c != null) questionIds.add(r.LOB_Question__c);
            if (proposalId == null && r.Proposal__c != null) proposalId = r.Proposal__c;
        }

        Map<Id, Submission_Response__c> existingByQuestionId = new Map<Id, Submission_Response__c>();
        if (proposalId != null && !questionIds.isEmpty()) {
            for (Submission_Response__c existing : [
                SELECT Id, LOB_Question__c, Answer__c
                FROM   Submission_Response__c
                WHERE  Proposal__c      = :proposalId
                AND    LOB_Question__c IN :questionIds
            ]) {
                existingByQuestionId.put(existing.LOB_Question__c, existing);
            }
        }

        List<Submission_Response__c> toUpdate = new List<Submission_Response__c>();
        List<Submission_Response__c> toInsert = new List<Submission_Response__c>();

        for (Submission_Response__c incoming : responses) {
            if (existingByQuestionId.containsKey(incoming.LOB_Question__c)) {
                Submission_Response__c rec = existingByQuestionId.get(incoming.LOB_Question__c);
                rec.Answer__c = incoming.Answer__c;
                toUpdate.add(rec);
            } else {
                toInsert.add(incoming);
            }
        }

        if (!toUpdate.isEmpty()) update toUpdate;
        if (!toInsert.isEmpty()) insert toInsert;
        if (!responses.isEmpty()) {

    sendProposalNotification(
        responses[0].Application__c,
        responses[0].Proposal__c
    );
}
    }

    // ── getResponses ──────────────────────────────────────────────────────────
    @AuraEnabled
    public static List<Submission_Response__c> getResponses(Id proposalId) {
        if (proposalId == null) return new List<Submission_Response__c>();

        return [
            SELECT Id,
                   LOB_Question__c,
                   Proposal__c,
                   Application__c,
                   Answer__c
            FROM   Submission_Response__c
            WHERE  Proposal__c = :proposalId
            ORDER  BY CreatedDate DESC
        ];
    }

    // ── attachPdfToRecord ─────────────────────────────────────────────────────
    //
    // Accepts a raw Base64 string (NO "data:image/png;base64," prefix — strip
    // it in JS before calling). Creates a ContentVersion, links it to the
    // Proposal record, and returns the ContentDocumentId (18-char Id).
    //
    // The LWC stores the returned ContentDocumentId in Answer__c so the
    // signature can be re-fetched via getSignatureBase64 when the form locks.
    // Storing the Id (18 chars) avoids any field-length issues that would
    // occur if the raw base64 data URL were stored directly.
    // ─────────────────────────────────────────────────────────────────────────
    @AuraEnabled
    public static String attachPdfToRecord(Id proposalId, String base64Data, String fileName) {

        if (proposalId == null || String.isBlank(base64Data) || String.isBlank(fileName)) {
            throw new AuraHandledException(
                'attachPdfToRecord: proposalId, base64Data, and fileName are all required.'
            );
        }

        try {
            Blob bodyBlob = EncodingUtil.base64Decode(base64Data);

            ContentVersion cv = new ContentVersion();
            cv.Title          = fileName;
            cv.PathOnClient   = fileName;
            cv.VersionData    = bodyBlob;
            cv.IsMajorVersion = true;
            insert cv;

            ContentVersion insertedCV = [
                SELECT ContentDocumentId
                FROM   ContentVersion
                WHERE  Id = :cv.Id
                LIMIT  1
            ];

            ContentDocumentLink cdl = new ContentDocumentLink();
            cdl.ContentDocumentId   = insertedCV.ContentDocumentId;
            cdl.LinkedEntityId      = proposalId;
            cdl.ShareType           = 'V';
            cdl.Visibility          = 'AllUsers';
            insert cdl;

            return insertedCV.ContentDocumentId;

        } catch (Exception e) {
            throw new AuraHandledException('Failed to attach file: ' + e.getMessage());
        }
    }

    // ── getSignatureBase64 ────────────────────────────────────────────────────
    //
    // Given a ContentDocumentId stored in Answer__c, fetches the latest file
    // version and returns the body as a raw base64 string. The LWC prepends
    // "data:image/png;base64," to build a data URI for the locked <img> src.
    // ─────────────────────────────────────────────────────────────────────────
    @AuraEnabled
    public static String getSignatureBase64(Id contentDocumentId) {
        if (contentDocumentId == null) {
            throw new AuraHandledException('getSignatureBase64: contentDocumentId is required.');
        }

        List<ContentVersion> versions = [
            SELECT VersionData
            FROM   ContentVersion
            WHERE  ContentDocumentId = :contentDocumentId
            AND    IsLatest          = true
            LIMIT  1
        ];

        return versions.isEmpty() ? null : EncodingUtil.base64Encode(versions[0].VersionData);
    }

    public static void sendProposalNotification(
    Id applicationId,
    Id proposalId
) {

    Boolean canNotify =
        ColinaUtilityClass.isCurrentUser();

    if (!canNotify) {
        return;
    }

    INSA__Application__c app = [
        SELECT Id, Name, OwnerId
        FROM INSA__Application__c
        WHERE Id = :applicationId
        LIMIT 1
    ];

    if (app.OwnerId == null) {
        return;
    }

    ColinaUtilityClass.sendCustomNotification(

        'Proposal Form Submitted Successfully',

        'The Proposal form for Application ' +
        app.Name +
        ' has been submitted by the customer. Please review it.',

        proposalId,

        new Set<String>{ app.OwnerId }
    );
}

  
}