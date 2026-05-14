public without sharing class PublicApplicationController {

    @AuraEnabled(cacheable=true)
    public static INSA__Application__c getApplication(String encodedId) {

        if (String.isBlank(encodedId)) return null;

        String decodedId = EncodingUtil.base64Decode(encodedId).toString();

        return [
            SELECT Id
            FROM INSA__Application__c
            WHERE Id = :decodedId
            LIMIT 1
        ];
    }
    @AuraEnabled(cacheable=true)
    public static INSA__Application__c getAppRecord(String recordId) {

        return [
            SELECT Id,Work_Phone__c,INSA__Stage__c
            FROM INSA__Application__c
            WHERE Id = :recordId
            LIMIT 1
        ];
    }

@AuraEnabled
public static void saveDynamicRecord(Id recordId, Map<String,Object> values) {

    INSA__Application__c rec = new INSA__Application__c(Id = recordId);

    Map<String, Schema.SObjectField> fieldMap =
        INSA__Application__c.SObjectType.getDescribe().fields.getMap();

    for (String field : values.keySet()) {

        if (!fieldMap.containsKey(field)) continue;

        Object val = values.get(field);
        if (val == null) continue;

        Schema.DisplayType type =
            fieldMap.get(field).getDescribe().getType();

        try {

            // Numbers
            if (type == Schema.DisplayType.Integer ||
                type == Schema.DisplayType.Double ||
                type == Schema.DisplayType.Currency ||
                type == Schema.DisplayType.Percent) {

                val = Decimal.valueOf(String.valueOf(val));
            }

            // Boolean
            else if (type == Schema.DisplayType.Boolean) {
                val = (String.valueOf(val) == 'true');
            }

            // Date
            else if (type == Schema.DisplayType.Date) {
                val = Date.valueOf(String.valueOf(val));
            }

            // DateTime
            else if (type == Schema.DisplayType.DateTime) {
                val = Datetime.valueOf(String.valueOf(val));
            }

            rec.put(field, val);

        } catch (Exception e) {
            System.debug('Skipping field due to conversion error: ' + field);
        }
    }


    update rec;
}

}