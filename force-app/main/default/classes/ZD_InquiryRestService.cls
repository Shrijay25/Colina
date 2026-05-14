@RestResource(urlMapping='/SFNewInquiry')
global without sharing class ZD_InquiryRestService {

    global class InquiryWrapper {
        public String companyName;
        public String firstName;
        public String lastName;
        public String email;
        public String phone;
        public String city;
        public String description;
        public Long zendeskTicketNumber;
        public String notes;
        public String source;
        public String productType;
        public String ownerEmail;
    }

    // Get Owner Id from Email (safe fallback)
    public static Id getOwnerIdFromEmail(String ownerEmail) {

        if (String.isBlank(ownerEmail)) {
            return UserInfo.getUserId();
        }

        List<User> users = [
            SELECT Id
            FROM User
            WHERE Email = :ownerEmail
            AND IsActive = true
            LIMIT 1
        ];

        return users.isEmpty() ? UserInfo.getUserId() : users[0].Id;
    }

    // Get Record Type Id safely
    private static Id getRecordTypeId() {
        Map<String, Schema.RecordTypeInfo> rtMap =
            Schema.SObjectType.INSA__Inquiry__c.getRecordTypeInfosByDeveloperName();

        if (rtMap.containsKey('Property_Casualty')) {
            return rtMap.get('Property_Casualty').getRecordTypeId();
        }

        return null; // allow insert if org allows null record type
    }

    // Extract company from [COMPANY=Value]
private static String extractCompany(String description) {
    if (String.isBlank(description)) return null;

    Pattern p = Pattern.compile('(?i)\\[Company Name:(.*?)\\]');
    Matcher m = p.matcher(description);

    if (m.find()) {
        return m.group(1).trim();
    }
    return null;
}

// Remove tag from description
private static String cleanDescription(String description) {
    if (String.isBlank(description)) return description;

    return description.replaceAll('(?i)\\[Company Name:(.*?)\\]', '').trim();
}



    @HttpPost
    global static String createInquiry() {

        try {
            if (RestContext.request.requestBody == null) {
                RestContext.response.statusCode = 400;
                return 'Request body is missing';
            }

            InquiryWrapper wrapper = (InquiryWrapper) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                InquiryWrapper.class
            );
            system.debug('body :'+wrapper);
            String extractedCompany = extractCompany(wrapper.description);

// priority: explicit field > extracted tag
String finalCompany = extractedCompany;

if (String.isBlank(finalCompany)) {
    RestContext.response.statusCode = 400;
    return 'Company Name is required (send companyName or include [COMPANY=...] in description)';
}

// clean description before saving
wrapper.description = cleanDescription(wrapper.description);



            INSA__Inquiry__c inquiry = new INSA__Inquiry__c();
            inquiry.INSA__Company_Name__c = finalCompany;
            //inquiry.INSA__Company_Name__c = wrapper.companyName;
            inquiry.INSA__First_Name__c = wrapper.firstName;
            inquiry.INSA__Last_Name__c = wrapper.lastName;
            inquiry.INSA__Email__c = wrapper.email;
            inquiry.INSA__Phone__c = wrapper.phone;
            inquiry.INSA__City__c = wrapper.city;
            inquiry.INSA__Description__c = wrapper.description;
            inquiry.Zendesk_Ticket_Reference_Number__c = wrapper.zendeskTicketNumber;
            inquiry.INSA__Notes__c = wrapper.notes;
            inquiry.INSA__Source__c = wrapper.source;

            inquiry.RecordTypeId = getRecordTypeId();
            inquiry.OwnerId = getOwnerIdFromEmail(wrapper.ownerEmail);

            insert inquiry;

            RestContext.response.statusCode = 201;
            return inquiry.Id;

        } catch (Exception e) {
            RestContext.response.statusCode = 500;
            return 'Error: ' + e.getMessage();
        }
    }
}