/*****************************************************************************************
Class       : BAPPLoginHandler
Author      : Akshay Khairnar
Description : BAPPLoginHandler
Created Date: 19/5/2026
******************************************************************************************
* Version       Author           Date             Comment                                                                       
* 1.0           Akshay                            Initial draft 
* 1.1           Swapnil Patil    19/5/2026        UAE Pass authentication profile retrieval
*****************************************************************************************/
public inherited sharing class BAPPLoginHandler {

    // ===== Static Constants =====
    private static final String KEY_USER_TOKEN = 'userToken';
    private static final String KEY_UAE_PASS_UUID = 'uaePassUuid';
    private static final String KEY_EMAIL = 'email';
    private static final String KEY_MOBILE = 'mobile';
    private static final String KEY_EMIRATES_ID = 'emiratesId';
    private static final String KEY_REQUEST = 'request';
    private static final String KEY_STATUS = 'status';
    private static final String KEY_MESSAGE = 'message';
    private static final String KEY_CONTACT_DETAILS = 'contactDetails';
    private static final String KEY_ERRORS = 'errors';
    private static final String KEY_FIELD = 'field';

    private static final String STATUS_SUCCESS = 'success';
    private static final String STATUS_ERROR = 'error';
    private static final String STATUS_VALIDATION_ERROR = 'validation_error';
    private static final String STATUS_APPROVED = 'Approved';

    private static final String HEADER_CONTENT_TYPE = 'Content-Type';
    private static final String CONTENT_TYPE_JSON = 'application/json;charset=UTF-8';

    private static final Integer STATUS_CODE_200 = 200;
    private static final Integer STATUS_CODE_400 = 400;
    private static final Integer STATUS_CODE_500 = 500;

    private static final String MSG_UUID_MISMATCH = 'Emirates Id details mismatch.';
    private static final String MSG_NO_USER_FOR_UUID = 'No user found for the provided UUID and user details.';
    private static final String MSG_TOKEN_OR_UUID_REQUIRED = 'userToken or UUID is required.';

    // Description - Handles profile retrieval and authentication via userToken or UAE Pass UUID
    public static void handleGetProfile(String requestBody) {
        try {
            Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(requestBody);

            String userToken = (String) requestMap.get(KEY_USER_TOKEN);
            String uuid = (String) requestMap.get(KEY_UAE_PASS_UUID);
            String email = (String) requestMap.get(KEY_EMAIL);
            String mobile = (String) requestMap.get(KEY_MOBILE);
            String emiratesId = (String) requestMap.get(KEY_EMIRATES_ID);

            CustomUserService userService = CustomUserService.getInstance();
            User__c user;

            // Existing login with token
            if (!String.isBlank(userToken)) {
                user = userService.getUserByAzureToken(userToken);

            } else if (!String.isBlank(uuid)) {
                // Step 1 : Check UUID already mapped
                List<User__c> uuidUsers = userService.getUserByUUID(uuid);

                if (!uuidUsers.isEmpty()) {
                    user = uuidUsers[0];

                    // Validate details with same user
                    if (user.Contact__r == null || user.Contact__r.Emirates_Id__c != emiratesId) { //|| user.Contact__r.Email != email || user.Contact__r.MobilePhone != mobile 
                        sendErrorResponse(MSG_UUID_MISMATCH);
                        return;
                    }

                } else {
                    // Step 2 : UUID not mapped, find user using details
                    List<User__c> matchedUsers = userService.getUserByDetails(email, mobile, emiratesId);
                    if (matchedUsers.isEmpty()) {
                        sendErrorResponse(MSG_NO_USER_FOR_UUID);
                        return;
                    }

                    user = matchedUsers[0];

                    // Tag UUID
                    user.UUID__c = uuid;
                    userService.updateUser(user);
                }

            } else {
                sendValidationError(KEY_REQUEST, MSG_TOKEN_OR_UUID_REQUIRED);
                return;
            }

            if (user == null) {
                sendErrorResponse(Label.BAPP_NoUserFound);
                return;
            }

            Boolean isInactive = !user.Is_Azure_Active__c;
            Boolean isBlacklisted = (user.Contact__r != null && user.Contact__r.Blacklisted__c);

            if (isInactive) {
                String errorMessage = Label.BAPP_UserInactive;
                if (isBlacklisted) {
                    errorMessage += ' ' + Label.BAPP_UserTerminated;
                }
                sendErrorResponse(errorMessage);
                return;
            }

            Contact contact = user.Contact__r;

            Map<String, Object> contactDetails = new Map<String, Object>{
                'Name' => user.Name,
                'AccountId' => user.Contact__r.AccountId,
                'ContactId' => user.Contact__c,
                'Email' => user.Contact__r.Email,
                'BrokerRole' => (contact != null) ? contact.BrokerContactRole__c : null,
                'IsSuspended' => (contact != null) ? contact.IsSuspended__c : null,
                'SuspensionStartDate' => (contact != null) ? contact.SuspensionStartDate__c : null,
                'SuspensionEndDate' => (contact != null) ? contact.SuspensionEndDate__c : null,
                'TypeofEstablishment' => (contact != null && contact.Account != null) ? contact.Account.TypeofEstablishment__c : null,
                'Country' => (contact != null && contact.Account != null) ? contact.Account.ShippingCountry : null,
                'restrictAccess' => (contact != null && contact.TerminationApprovalStatus__c == STATUS_APPROVED)
            };

            Map<String, Object> response = new Map<String, Object>{
                KEY_STATUS => STATUS_SUCCESS,
                KEY_MESSAGE => Label.BAPP_ProfileFetchedSuccess,
                KEY_CONTACT_DETAILS => contactDetails
            };

            sendSuccessResponse(response);

        } catch (Exception ex) {
            System.debug(LoggingLevel.ERROR, '[BAPPLoginHandler.handleGetProfile] Error: ' + ex.getMessage() + '\n' + ex.getStackTraceString());
            sendServerError(ex.getMessage());
        }
    }

    // --- Response Helpers ---

    // Description - Sets HTTP 200 success response payload
    private static void sendSuccessResponse(Map<String, Object> response) {
        ensureRestResponse();
        RestContext.response.statusCode = STATUS_CODE_200;
        RestContext.response.addHeader(HEADER_CONTENT_TYPE, CONTENT_TYPE_JSON);
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(response));
    }

    // Description - Sets HTTP 400 validation error response payload
    private static void sendValidationError(String field, String message) {
        ensureRestResponse();
        Map<String, Object> error = new Map<String, Object>{
            KEY_STATUS => STATUS_VALIDATION_ERROR,
            KEY_MESSAGE => Label.BAPP_ValidationFailed,
            KEY_ERRORS => new List<Object>{
                new Map<String, String>{ KEY_FIELD => field, KEY_MESSAGE => message }
            }
        };
        RestContext.response.statusCode = STATUS_CODE_400;
        RestContext.response.addHeader(HEADER_CONTENT_TYPE, CONTENT_TYPE_JSON);
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(error));
    }

    // Description - Sets HTTP 400 generic error response payload
    private static void sendErrorResponse(String message) {
        ensureRestResponse();
        Map<String, Object> error = new Map<String, Object>{
            KEY_STATUS => STATUS_ERROR,
            KEY_MESSAGE => message
        };
        RestContext.response.statusCode = STATUS_CODE_400;
        RestContext.response.addHeader(HEADER_CONTENT_TYPE, CONTENT_TYPE_JSON);
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(error));
    }

    // Description - Sets HTTP 500 server error response payload
    private static void sendServerError(String message) {
        ensureRestResponse();
        Map<String, Object> error = new Map<String, Object>{
            KEY_STATUS => STATUS_ERROR,
            KEY_MESSAGE => Label.BAPP_ServerErrorPrefix + message
        };
        RestContext.response.statusCode = STATUS_CODE_500;
        RestContext.response.addHeader(HEADER_CONTENT_TYPE, CONTENT_TYPE_JSON);
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(error));
    }

    // Description - Ensures RestContext.response is initialized to avoid NullPointerException in unit tests
    private static void ensureRestResponse() {
        if (RestContext.response == null) {
            RestContext.response = new RestResponse();
        }
    }
}