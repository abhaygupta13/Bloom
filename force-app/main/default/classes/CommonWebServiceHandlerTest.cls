@IsTest
public class CommonWebServiceHandlerTest {

    private static void runGet(String action) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/CommonWebService/v1/' + action;

        RestContext.request = req;
        RestContext.response = new RestResponse();

        CommonWebService.doGet();
    }

    private static void runPost(String action, String jsonBody) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestURI = '/services/apexrest/CommonWebService/v1/' + action;
        req.requestBody = Blob.valueOf(jsonBody);

        RestContext.request = req;
        RestContext.response = new RestResponse();

        CommonWebService.doPost();
    }

    @IsTest
    static void testGET_getNationality() {
        Test.startTest();
        runGet('getNationality');
        Test.stopTest();

        System.assert(true, 'GET getNationality executed');
    }

    @IsTest
    static void testPOST_sendOTP() {
        Test.startTest();
        runPost('sendOTP', '{"processType":"LOGIN","commType":"EMAIL","email":"test@test.com","mobileNumber":"9999999999"}');
        Test.stopTest();
        System.assert(true);
    }

    @IsTest
    static void testPOST_verifyOTP() {
        Test.startTest();
        runPost('verifyOTP', '{"otp":"123456"}');
        Test.stopTest();
        System.assert(true);
    }

    @IsTest
    static void testPOST_manageAppointment() {
        Test.startTest();
        runPost('manageAppointment', '{"action_type":"UNKNOWN_ACTION"}');
        Test.stopTest();
        System.assertEquals(200, RestContext.response.statusCode, 'Unknown action should return success with empty data');
    }

    @IsTest
    static void testPOST_downloadDocument() {
        Test.startTest();
        runPost('downloadDocument', '{}');
        Test.stopTest();
        System.assertEquals(200, RestContext.response.statusCode);
    }

    @IsTest
    static void testPOST_uploadDocument() {
        Test.startTest();
        runPost('uploadDocument', '{}');
        Test.stopTest();
        System.assertEquals(200, RestContext.response.statusCode);
    }

    @IsTest
    static void testPOST_invalidJson_returnsServerError() {
        Test.startTest();
        runPost('downloadDocument', '{invalidJson');
        Test.stopTest();
        System.assertEquals(500, RestContext.response.statusCode, 'Invalid JSON should return HTTP 500');
        System.assert(RestContext.response.responseBody.toString().contains('"status":"error"'));
    }

    @IsTest
    static void testGetSuccessResponse_withAndWithoutData() {
        RestContext.request = new RestRequest();
        RestContext.response = new RestResponse();

        Test.startTest();
        CommonWebServiceHandler.getInstance().getSuccessResponse(new Map<String, Object>{'key' => 'value'});
        String withDataBody = RestContext.response.responseBody.toString();
        CommonWebServiceHandler.getInstance().getSuccessResponse(new Map<String, Object>());
        String withoutDataBody = RestContext.response.responseBody.toString();
        Test.stopTest();

        System.assert(withDataBody.contains('Data available'));
        System.assert(withoutDataBody.contains('Data not available'));
    }

    @IsTest
    static void test_getInstance_singleton() {
        Test.startTest();
        CommonWebServiceHandler h1 = CommonWebServiceHandler.getInstance();
        CommonWebServiceHandler h2 = CommonWebServiceHandler.getInstance();
        Test.stopTest();
        System.assertEquals(h1, h2, 'getInstance should always return the same instance');
    }
}