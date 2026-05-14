@RestResource(urlMapping='/termsresponse')
global without sharing class TermsAndConditionService {

    @HttpGet
    global static void TermsAndCondtionAccptanceService() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        String encodedId = req.params.get('ref');
        String action = req.params.get('action');

        // Set response type to HTML
        res.addHeader('Content-Type', 'text/html; charset=utf-8');

        // 1. Basic Validation
        if(String.isBlank(encodedId) || String.isBlank(action)){
            res.responseBody = Blob.valueOf(renderPage('Error', 'Invalid request. Please check the link in your email.', '#c23934'));
            return;
        }

        // 2. Query Record
        List<INSA__Proposal__c> proposals = [
            SELECT Id, Terms_Response_Status__c 
            FROM INSA__Proposal__c 
            WHERE Encoded_Id__c = :encodedId 
            LIMIT 1
        ];

        if(proposals.isEmpty()){
            res.responseBody = Blob.valueOf(renderPage('Link Expired', 'We could not find a record matching this link.', '#c23934'));
            return;
        }

        INSA__Proposal__c proposal = proposals[0];

        // 3. Prevent Duplicate Updates
        if(proposal.Terms_Response_Status__c != 'Pending'){
            res.responseBody = Blob.valueOf(renderPage('Already Recorded', 'Your response has already been submitted previously.', '#ff9d00'));
            return;
        }

        // 4. Process Action
        String finalMessage = '';
        if(action.equalsIgnoreCase('accept')){
            proposal.Terms_Response_Status__c = 'Accepted';
            finalMessage = 'Thank you! You have successfully accepted the Terms and Conditions.';
        } 
        else if(action.equalsIgnoreCase('reject')){
            proposal.Terms_Response_Status__c = 'Rejected';
            finalMessage = 'You have declined the Terms and Conditions. Our team will follow up shortly.';
        } 
        else {
            res.responseBody = Blob.valueOf(renderPage('Error', 'The action requested is not recognized.', '#c23934'));
            return;
        }

        try {
            update proposal;
            res.responseBody = Blob.valueOf(renderPage('Success', finalMessage, '#2e844a'));
        } catch (Exception e) {
            res.responseBody = Blob.valueOf(renderPage('System Error', 'Something went wrong. Please try again later.', '#c23934'));
        }
    }

    /**
     * Generates a clean, responsive HTML Landing Page
     */
    private static String renderPage(String title, String message, String themeColor) {
        return '<html>' +
               '<head>' +
               '<meta name="viewport" content="width=device-width, initial-scale=1">' +
               '<style>' +
               '  body { font-family: "Segoe UI", Roboto, Helvetica, Arial, sans-serif; background-color: #f3f2f2; margin: 0; display: flex; align-items: center; justify-content: center; height: 100vh; }' +
               '  .container { background: #fff; padding: 40px; border-radius: 8px; box-shadow: 0 15px 30px rgba(0,0,0,0.1); text-align: center; max-width: 400px; width: 90%; border-top: 6px solid ' + themeColor + '; }' +
               '  h1 { color: #16325c; font-size: 24px; margin-top: 0; }' +
               '  p { color: #3e3e3c; font-size: 16px; line-height: 1.5; margin-bottom: 25px; }' +
               '  .footer { font-size: 12px; color: #706e6b; margin-top: 20px; border-top: 1px solid #d8dde6; padding-top: 15px; }' +
               '</style>' +
               '</head>' +
               '<body>' +
               '  <div class="container">' +
               '    <h1>' + title + '</h1>' +
               '    <p>' + message + '</p>' +
               '    <div class="footer">Confidential &copy; ' + System.today().year() + '</div>' +
               '  </div>' +
               '</body>' +
               '</html>';
    }
}