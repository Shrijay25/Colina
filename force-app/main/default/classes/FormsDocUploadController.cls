public without sharing class FormsDocUploadController {

    /**
     * Tags uploaded file with group name using ContentVersion.Description
     */
   @AuraEnabled
public static void linkAndTagFile(
    Id contentDocumentId,
    Id recordId,
    String groupName
) {

    if (contentDocumentId == null || recordId == null) {
        throw new AuraHandledException('Missing required data.');
    }

   
    ContentDocumentLink link = new ContentDocumentLink();
    link.ContentDocumentId = contentDocumentId;
    link.LinkedEntityId = recordId;
    link.ShareType = 'V';
    link.Visibility = 'AllUsers';
    insert link;

    
    ContentVersion cv = [
        SELECT Id
        FROM ContentVersion
        WHERE ContentDocumentId = :contentDocumentId
        ORDER BY VersionNumber DESC
        LIMIT 1
    ];

    cv.Description = groupName;
    update cv;
}

    /**
     * Returns count of uploaded files per group
     */
@AuraEnabled
public static Map<String, List<Map<String, String>>> getUploadedDocuments(Id recordId) {

    Map<String, List<Map<String, String>>> groupedDocs = new Map<String, List<Map<String, String>>>();

    if (recordId == null) {
        return groupedDocs;
    }

    // Step 1 — Get links
    List<ContentDocumentLink> links = [
        SELECT ContentDocumentId
        FROM ContentDocumentLink
        WHERE LinkedEntityId = :recordId
        AND IsDeleted = FALSE
        
    ];

    if (links.isEmpty()) {
        return groupedDocs;
    }

    Set<Id> docIds = new Set<Id>();
    for (ContentDocumentLink l : links) {
        docIds.add(l.ContentDocumentId);
    }

    // Step 2 — Get latest versions
    List<ContentVersion> versions = [
        SELECT Title, Description, ContentDocumentId
        FROM ContentVersion
        WHERE IsLatest = TRUE
        AND ContentDocumentId IN :docIds
      
    ];

    for (ContentVersion cv : versions) {

        if (String.isBlank(cv.Description)) continue;

        if (!groupedDocs.containsKey(cv.Description)) {
            groupedDocs.put(cv.Description, new List<Map<String, String>>());
        }

        groupedDocs.get(cv.Description).add(new Map<String, String>{
            'title' => cv.Title,
            'documentId' => String.valueOf(cv.ContentDocumentId)
        });
    }

    return groupedDocs;
}
@AuraEnabled
public static void uploadBase64File(
    Id recordId,
    String fileName,
    String base64Data,
    String groupName
) {

    if (recordId == null || String.isBlank(base64Data)) {
        throw new AuraHandledException('Invalid upload data.');
    }

    if (base64Data.length() > 4500000) { // ~3.3MB safe limit
        throw new AuraHandledException('File too large.');
    }

    Blob fileBlob;

    try {
        fileBlob = EncodingUtil.base64Decode(base64Data);
    } catch (Exception e) {
        throw new AuraHandledException('Invalid file.');
    }

    ContentVersion cv = new ContentVersion();
    cv.Title = fileName;
    cv.PathOnClient = fileName;
    cv.VersionData = fileBlob;
    cv.Description = groupName;
    insert cv;

    cv = [
        SELECT ContentDocumentId
        FROM ContentVersion
        WHERE Id = :cv.Id
        LIMIT 1
    ];

    ContentDocumentLink link = new ContentDocumentLink();
    link.ContentDocumentId = cv.ContentDocumentId;
    link.LinkedEntityId = recordId;
    link.ShareType = 'V';
    link.Visibility = 'AllUsers';
    insert link;
}
}