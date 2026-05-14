public without sharing class ApplicationFieldsetLwcService {

//     @AuraEnabled(cacheable=true)
//     public static List<Map<String,Object>> getFieldsetData(Id recordId) {

//         String fsName = 'Contractor_All_Risk';

//         Schema.FieldSet fs =
//             INSA__Application__c.SObjectType
//             .getDescribe()
//             .fieldSets.getMap()
//             .get(fsName);

//         List<String> fields = new List<String>();
//         for (Schema.FieldSetMember m : fs.getFields()) {
//             fields.add(m.getFieldPath());
//         }

//         SObject rec = Database.query(
//             'SELECT Id,' + String.join(fields, ',') +
//             ' FROM INSA__Application__c WHERE Id = :recordId'
//         );

//         List<Map<String,Object>> out = new List<Map<String,Object>>();

//         // 
//         for (Schema.FieldSetMember m : fs.getFields()) {

//     Schema.DescribeFieldResult dfr =
//         INSA__Application__c.SObjectType
//         .getDescribe()
//         .fields.getMap()
//         .get(m.getFieldPath())
//         .getDescribe();

//     out.add(new Map<String,Object>{
//         'apiName'  => m.getFieldPath(),
//         'label'    => m.getLabel(),
//         'helpText' => dfr.getInlineHelpText(),
//         'value'    => rec.get(m.getFieldPath())
//     });
// }


//         return out;
//     }
}