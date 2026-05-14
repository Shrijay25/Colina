public with sharing class ApplicationFieldsetValueProvider {

    public class Request {
        @InvocableVariable(required=true)
        public Id recordId;
    }

    public class EmailResult {
        @InvocableVariable public Id recordId;
        @InvocableVariable public String emailBody;
    }

    // ---- Safe HTML encoder (works in all API versions) ----
    private static String htmlEncode(String input) {
        if (input == null) return '';
        String s = input;
        s = s.replace('&', '&amp;');
        s = s.replace('<', '&lt;');
        s = s.replace('>', '&gt;');
        s = s.replace('"', '&quot;');
        s = s.replace('\'', '&#39;');
        return s;
    }

    @InvocableMethod(label='Get Application Field Values (HTML)')
    public static List<EmailResult> getValues(List<Request> requests) {

        List<EmailResult> results = new List<EmailResult>();
        if (requests == null || requests.isEmpty()) return results;

        Set<Id> appIds = new Set<Id>();
        for (Request r : requests)
            if (r != null && r.recordId != null) appIds.add(r.recordId);
        if (appIds.isEmpty()) return results;

        Schema.SObjectType appType = Schema.getGlobalDescribe().get('INSA__Application__c');
        Schema.DescribeSObjectResult describe = appType.getDescribe();
        Map<String, Schema.SObjectField> fieldMap = describe.fields.getMap();

        Map<Id, SObject> apps = new Map<Id, SObject>(
            Database.query(
                'SELECT Id, INSA__Application_Questionnaire__c ' +
                'FROM INSA__Application__c WHERE Id IN :appIds'
            )
        );

        Set<Id> qIds = new Set<Id>();
        for (SObject a : apps.values()) {
            Id q = (Id)a.get('INSA__Application_Questionnaire__c');
            if (q != null) qIds.add(q);
        }

        Map<Id, String> qToFieldset = new Map<Id, String>();
        if (!qIds.isEmpty()) {
            for (SObject q : Database.query(
                'SELECT Id, INSA__Field_Set__c FROM INSA__Application_Questionnaire__c WHERE Id IN :qIds'
            )) {
                qToFieldset.put((Id)q.get('Id'), (String)q.get('INSA__Field_Set__c'));
            }
        }

        Map<String, Schema.FieldSet> allFieldsets = describe.fieldSets.getMap();

        for (Id appId : apps.keySet()) {

            Id qId = (Id)apps.get(appId).get('INSA__Application_Questionnaire__c');
            String fsName = qToFieldset.get(qId);
            if (String.isBlank(fsName)) continue;

            Schema.FieldSet fs = allFieldsets.get(fsName);
            if (fs == null) continue;

            List<String> queryFields = new List<String>();
            for (Schema.FieldSetMember m : fs.getFields()) {
                String api = m.getFieldPath();
                if (fieldMap.containsKey(api) &&
                    fieldMap.get(api).getDescribe().isAccessible()) {
                    queryFields.add(api);
                }
            }

            if (queryFields.isEmpty()) continue;

            String soql =
                'SELECT Id,' + String.join(queryFields, ',') +
                ' FROM INSA__Application__c WHERE Id = :appId';

            List<SObject> recs = Database.query(soql);
            if (recs.isEmpty()) continue;
            SObject app = recs[0];

            // ===== HTML BUILD =====
            String body =
                '<table border="1" cellpadding="6" cellspacing="0" style="border-collapse:collapse;font-family:Arial;">' +
                '<tr style="background:#f3f3f3;"><th align="left">Field</th><th align="left">Value</th></tr>';

            for (Schema.FieldSetMember m : fs.getFields()) {

                String api = m.getFieldPath();
                if (!fieldMap.containsKey(api)) continue;

                Schema.DescribeFieldResult f = fieldMap.get(api).getDescribe();
                if (!f.isAccessible()) continue;

                Object raw = app.get(api);
                String val = raw == null ? '' : htmlEncode(String.valueOf(raw));

                body +=
                    '<tr>' +
                    '<td><b>' + htmlEncode(f.getLabel()) + '</b></td>' +
                    '<td>' + val + '</td>' +
                    '</tr>';
            }

            body += '</table>';

            EmailResult er = new EmailResult();
            er.recordId = appId;
            er.emailBody = body;
            results.add(er);
        }

        return results;
    }
}