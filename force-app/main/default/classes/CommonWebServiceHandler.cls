/***
Class       : CommonWebServiceHandler
Author      : Aman Bharti
Description :
TestClass   : CommonWebServiceHandlerTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version              Date                Details
1.          V1.0              15/09/26           Initial Version
****************************************************************************************************************/
public class CommonWebServiceHandler {
    
    private static CommonWebServiceHandler instance;
    
    private CommonWebServiceHandler() {
        
    }
    
    public static CommonWebServiceHandler getInstance() {
        if(instance == null) {
            instance = new CommonWebServiceHandler();
        }
        return instance;
    }
   
    
    public void generateOTP(Map<String, Object> data) {
        Map<String, Object> response = new Map<String, Object>();
        String processType = (String)data.get('processType');
        String commType = (String)data.get('commType');
        String mobileNumber = (String)data.get('mobileNumber');
        String email = (String)data.get('email');
        String parentId = (String)data.get('parentId');
        response = CommonWebServiceHelper.getInstance().sendOTP(processType, email, mobileNumber, commType, parentId);
        String message = 'OTP was sent successfully!';
        getSuccessResponse(response, message);
    }
    
    public void verifyOTP(Map<String, Object> data) {
        Map<String, Object> response = new Map<String, Object>();
        String transactionId = (String)data.get('transactionId');
        String parentId = (String)data.get('parentId');
        String otp = (String)data.get('otp');
        response = CommonWebServiceHelper.getInstance().verifyOTP(parentId, otp, transactionId);
        String message = 'OTP verified successfully!';
        if(response != NULL && !response.isEmpty()){
            message = (Boolean)response.get('isValid') ? 'OTP verified successfully!' : 'OTP verified unsuccessfully!';
        }
        getSuccessResponse(response, message);
    }
    
    public void manageAppointment(Map<String, Object> data) {
        Map<String, Object> response = new Map<String, Object>();
        String customerId = (String)data.get('customer_id');
        String actionType = (String)data.get('action_type');
        String reason = (String)data.get('reason');
        String appointmentSlotId = (String)data.get('appointment_slot_id');
        String eventId = (String)data.get('event_id');
        String mode = (String)data.get('mode');
        
        response = CommonWebServiceHelper.getInstance().manageAppointment(customerId, appointmentSlotId, actionType, reason, eventId, mode);
        String message = '';
        getSuccessResponse(response, message);
    }
    
    public void downloadDocument(Map<String, Object> data) {
        Map<String, Object> response = new Map<String, Object>();
        String docType = (String)data.get('doc_type');
        Id parentId = (Id)data.get('parent_id');
        Id customerId = (Id)data.get('customer_id');
        Boolean sendAsEmail = (Boolean)data.get('send_as_email');
        response = CommonWebServiceHelper.getInstance().downloadDocument(docType, parentId, customerId, sendAsEmail);
        String message = '';
        getSuccessResponse(response, message);
    }
    
    public void uploadDocument(Map<String, Object> data) {
        Map<String, Object> response = new Map<String, Object>();
        String docType = (String)data.get('doc_type');
        Id parentId = (Id)data.get('parent_id');
        Id customerId = (Id)data.get('customer_id');
        Boolean sendAsEmail = (Boolean)data.get('send_as_email');
        response = CommonWebServiceHelper.getInstance().uploadDocument(docType, parentId, customerId);
        String message = '';
        getSuccessResponse(response, message);
    }
    
    
    public void getSuccessResponse(Map<String, Object> response) {
        Map<String, Object> result = new Map<String, Object>();
        RestResponse res = RestContext.response;
        res.statusCode = 200; // HTTP 200 OK
        res.headers.put('Content-Type', 'application/json');
        result.put('data', response);
        if(response != NULL && !response.isEmpty()){
            result.put('message', 'Data available');
        }else{
            result.put('message', 'Data not available');
        }
        result.put('status', 'success');
        res.responseBody = Blob.valueOf(JSON.serialize(result));
    }
    
    public void getSuccessResponse(Map<String, Object> response, string message) {
        Map<String, Object> result = new Map<String, Object>();
        RestResponse res = RestContext.response;
        res.statusCode = 200; // HTTP 200 OK
        res.headers.put('Content-Type', 'application/json');
        result.put('data', response);
        result.put('message', message);
        result.put('status', 'success');
        res.responseBody = Blob.valueOf(JSON.serialize(result));
    }
    
    public void getServerErrorResponse(Map<String, Object> response) {
        RestResponse res = RestContext.response;
        Map<String, Object> result = new Map<String, Object>();
        res.statusCode = 500;
        res.headers.put('Content-Type', 'application/json');
        result.put('message', response);
        result.put('status', 'error');
        res.responseBody = Blob.valueOf(JSON.serialize(result));
    }
}