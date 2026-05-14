public without sharing class ContractorAllRiskEmailService {
public class Request {
    @InvocableVariable(required=true)
    public Id proposalId;
}

public class Response {
    @InvocableVariable
    public String htmlTable;
}
    @InvocableMethod(label='Build Question Answer Table')
    public static List<Response> buildQuestionAnswerTable(List<Request> requests) {

        List<Response> responses = new List<Response>();

        if (requests == null || requests.isEmpty()) {
            return responses;
        }

        // Collect Proposal Ids
        Set<Id> proposalIds = new Set<Id>();
        for (Request req : requests) {
            if (req.proposalId != null) {
                proposalIds.add(req.proposalId);
            }
        }

        if (proposalIds.isEmpty()) {
            return responses;
        }

        // Query Proposals
        Map<Id, INSA__Proposal__c> proposalMap = new Map<Id, INSA__Proposal__c>(
            [SELECT Carrier_Name__c, INSA__Product_Type__c
             FROM INSA__Proposal__c
             WHERE Id IN :proposalIds]
        );

        for (Request req : requests) {

            Response res = new Response();

            if (!proposalMap.containsKey(req.proposalId)) {
                res.htmlTable = '';
                responses.add(res);
                continue;
            }

            INSA__Proposal__c proposal = proposalMap.get(req.proposalId);
            String carrier = proposal.Carrier_Name__c;
            String lob = proposal.INSA__Product_Type__c;

            // Query Questions
            List<LOB_Questions__c> questions = [
                SELECT Id,
                       Question_Label__c,
                       Question_Sequence__c
                FROM LOB_Questions__c
                WHERE Active__c = true
                AND Proposal_Only__c = true
                AND Carrier__c = :carrier
                AND LOB__c = :lob
                ORDER BY Question_Sequence__c
            ];

            // Query Responses
            Map<Id, String> answerMap = new Map<Id, String>();

            for (Submission_Response__c resp : [
                SELECT LOB_Question__c, Answer__c
                FROM Submission_Response__c
                WHERE Proposal__c = :req.proposalId
            ]) {
                answerMap.put(resp.LOB_Question__c, resp.Answer__c);
            }

            // Build HTML
            String html = '';
            html += '<table border="1" cellpadding="6" cellspacing="0" style="border-collapse: collapse; width:100%;">';
            html += '<tr style="background-color:#f3f3f3;">';
            html += '<th align="left">Question</th>';
            html += '<th align="left">Answer</th>';
            html += '</tr>';

            for (LOB_Questions__c q : questions) {

                String answer = answerMap.containsKey(q.Id)
                    ? answerMap.get(q.Id)
                    : 'Not Provided';

                html += '<tr>';
                html += '<td>' + escapeHtml(q.Question_Label__c) + '</td>';
                html += '<td>' + escapeHtml(answer) + '</td>';
                html += '</tr>';
            }

            html += '</table>';

            res.htmlTable = html;
            responses.add(res);
        }

        return responses;
    }

    private static String escapeHtml(String input) {
        if (input == null) return '';

        String output = input;
        output = output.replace('&', '&amp;');
        output = output.replace('<', '&lt;');
        output = output.replace('>', '&gt;');
        output = output.replace('"', '&quot;');
        output = output.replace('\'', '&#39;');

        return output;
    }
}