public with sharing class BrokerEdgeProposalPayloadService {

    // ─────────────────────────────────────────
    //  WRAPPER CLASSES
    // ─────────────────────────────────────────

    public class ProposalPayload {
        public String clientId;
        public String proposerType;
        public String clientName;
        public String quoteNo;
        public String transactionType;
        public String policyNumber;
        public String termType;
        public String retentionType;
        public String effectiveDate;
        public String expiryDate;
        public String department;
        public String insuranceType;
        public String insuranceCompany;
        public String currencyType;
        public String schemes;
        public String policyIsland;
        public String subProfitCenter;
        public String AuthorizerName;
        public String Jurisdiction;
        public String NatureofBusiness;
        public String TerritorialLimits;
        public String ApplicantDriver;

        public List<CoInsuranceDetail>   coInsuranceDetails;
        public BrokerCommissionDetail    brokerCommissionDetails;
        public PolicyProducerDetail      policyProducerDetails;
        public ManagerOverrideCommission managerOverrideCommission;
        public ReferrerCommission        referrerCommission;
    }

    public class CoInsuranceDetail {
        public String coinsuranceCompany;
        public String coInsurance;
        public String coinsPolicyNo;
    }

    public class BrokerCommissionDetail {
        public String businessType;
        public String brokerName;
        public String brokerCommission;
        public String profitCenter;
    }

    public class PolicyProducerDetail {
        public String department;
        public String subDepartment;
        public String producer;
        public String commPercentage;
        public String producerType;
        public String commissionType;
    }

    public class ManagerOverrideCommission {
        public String producer;
        public String commPercentage;
        public String commissionType;
    }

    public class ReferrerCommission {
        public String department;
        public String referrerName;
        public String commPercentage;
        public String commissionType;
    }

    // ─────────────────────────────────────────
    //  PUBLIC ENTRY POINTS
    // ─────────────────────────────────────────

    public static String buildJSON(Id proposalId) {
        ProposalPayload payload = buildPayload(proposalId);
        return serializeOrdered(payload);
    }

    public static ProposalPayload buildPayload(Id proposalId) {

        INSA__Proposal__c proposal = [
            SELECT Id,
                   BE_ClientId__c,
                   BE_Quote_No__c,
                   Transaction_Type__c,
                   Term_Type__c,
                   SubProfitCenter__c,
                   Schemes__c,
                   Currency_Type__c,
                   Insurance_Type__c,
                   Insurance_Company__c,
                   Department__c,
                   INSA__Expiry_Date__c,
                   Effective_Date__c,
                   Retention_Type__c,
                   Business_Type__c,
                   Broker_Name__c,
                   Broker_Commission__c,
                   Profit_Center__c,Authorizer_Name__c,
                   Jurisdiction__c,
                   Nature_of_Business__c,
                   Territorial_Limits__c,
                   Applicatnt_Drivers__c,
                   Producer_Type__c,
                   Producer__c,
                   Policy_Island__c,
                   Actual_commission__c,
                   Department_policy__c
            FROM INSA__Proposal__c
            WHERE Id = :proposalId
            LIMIT 1
        ];

        System.debug('#proposal=' + proposal);

        ProposalPayload payload = new ProposalPayload();

        // ── Flat fields ──────────────────────────────────────────────────
        payload.clientId        = proposal.BE_ClientId__c;
        payload.transactionType = proposal.Transaction_Type__c;
        payload.termType        = proposal.Term_Type__c;
        payload.subProfitCenter = proposal.SubProfitCenter__c;
        payload.schemes         = proposal.Schemes__c;
        payload.currencyType    = proposal.Currency_Type__c;
        payload.insuranceType   = proposal.Insurance_Type__c;
        payload.department      = proposal.Department__c;
        payload.retentionType   = proposal.Retention_Type__c;
        payload.insuranceCompany=  Proposal.Insurance_Company__c;

        payload.effectiveDate = proposal.Effective_Date__c != null
                                ? proposal.Effective_Date__c.format()
                                : null;

        payload.expiryDate = proposal.INSA__Expiry_Date__c != null
                             ? proposal.INSA__Expiry_Date__c.format()
                             : null;

        // ── Null until field mappings are confirmed ──────────────────────
        payload.proposerType     = null;
        payload.clientName       = null;
        payload.quoteNo          = proposal.BE_Quote_No__c;
        payload.policyNumber     = null;
        //payload.insuranceCompany = null;
        payload.policyIsland     = proposal.Policy_Island__c;
        payload.Jurisdiction     = proposal.Jurisdiction__c;  

        // ── CoInsuranceDetails ───────────────────────────────────────────
        // Fields not yet confirmed — sends null until mappings are provided
        CoInsuranceDetail coInsuranceDetail = new CoInsuranceDetail();
        coInsuranceDetail.coinsuranceCompany = null;
        coInsuranceDetail.coInsurance        = null;
        coInsuranceDetail.coinsPolicyNo      = null;

        if (hasAnyValue(coInsuranceDetail)) {
            payload.coInsuranceDetails = new List<CoInsuranceDetail>{ coInsuranceDetail };
        } else {
            payload.coInsuranceDetails = null;
        }

        // ── BrokerCommissionDetails ──────────────────────────────────────
        // Fields confirmed: Business_Type__c, Broker_Name__c,
        //                   Broker_Commission__c, Profit_Center__c
        BrokerCommissionDetail brokerCommission = new BrokerCommissionDetail();
        brokerCommission.businessType     = proposal.Business_Type__c;
        brokerCommission.brokerName       = proposal.Broker_Name__c;
        brokerCommission.brokerCommission = proposal.Broker_Commission__c != null
                                            ? String.valueOf(proposal.Broker_Commission__c)
                                            : null;
        brokerCommission.profitCenter     = proposal.Profit_Center__c;

        if (hasAnyValue(brokerCommission)) {
            payload.brokerCommissionDetails = brokerCommission;
        } else {
            payload.brokerCommissionDetails = null;
        }

        // ── PolicyProducerDetails ────────────────────────────────────────
        // Fields not yet confirmed — sends null until mappings are provided
        PolicyProducerDetail policyProducer = new PolicyProducerDetail();
        policyProducer.department     = proposal.Department_policy__c;
        policyProducer.subDepartment  = null;
        policyProducer.producer       = proposal.Producer__c;
         policyProducer.commPercentage = proposal.Actual_commission__c != null 
        ? String.valueOf(proposal.Actual_commission__c.setScale(2)) 
        : null;
        policyProducer.producerType   = proposal.Producer_Type__c;
        policyProducer.commissionType = null;

        if (hasAnyValue(policyProducer)) {
            payload.policyProducerDetails = policyProducer;
        } else {
            payload.policyProducerDetails = null;
        }

        // ── ManagerOverrideCommission ────────────────────────────────────
        // Fields not yet confirmed — sends null until mappings are provided
        ManagerOverrideCommission managerOverride = new ManagerOverrideCommission();
        managerOverride.producer       = null;
        managerOverride.commPercentage = null;
        managerOverride.commissionType = null;

        if (hasAnyValue(managerOverride)) {
            payload.managerOverrideCommission = managerOverride;
        } else {
            payload.managerOverrideCommission = null;
        }

        // ── ReferrerCommission ───────────────────────────────────────────
        // Fields not yet confirmed — sends null until mappings are provided
        ReferrerCommission referrer = new ReferrerCommission();
        referrer.department     = null;
        referrer.referrerName   = null;
        referrer.commPercentage = null;
        referrer.commissionType = null;

        if (hasAnyValue(referrer)) {
            payload.referrerCommission = referrer;
        } else {
            payload.referrerCommission = null;
        }

        return payload;
    }

    // ─────────────────────────────────────────
    //  SERIALISATION — ordered to match API contract exactly
    // ─────────────────────────────────────────

    private static String serializeOrdered(ProposalPayload payload) {

        JSONGenerator gen = JSON.createGenerator(true);
        gen.writeStartObject();

        writeStringSafe(gen, 'ClientId',        payload.clientId);
        writeStringSafe(gen, 'ProposerType',     payload.proposerType);
        writeStringSafe(gen, 'ClientName',       payload.clientName);
        writeStringSafe(gen, 'QuoteNo',          payload.quoteNo);
        writeStringSafe(gen, 'TransactionType',  payload.transactionType);
        writeStringSafe(gen, 'PolicyNumber',     payload.policyNumber);
        writeStringSafe(gen, 'TermType',         payload.termType);
        writeStringSafe(gen, 'RetentionType',    payload.retentionType);
        writeStringSafe(gen, 'EffectiveDate',    payload.effectiveDate);
        writeStringSafe(gen, 'ExpiryDate',       payload.expiryDate);
        writeStringSafe(gen, 'Department',       payload.department);
        writeStringSafe(gen, 'InsuranceType',    payload.insuranceType);
        writeStringSafe(gen, 'InsuranceCompany', payload.insuranceCompany);
        writeStringSafe(gen, 'CurrencyType',     payload.currencyType);
        writeStringSafe(gen, 'Schemes',          payload.schemes);
        writeStringSafe(gen, 'PolicyIsland',     payload.policyIsland);
        writeStringSafe(gen, 'SubProfitCenter',  payload.subProfitCenter);
        writeObjectSafe(gen, 'Jurisdiction', payload.Jurisdiction);

        // ── CoInsuranceDetails ───────────────────────
        gen.writeFieldName('CoInsuranceDetails');
        if (payload.coInsuranceDetails == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.coInsuranceDetails);
        }

        // ── BrokerCommissionDetails ──────────────────
        gen.writeFieldName('BrokerCommissionDetails');
        if (payload.brokerCommissionDetails == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.brokerCommissionDetails);
        }

        // ── PolicyProducerDetails ────────────────────
        gen.writeFieldName('PolicyProducerDetails');
        if (payload.policyProducerDetails == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.policyProducerDetails);
        }

        // ── ManagerOverrideCommission ────────────────
        gen.writeFieldName('ManagerOverrideCommission');
        if (payload.managerOverrideCommission == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.managerOverrideCommission);
        }

        // ── ReferrerCommission ───────────────────────
        gen.writeFieldName('ReferrerCommission');
        if (payload.referrerCommission == null) {
            gen.writeNull();
        } else {
            gen.writeObject(payload.referrerCommission);
        }

        gen.writeEndObject();
          System.debug('#ProposalPayloadJSON=' + gen.getAsString());
        return gen.getAsString();
    }

    // ─────────────────────────────────────────
    //  HELPER METHODS
    // ─────────────────────────────────────────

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

    public static void debugPayload(Object payload) {
        Map<String, Object> data =
            (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(payload));
        for (String key : data.keySet()) {
           System.debug(key + ' : ' + data.get(key));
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