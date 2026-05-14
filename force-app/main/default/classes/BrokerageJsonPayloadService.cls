public with sharing class BrokerageJsonPayloadService {

    private static final String PROPOSER_INDIVIDUAL = 'Individual';
    private static final String PROPOSER_COMPANY    = 'Company';
    //   WRAPPER CLASS  
    
    public class ClientPayload {
        public String clientId;
        public String proposerType;
        public String salutation;
        public String firstName;
        public String middleName;
        public String lastName;
        public String companyName;
        public String companyType;
        public String companyRegNo;
        public String dateofCompEstablish;
        public String companyVAT;
        public String productType;
        public String natureofBusiness;
        public String department;
        public String category;
        public String venderVatTinNo;
        public String creditHistory;
        public String producerName;
        public String acExecutiveName;
        public String nationality;
        public String dob;
        public String marital;
        public String gender;
        public String occupation;
        public String suffix;
        public String countryOfBirth;
        public String typeofBusiness;
        public String entity;
        public String height;
        public String weight;
        public String Basecurrency;

        public ContactDetails contactDetails;
        public Address homeAddress;
        public Address mailingAddress;
        public PepInfo pepInfo;

        public List<SecondaryContact> secondaryContacts;
        public List<DocumentInfo> documentsInfo;
        public List<IdentityInfo> identityInfo;
        public EmploymentDetails employmentDetails;
        public List<BeneficialOwner> beneficialOwners;
    }

    public class ContactDetails {
        public String cellularNo;
        public String altPhoneNo;
        public String fax;
        public String businessTelephone;
        public String phoneNo;
        public String emailAddress;
        public String preferredContact;
        public String secEmailAddress;
    }

    public class Address {
        public String country;
        public String streetName;
        public String postBox;
        public String city;
        public String island;
        public Boolean isMailingAddressSame;
    }

    public class PepInfo {
        public String firstName;
        public String lastName;
        public String officePosition;
        public String officePositionCodeOtherDesc;
        public String relationship;
        public String relationshipOtherDesc;
        public String titleOfPositionHeld;
        public String jurisdictionPositionHeld;
        public String positionHeldFrom;
        public String periodPositionTo;
        public String sourceOfWealthCode;
        public String sourceOfWealthCodeOtherDesc;
    }

    public class SecondaryContact {
        public String salutation;
        public String firstName;
        public String lastName;
        public String middleName;
        public String nationality;
        public String dob;
        public String gender;
        public String marital;
        public String relation;
        public String height;
        public String weight;
        public Address homeAddress;
    }

    public class DocumentInfo {
        public String description;
        public String fileName;
        public String fileContent;
    }

    public class IdentityInfo {
        public String idType;
        public String idNo;
        public String issueDate;
        public String expiryDate;
        public String renewDate;
        public String country;
        public String city;
        public DocumentInfo documentsInfo;
    }

    public class EmploymentDetails {
        public String empPosition;
        public String empCompanyName;
        public String empPhone;
        public String empFax;
        public String empEmailAddress;
        public String salary;
        public String sourceOfIncome;
        public String sourceOfIncomeDesc;
        public String natureOfBusiness;
        public Address homeAddress;
    }

    public class BeneficialOwner {
        public String ownerShipName;
        public String ownershipPercentage;
    }

    public static String buildJSON(Id applicationId) {
        ClientPayload payload = buildPayload(applicationId);
        String payloadJSON = serializeOrdered(payload);
        return payloadJSON;
    }

    public static ClientPayload buildPayload(Id applicationId) {

        INSA__Application__c application = [
            SELECT Id,BE_ClientId__c,
                   INSA__Applicant__c,
                   INSA__Client__c,
                   INSA__Applicant__r.salutation,
                   INSA__Applicant__r.FirstName,
                   INSA__Applicant__r.MiddleName,
                   INSA__Applicant__r.LastName,
                   INSA__Applicant__r.Proposer_Type__c,
                   //INSA__Applicant__r.Department,
                   INSA__Applicant__r.Company_Name__c,
                   //INSA__Applicant__r.Company_Type__c,
                   INSA__Client__r.Company_Type__c,
            	   INSA__Client__r.VAT__c, 	
                   INSA__Client__r.Product_Type__c,
                   INSA__Client__r.Nature_of_Business__c,
                   INSA__Client__r.Employment_Nature_of_Business__c,
                   INSA__Applicant__r.Country__c,
                   INSA__Applicant__r.City__c,
                   INSA__Applicant__r.Street_Name__c,
                   INSA__Applicant__r.Post_Box__c,
                   INSA__Applicant__r.Island__c,
                   INSA__Applicant__r.MobilePhone,
                   INSA__Applicant__r.Email,
                   INSA__Applicant__r.Preferred_Contact_Method__c,
                   INSA__Applicant__r.Marital_Status__c,
                   INSA__Applicant__r.Base_Currency__c,
                   INSA__Applicant__r.Secondary_Email__c,
                   INSA__Applicant__r.Phone,
                   INSA__Applicant__r.Alt_Phone__c,
                   INSA__Applicant__r.Business_Telephone__c,
                   INSA__Applicant__r.fax,
                   INSA__Applicant__r.Mailing_Address_same_as_Company_Address__c,
                   INSA__Applicant__r.Birthdate,
                   INSA__Applicant__r.Gender__c,
                   INSA__Applicant__r.Type_of_Business__c,
                   INSA__Applicant__r.Entity__c,
                   INSA__Applicant__r.Vendor_VAT_Tin_No__c,
                   INSA__Client__r.Category_Individual__c,
            	   INSA__Client__r.Category_Company__c,	 
            	   INSA__Applicant__r.Date_Registered__c,
            	   INSA__Client__r.Proposer_Type__c
                   FROM INSA__Application__c
            WHERE Id =: applicationId
            LIMIT 1
        ];
        System.debug('#application='+application);
        List<INSA__KYC_Document__c> kycDocumentList = [
            SELECT Id,
                   INSA__Document_Type__c,
                   INSA__Document_Number__c,
                   INSA__Expiry_Date__c,
                   INSA__Issuing_Country__c
            FROM INSA__KYC_Document__c
            WHERE INSA__Account__c = :application.INSA__Client__c
               OR INSA__Contact__c = :application.INSA__Applicant__c
        ];

        ClientPayload payload = new ClientPayload();

        payload.secondaryContacts = new List<SecondaryContact>();
        payload.documentsInfo     = new List<DocumentInfo>();
        payload.identityInfo      = new List<IdentityInfo>();
        payload.beneficialOwners  = new List<BeneficialOwner>();

        payload.clientId         = application.BE_ClientId__c;
        payload.proposerType     = application.INSA__Applicant__r.Proposer_Type__c;
        //payload.proposerType     = 'Individual';    
        payload.firstName        = application.INSA__Applicant__r.FirstName;
        payload.middleName       = application.INSA__Applicant__r.MiddleName;
        payload.lastName         = application.INSA__Applicant__r.LastName;
        payload.companyName      = application.INSA__Applicant__r.Company_Name__c;
        payload.companyType      = application.INSA__Client__r.Company_Type__c;
        payload.companyVAT  	 = application.INSA__Client__r.VAT__c;       
        payload.productType      = application.INSA__Client__r.Product_Type__c;
        payload.salutation       = application.INSA__Applicant__r.salutation;
        if(application.INSA__Client__r.Proposer_Type__c == 'Individual'){
         payload.natureofBusiness = application.INSA__Client__r.Nature_of_Business__c;   
        }
        else{
		 payload.natureofBusiness = application.INSA__Client__r.Employment_Nature_of_Business__c;
        }
        if(application.INSA__Client__r.Proposer_Type__c == 'Individual'){
         payload.category = application.INSA__Client__r.Category_Individual__c;   
        }
        else{
		 payload.category = application.INSA__Client__r.Category_Company__c;
        }
        //payload.department     = application.INSA__Applicant__r.Department;
        payload.department       = 'General';
        payload.marital          = application.INSA__Applicant__r.Marital_Status__c;
        payload.Basecurrency     = application.INSA__Applicant__r.Base_Currency__c;
        //payload.Basecurrency     = 'US Dollar';
        if(application.INSA__Applicant__r.Birthdate != null){
        payload.dob              = application.INSA__Applicant__r.Birthdate.format();
        }
        else{
        payload.dob              ='31/01/1999';
        }
        payload.gender           = application.INSA__Applicant__r.Gender__c;
        //payload.gender           = 'Male';
        payload.typeofBusiness   = application.INSA__Applicant__r.Type_of_Business__c;
        //payload.typeofBusiness   = 'Mastercard';
        payload.entity           = application.INSA__Applicant__r.Entity__c;
        //payload.entity           = 'Bank';
        payload.venderVatTinNo   = application.INSA__Applicant__r.Vendor_VAT_Tin_No__c;
        
        payload.dateofCompEstablish =
            application.INSA__Applicant__r.Date_Registered__c != null
            ? application.INSA__Applicant__r.Date_Registered__c.format()
            : null;

        //payload.dateofCompEstablish = application.INSA__Applicant__r.Date_Registered__c.format();
      


        ContactDetails contactDetails = new ContactDetails();
        contactDetails.cellularNo        = application.INSA__Applicant__r.MobilePhone;
        contactDetails.altPhoneNo        = application.INSA__Applicant__r.Alt_Phone__c;
        contactDetails.fax               = application.INSA__Applicant__r.Fax;
        contactDetails.emailAddress      = application.INSA__Applicant__r.Email;
        contactDetails.preferredContact  = application.INSA__Applicant__r.Preferred_Contact_Method__c;
        contactDetails.businessTelephone = application.INSA__Applicant__r.Business_Telephone__c;
        contactDetails.secEmailAddress   = application.INSA__Applicant__r.Secondary_Email__c;
        contactDetails.phoneNo           = application.INSA__Applicant__r.Phone;

        if (hasAnyValue(contactDetails)) {
            payload.contactDetails = contactDetails;
        }

        Address homeAddress = new Address();
        homeAddress.country     = application.INSA__Applicant__r.Country__c;
        homeAddress.streetName  = application.INSA__Applicant__r.Street_Name__c;
        homeAddress.postBox     = application.INSA__Applicant__r.Post_Box__c;
        homeAddress.city        = application.INSA__Applicant__r.City__c;
        homeAddress.island      = application.INSA__Applicant__r.Island__c;
        homeAddress.isMailingAddressSame = application.INSA__Applicant__r.Mailing_Address_same_as_Company_Address__c;

        if (hasAnyValue(homeAddress)) {
            payload.homeAddress = homeAddress;
        }

        Address mailingAddress = new Address();
        mailingAddress.country     = homeAddress.country;
        mailingAddress.streetName  = homeAddress.streetName;
        mailingAddress.postBox     = homeAddress.postBox;
        mailingAddress.city        = homeAddress.city;
        mailingAddress.island      = homeAddress.island;
        mailingAddress.isMailingAddressSame = homeAddress.isMailingAddressSame;

        if (hasAnyValue(mailingAddress)) {
            payload.mailingAddress = mailingAddress;
        }

        for (INSA__KYC_Document__c kycDocument : kycDocumentList) {

            IdentityInfo identityInfo = new IdentityInfo();
            identityInfo.idType     = kycDocument.INSA__Document_Type__c;
            identityInfo.idNo       = kycDocument.INSA__Document_Number__c;
            identityInfo.expiryDate = String.valueOf(kycDocument.INSA__Expiry_Date__c);
            identityInfo.country    = kycDocument.INSA__Issuing_Country__c;

            DocumentInfo documentInfo = new DocumentInfo();
            documentInfo.description = kycDocument.INSA__Document_Type__c;
            documentInfo.fileName    = null;
            documentInfo.fileContent = null;

            identityInfo.documentsInfo = documentInfo;

            payload.identityInfo.add(identityInfo);
            payload.documentsInfo.add(documentInfo);
        }

        if (payload.identityInfo.isEmpty()) payload.identityInfo = null;
        if (payload.documentsInfo.isEmpty()) payload.documentsInfo = null;

        for (Contact contact : [
            SELECT salutation, FirstName, MiddleName, LastName,
                   Gender__c, Birthdate, Relationship__c,
                   Height__c, Weight__c, Nationality__c,
                   Country__c, Street_Name__c, Post_Box__c, Island__c,
                   Marital_Status__c, City__c, Mailing_Address_same_as_Company_Address__c
            FROM Contact
            WHERE Secondary_Contact__c = TRUE
              AND Primary_Contact__c = :application.INSA__Applicant__c
        ]) {

            SecondaryContact secondaryContact = new SecondaryContact();
            secondaryContact.salutation = contact.salutation;
            secondaryContact.firstName  = contact.FirstName;
            secondaryContact.middleName = contact.MiddleName;
            secondaryContact.lastName   = contact.LastName;
            secondaryContact.nationality = contact.Nationality__c;
            secondaryContact.gender     = contact.Gender__c;
            secondaryContact.dob =     contact.Birthdate != null ? contact.Birthdate.format() : null;
            //secondaryContact.dob        = contact.Birthdate.format();
            secondaryContact.marital    = contact.Marital_Status__c;
            secondaryContact.relation   = contact.Relationship__c;
            secondaryContact.height     = String.valueOf(contact.Height__c);
            secondaryContact.weight     = String.valueOf(contact.Weight__c);

            Address secondaryHomeAddress = new Address();
            secondaryHomeAddress.country  = contact.Country__c;
            secondaryHomeAddress.streetName = contact.Street_Name__c;
            secondaryHomeAddress.postBox = contact.Post_Box__c;
            secondaryHomeAddress.island  = contact.Island__c;
            secondaryHomeAddress.isMailingAddressSame =
                contact.Mailing_Address_same_as_Company_Address__c;
            secondaryHomeAddress.city = contact.City__c;

            if (hasAnyValue(secondaryHomeAddress)) {
                secondaryContact.homeAddress = secondaryHomeAddress;
            }

            if (hasAnyValue(secondaryContact)) {
                payload.secondaryContacts.add(secondaryContact);
            }
        }

        if (payload.secondaryContacts.isEmpty()) {
            payload.secondaryContacts = null;
        }
        if (payload.beneficialOwners != null && payload.beneficialOwners.isEmpty()) {
             payload.beneficialOwners = null;
        }
        return payload;
    }

    private static String serializeOrdered(ClientPayload payload) {

        JSONGenerator gen = JSON.createGenerator(true);
        gen.writeStartObject();

        writeStringSafe(gen, 'clientId', payload.clientId);
        writeStringSafe(gen, 'proposerType', payload.proposerType);
        writeStringSafe(gen, 'firstName', payload.firstName);
        writeStringSafe(gen, 'middleName', payload.middleName);
        writeStringSafe(gen, 'lastName', payload.lastName);
        writeStringSafe(gen, 'companyName', payload.companyName);
        writeStringSafe(gen, 'companyType', payload.companyType);
        writeStringSafe(gen, 'companyRegNo', payload.companyRegNo);
       // writeObjectSafe(gen, 'dateofCompEstablish', payload.dateofCompEstablish);
        writeStringSafe(gen, 'companyVAT', payload.companyVAT);
        writeStringSafe(gen, 'productType', payload.productType);
        writeStringSafe(gen, 'natureofBusiness', payload.natureofBusiness);
        writeStringSafe(gen, 'department', payload.department);
        writeStringSafe(gen, 'category', payload.category);
        writeStringSafe(gen, 'venderVatTinNo', payload.venderVatTinNo);
        writeStringSafe(gen, 'creditHistory', payload.creditHistory);
        writeStringSafe(gen, 'producerName', payload.producerName);
        writeStringSafe(gen, 'acExecutiveName', payload.acExecutiveName);
        writeStringSafe(gen, 'salutation', payload.salutation);
        writeStringSafe(gen, 'nationality', payload.nationality);
        //writeObjectSafe(gen, 'dob', payload.dob);
        writeStringSafe(gen, 'marital', payload.marital);
        writeStringSafe(gen, 'currency', payload.Basecurrency);
        writeStringSafe(gen, 'gender', payload.gender);
        writeStringSafe(gen, 'occupation', payload.occupation);
        writeStringSafe(gen, 'suffix', payload.suffix);
        writeStringSafe(gen, 'countryOfBirth', payload.countryOfBirth);
        writeStringSafe(gen, 'typeofBusiness', payload.typeofBusiness);
        writeStringSafe(gen, 'entity', payload.entity);
        writeObjectSafe(gen, 'height', payload.height);
        writeObjectSafe(gen, 'weight', payload.weight);
        // DOB & Company Establishment Date – Conditional as per Proposer Type
        if (payload.proposerType == PROPOSER_INDIVIDUAL) {
        writeObjectSafe(gen, 'dob', payload.dob);
        gen.writeNullField('dateofCompEstablish'); // Explicitly exclude
        }
        else if (payload.proposerType == PROPOSER_COMPANY) {
             writeObjectSafe(gen, 'dateofCompEstablish', payload.dateofCompEstablish);
            gen.writeNullField('dob'); // Explicitly exclude
        }
        else {
        // Fallback safety (optional)
            gen.writeNullField('dob');
            gen.writeNullField('dateofCompEstablish');
        }


        gen.writeFieldName('ContactDetails');
        if (payload.contactDetails == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.contactDetails);
        }

        gen.writeFieldName('HomeAddress');
        if (payload.homeAddress == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.homeAddress);
        }

        gen.writeFieldName('MailingAddress');
        if (payload.mailingAddress == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.mailingAddress);
        }

        gen.writeFieldName('PEPInfo');
        if (payload.pepInfo == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.pepInfo);
        }

        gen.writeFieldName('SecondaryContacts');
        if (payload.secondaryContacts == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.secondaryContacts);
        }

        gen.writeFieldName('DocumentsInfo');
        if (payload.documentsInfo == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.documentsInfo);
        }

        gen.writeFieldName('IdentityInfo');
        if (payload.identityInfo == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.identityInfo);
        }

        gen.writeFieldName('EmploymentDetails');
        if (payload.employmentDetails == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.employmentDetails);
        }

        gen.writeFieldName('BeneficialOwners');
        if (payload.beneficialOwners == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.beneficialOwners);
        }

        gen.writeEndObject();
        system.debug(+gen.getAsString());
        return gen.getAsString();
    }

    private static void writeStringSafe(JSONGenerator gen, String fieldName, String value) {
        if (value == null) {
            gen.writeNullField(fieldName);
        } else {
            gen.writeStringField(fieldName, value);
        }
    }

    private static void writeObjectSafe(JSONGenerator gen, String fieldName, Object value) {
        if (value == null) {
            gen.writeNullField(fieldName);
        } else {
            gen.writeObjectField(fieldName, value);
        }
    }

    private static Boolean hasAnyValue(Object obj) {
        if (obj == null) return false;
        Map<String, Object> m =
            (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(obj));
        for (Object v : m.values()) {
            if (v != null) return true;
        }
        return false;
    }
}