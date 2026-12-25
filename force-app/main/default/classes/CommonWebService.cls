/***
Class       : CommonWebService
Author      : Aman Bharti
Description : 
TestClass   : CommonWebServiceTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version              Date                Details
1.          V1.0              15/09/26           Initial Version 
****************************************************************************************************************/
@RestResource(urlMapping='/CommonWebService/v1/*') 
global class CommonWebService { 
    
    @HttpGet
    global static void doGet(){
        RestRequest req = RestContext.request;
        String requestBodyString;
        switch on req.requestURI.substringAfterLast('/'){
            when 'getNationality'{
                BCAPP_WebServiceHelper.getNationality();
            }
        }
    }
    
    @HttpPost
    global static void doPost(){
        Map<String, Object> returnValue = new Map<String,Object>();
        Savepoint sp;
        try{
            RestRequest req = RestContext.request;
            
            String requestBodyString;
            BCAPP_WrapperUtility.Response response;
            if(RestContext.request.requestBody!=null){
                // Get the request body as a Blob
                Blob requestBodyBlob = RestContext.request.requestBody;
                
                // Convert Blob to String
                requestBodyString = requestBodyBlob.toString();
            }
            CommonWebServiceHandler objCommonWebServiceHandler = CommonWebServiceHandler.getInstance();
            switch on req.requestURI.substringAfterLast('/'){
                
                when 'sendOTP' {
                    objCommonWebServiceHandler.generateOTP((Map<String, Object>)JSON.deserializeUntyped(requestBodyString));
                }
                when 'verifyOTP' {
                    objCommonWebServiceHandler.verifyOTP((Map<String, Object>)JSON.deserializeUntyped(requestBodyString));
                }
                
                when 'manageAppointment'{
                    objCommonWebServiceHandler.manageAppointment((Map<String, Object>)JSON.deserializeUntyped(requestBodyString));
                }
                
                when 'downloadDocument'{
                    objCommonWebServiceHandler.downloadDocument((Map<String, Object>)JSON.deserializeUntyped(requestBodyString));
                }
                
                when 'uploadDocument'{
                    objCommonWebServiceHandler.uploadDocument((Map<String, Object>)JSON.deserializeUntyped(requestBodyString));
                }
            }
        }catch(Exception e){
            returnValue.put('status', 'error');
            returnValue.put('message', e.getMessage());
            if(sp != NULL){
                Database.rollback(sp);
            }
            CommonWebServiceHandler.getInstance().getServerErrorResponse(returnValue);
        }
    }
}