public with sharing class BrokerEdgeProposalCalloutService {

    public class BE_ResponseWrapper {
        public Integer ResponseCode;
        public String  ResponseMessage;
        public String  QuoteNo;
    }

    public static BE_ResponseWrapper sendToBrokerEdge(String jsonBody) {

        String apiName = '/PolicyNewPolicy';

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:BrokerEdge_API' + apiName);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(jsonBody);

        Http http    = new Http();
        BE_ResponseWrapper wrapper = new BE_ResponseWrapper();

        try {
            HttpResponse res = http.send(req);

            //  Attempt to parse the response if a body exists
            if (String.isNotBlank(res.getBody())) {
                wrapper = (BE_ResponseWrapper)
                    JSON.deserialize(res.getBody(), BE_ResponseWrapper.class);
            }

            if (wrapper.ResponseCode == 200) {
                String msg = String.isNotBlank(wrapper.ResponseMessage)
                             ? wrapper.ResponseMessage
                             : 'BrokerEdge data synced.';

                System.debug('BrokerEdge ResponseCode    : ' + wrapper.ResponseCode);
                System.debug('BrokerEdge ResponseMessage : ' + wrapper.ResponseMessage);
                System.debug('BrokerEdge QuoteNo         : ' + wrapper.QuoteNo);

                //ColinaUtilityClass.showToast('Success', 'Record successfully synced with BrokerEdge.', 'success');

            } else {
                String errorMsg = String.isNotBlank(wrapper.ResponseMessage)
                                  ? wrapper.ResponseMessage
                                  : 'API Error: ' + res.getStatus();

                System.debug('BrokerEdge HTTP error: ' + res.getStatusCode() + ' - ' + res.getStatus());

                ColinaUtilityClass.showToast('BrokerEdge Data Sync Error', errorMsg, 'error');
            }

        } catch (Exception e) {
            wrapper.ResponseCode    = 500;
            wrapper.ResponseMessage = e.getMessage();

            String errorMsg = 'The Brokerage service is currently unavailable. Please try again later or contact System Administrator if the issue continues.';

            System.debug('BrokerEdge callout exception: ' + e.getMessage());

            ColinaUtilityClass.showToast('Callout Exception', errorMsg, 'error');
        }

        return wrapper;
    }
}