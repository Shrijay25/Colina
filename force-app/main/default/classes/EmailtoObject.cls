global class EmailtoObject implements Messaging.InboundEmailHandler {

    global Messaging.InboundEmailResult handleInboundEmail(
        Messaging.InboundEmail email,
        Messaging.InboundEnvelope envelope
    ) {

        Messaging.InboundEmailResult result = new Messaging.InboundEmailResult();

        try {

            String subject = email.subject;
            String body = extractLatestReply(email.plainTextBody);

            System.debug('EMAIL SUBJECT: ' + subject);

            // Find Proposal Record
            Id recordId = findRelatedRecord(email);

            // Fallback to subject parsing if header match fails
            if (recordId == null) {
                recordId = extractRecordId(subject);
            }

            System.debug('RESOLVED RECORD ID: ' + recordId);

            if (recordId != null) {
                if(email.htmlBody != null){
    email.htmlBody = email.htmlBody.replaceAll('<img[^>]*>', '');
        }
                // Create Email Activity
                EmailMessage emailMsg = new EmailMessage();
                    emailMsg.RelatedToId = recordId;
                    emailMsg.Subject = subject;
                    emailMsg.TextBody = body;
                    emailMsg.HtmlBody = email.htmlBody;
                    emailMsg.FromAddress = email.fromAddress;
                emailMsg.FromName = email.fromName;

                if (email.toAddresses != null) {
                    emailMsg.ToAddress = String.join(email.toAddresses, '; ');
                }

                emailMsg.Status = '3'; // Received
                emailMsg.Incoming = true;
                emailMsg.MessageDate = System.now();

                insert emailMsg;


                //  Save Attachments
                if (email.binaryAttachments != null && !email.binaryAttachments.isEmpty()) {

                    List<ContentVersion> cvList = new List<ContentVersion>();

                    for (Messaging.InboundEmail.BinaryAttachment att : email.binaryAttachments) {

                        cvList.add(new ContentVersion(
                            Title = att.fileName,
                            PathOnClient = att.fileName,
                            VersionData = att.body,
                            IsMajorVersion = true
                        ));
                    }

                    insert cvList;


                    List<ContentDocumentLink> links = new List<ContentDocumentLink>();

                    for (ContentVersion cv : [
                        SELECT Id, ContentDocumentId
                        FROM ContentVersion
                        WHERE Id IN :cvList
                    ]) {

                        // Link to Proposal
                        links.add(new ContentDocumentLink(
                            ContentDocumentId = cv.ContentDocumentId,
                            LinkedEntityId = recordId,
                            ShareType = 'V'
                        ));

                        // Link to Email activity
                        links.add(new ContentDocumentLink(
                            ContentDocumentId = cv.ContentDocumentId,
                            LinkedEntityId = emailMsg.Id,
                            ShareType = 'V'
                        ));
                    }

                    insert links;
                }


                // Update Proposal with Reply
                processReply(body, recordId);
                // Send notification
                sendCarrierReplyNotification(recordId, body);   
            }

            result.success = true;

        } catch (Exception e) {

            System.debug('Inbound Email Error: ' + e.getMessage());
            result.success = false;
        }

        return result;
    }

     public static String extractLatestReply(String fullBody) {
        if (String.isBlank(fullBody)) {
            return '';
        }

        // 1. Define common separators used by Gmail, Outlook, Zoho, etc.
        // We look for the "Start" of the original message to cut everything after it.
        List<String> separators = new List<String>{
            '-----Original Message-----',      // Standard/Old Outlook
            '________________________________', // Outlook/Office 365 Horizontal Line
            'From: ',                          // Generic Outlook header start (Case sensitive check later)
            'Sent from my iPhone',             // Mobile signatures (Optional, if you want to remove them)
            'Sent from my Android'
        };

        String cleanedBody = fullBody;

        // 2. Check for "On [Date] [Name] wrote:" (Gmail / Zoho Style)
        // Regex: Matches "On", followed by anything, ending with "wrote:" or "wrote"
        // We use Regex because the date format changes dynamically.
        String gmailPattern = 'On .+, .+ wrote:';
        Pattern p = Pattern.compile(gmailPattern);
        Matcher m = p.matcher(fullBody);
        
        if (m.find()) {
            // Cut text before the match starts
            cleanedBody = fullBody.substring(0, m.start());
        } 
        else {
            // 3. If no Gmail pattern, look for Outlook/Standard separators
            Integer cutoffIndex = -1;

            for (String sep : separators) {
                Integer index = fullBody.indexOf(sep);
                
                // Special check for "From: " to ensure it's a header, not a sentence
                if (sep == 'From: ' && index != -1) {
                    // Check if "Sent:" exists shortly after to confirm it's a header
                    if (fullBody.indexOf('Sent:', index) == -1) {
                        continue; // Skip if "Sent:" isn't found nearby
                    }
                }

                // If found, keep the earliest occurrence (highest in the email)
                if (index != -1 && (cutoffIndex == -1 || index < cutoffIndex)) {
                    cutoffIndex = index;
                }
            }

            if (cutoffIndex != -1) {
                cleanedBody = fullBody.substring(0, cutoffIndex);
            }
        }

        // 4. Cleanup trailing whitespace
        return cleanedBody.trim();
    }


    /*
    Find original email using Message-ID headers
    */
    private Id findRelatedRecord(Messaging.InboundEmail email) {

        String messageId = email.inReplyTo;

        if (messageId == null && email.references != null && !email.references.isEmpty()) {
            messageId = email.references[0];
        }

        if (messageId == null) {
            return null;
        }

        List<EmailMessage> emails = [
            SELECT Id, RelatedToId
            FROM EmailMessage
            WHERE MessageIdentifier = :messageId
            LIMIT 1
        ];

        if (!emails.isEmpty()) {
            return emails[0].RelatedToId;
        }

        return null;
    }



    /*
    Fallback method if header matching fails
    */
    private Id extractRecordId(String subject) {

        if (String.isBlank(subject)) return null;

        Pattern p = Pattern.compile('\\(REF:\\s*([a-zA-Z0-9]{15,18})\\)');
        Matcher m = p.matcher(subject);

        if (m.find()) {

            try {

                Id recordId = (Id)m.group(1);

                if (recordId.getSObjectType() == INSA__Proposal__c.SObjectType) {
                    return recordId;
                }

            } catch (Exception e) {
                System.debug('Invalid RecordId in subject');
            }
        }

        return null;
    }



    /*
    Update proposal with carrier reply
    */
    private void processReply(String body, Id recordId) {

        if (String.isBlank(body)) return;

        INSA__Proposal__c proposal = new INSA__Proposal__c(
            Id = recordId
        );

        proposal.INSA__Terms_Conditions__c = body.left(32000);

        update proposal;
    }
    public static void sendCarrierReplyNotification(Id proposalId, String replyBody) {

    INSA__Proposal__c proposal = [
        SELECT Id, Name, Carrier_Name__c, OwnerId
        FROM INSA__Proposal__c
        WHERE Id = :proposalId
        LIMIT 1
    ];

    // Create short preview of reply
    String preview = replyBody != null ? replyBody.left(80) : '';

    CustomNotificationType notificationType = [
        SELECT Id
        FROM CustomNotificationType
        WHERE DeveloperName = 'Carreirs_Reply_with_TC'
        LIMIT 1
    ];

    Messaging.CustomNotification notification = new Messaging.CustomNotification();

    notification.setTitle('Carrier Reply Received');

    notification.setBody(
        'Carrier ' + proposal.Carrier_Name__c +
        ' replied to Proposal ' + proposal.Name +
        '. Preview: "' + preview + '"'
    );

    notification.setNotificationTypeId(notificationType.Id);

    // When user clicks notification it opens the Proposal record
    notification.setTargetId(proposal.Id);

    Set<String> recipients = new Set<String>();
    recipients.add(proposal.OwnerId);

    notification.send(recipients);
}

}