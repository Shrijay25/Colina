public with sharing class BrokerEdgeDocumentPayloadService {

    // ─────────────────────────────────────────
    //  WRAPPER CLASSES
    // ─────────────────────────────────────────

    public class DocumentPayload {
        public String clientId;
        public String quoteNo;
        public String policyNumber;
        public String documentFor;           // CLIENT | QUOTE | POLICY
        public List<DocumentInfo> documentsInfo;
    }

    public class DocumentInfo {
        public String description;
        public String fileName;
        public String fileContent;           // Base64-encoded file bytes
    }

    // ─────────────────────────────────────────
    //  ENTRY POINTS
    // ─────────────────────────────────────────

    /**
     * Build JSON for ONE proposal and ALL its related documents in a single payload.
     * documentFor accepted values: 'CLIENT', 'QUOTE', 'POLICY'
     */
    public static String buildJSON(Id proposalId, List<ContentVersion> documents, String documentFor) {
        DocumentPayload payload = buildPayload(proposalId, documents, documentFor);
        return serializeOrdered(payload);
    }

    public static DocumentPayload buildPayload(Id proposalId, List<ContentVersion> documents, String documentFor) {

        INSA__Proposal__c proposal = [
            SELECT Id,
                   BE_ClientId__c,
                   BE_Quote_No__c,
                   Policy_Number__c        // adjust field API name if different
            FROM   INSA__Proposal__c
            WHERE  Id = :proposalId
            LIMIT  1
        ];

        DocumentPayload payload   = new DocumentPayload();
        payload.clientId          = proposal.BE_ClientId__c;
        payload.quoteNo           = proposal.BE_Quote_No__c;
        payload.policyNumber      = proposal.Policy_Number__c;
        payload.documentFor       = documentFor;
        payload.documentsInfo     = new List<DocumentInfo>();

        for (ContentVersion cv : documents) {
            DocumentInfo info  = new DocumentInfo();
            info.description   = cv.Description;
            info.fileName      = cv.Title
                                 + (String.isNotBlank(cv.FileExtension)
                                    ? '.' + cv.FileExtension : '');
            info.fileContent   = EncodingUtil.base64Encode(cv.VersionData);
            payload.documentsInfo.add(info);
        }

        return payload;
    }

    // ─────────────────────────────────────────
    //  SERIALISATION — ordered to match API contract exactly
    // ─────────────────────────────────────────

    private static String serializeOrdered(DocumentPayload payload) {

        JSONGenerator gen = JSON.createGenerator(true);
        gen.writeStartObject();

        writeStringSafe(gen, 'ClientId',     payload.clientId);
        writeStringSafe(gen, 'QuoteNo',      payload.quoteNo);
        writeStringSafe(gen, 'PolicyNumber', payload.policyNumber);
        writeStringSafe(gen, 'DocumentFor',  payload.documentFor);

        // ── DocumentsInfo array ──────────────────────────────────────
        gen.writeFieldName('DocumentsInfo');
        if (payload.documentsInfo == null || payload.documentsInfo.isEmpty()) {
            gen.writeNull();
        } else {
            gen.writeStartArray();
            for (DocumentInfo info : payload.documentsInfo) {
                gen.writeStartObject();
                writeStringSafe(gen, 'Description', info.description);
                writeStringSafe(gen, 'FileName',    info.fileName);
                writeStringSafe(gen, 'FileContent', info.fileContent);
                gen.writeEndObject();
            }
            gen.writeEndArray();
        }

        gen.writeEndObject();
        System.debug('#DocumentPayloadJSON=' + gen.getAsString());
        return gen.getAsString();
    }

    // ─────────────────────────────────────────
    //  HELPERS
    // ─────────────────────────────────────────

    private static void writeStringSafe(JSONGenerator gen, String fieldName, String value) {
        if (value == null) {
            gen.writeNullField(fieldName);
        } else {
            gen.writeStringField(fieldName, value);
        }
    }
}