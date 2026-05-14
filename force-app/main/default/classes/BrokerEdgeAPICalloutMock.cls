@IsTest
global class BrokerEdgeAPICalloutMock implements HttpCalloutMock {

    global HTTPResponse respond(HTTPRequest req) {

        HttpResponse res = new HttpResponse();
        res.setStatusCode(200);
        res.setHeader('Content-Type', 'application/json');
        res.setBody(
            '{"ResponseCode":200,"ClientId":"123456","ResponseMessage":"Success"}'
        );
        return res;
    }
}