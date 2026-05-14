public with sharing class BrokerEdgeAPICalloutService {

    public class BE_ResponseWrapper {
        public Integer ResponseCode;
        public String ResponseMessage;
        public String ClientId;
    }

    public static BE_ResponseWrapper sendToBrokerEdge(String jsonBody) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:BrokerEdge_API'+'AddNewClient');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(jsonBody);

        Http http = new Http();

        try {
        HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200 && String.isNotBlank(res.getBody())) {
        return (BE_ResponseWrapper)
            JSON.deserialize(res.getBody(), BE_ResponseWrapper.class);
            } else {
                System.debug('BrokerEdge HTTP error: ' + res.getStatus());
                return null;
            }
        } catch (Exception e) {
            System.debug('BrokerEdge callout exception: ' + e.getMessage());
            return null;
        }
    }
}