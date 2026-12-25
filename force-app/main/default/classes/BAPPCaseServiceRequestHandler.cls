/*
* @Author      : Rushikesh Jadhav
* @CreatedDate : 20th AUG 2026
* @Description : Handler for BAPP Case Service Requests (Submit Case, Get Case Details, Documents)
 02Nov2026 Mayank - DocumentService duplicate methods merged: calls to getExistingDocumentsByCaseId commented and replaced with getDocumentsByRecordIds.
*/
/*****************************************************************************************************
* Version   Author              Date           Comment
* 1.0       Rushikesh Jadhav    20AUG2026      Initial draft for BAPP Service Request handling
*****************************************************************************************************/
public with sharing class BAPPCaseServiceRequestHandler {
    
    // ===== Constants =====
    private static final String CONTENT_TYPE_JSON = 'application/json;charset=UTF-8';
    private static final String STATUS_SUCCESS = 'success';
    private static final String STATUS_ERROR = 'error';
 	private static final String ORIGIN_PORTAL = 'Portal';
    private static final String SUBCATEGORY_OTHER_SR = 'Other Service Request';
    private static final String SUBCATEGORY_OTHER = 'Other';
    private static final String SUBCATEGORY_BROKER_AGENT_DETAILS_UPDATE = 'Broker Agent Details Update';
    private static final String SUBCATEGORY_BROKER_AGENCY_DETAILS_UPDATE = 'Broker Agency Details Update';
    private static final String SUBCATEGORY_DELAYED_COMMISSION_PAYMENT = 'Delayed Commission Payment';
    private static final String SUBCATEGORY_INCORRECT_COMMISSION_AMOUNT = 'Incorrect Commission Amount';
    private static final String APPROVAL_STATUS_PENDING = 'Pending';
    private static final String TYPE_VAT_DETAILS_UPDATE = 'VAT Details Update';
    private static final String REJECTED = 'Rejected';
    private static final String SERVICE_REQUEST_REJECTED = 'Service Request Rejected';
    private static final String SUBCATEGORY_OPEN_HOUSE_REQUEST = 'Open House Request';
    private static final String STEP_1 = '1';
    private static final String SUBSTATUS_RFI = 'RFI';
    private static final String SUBSTATUS_RFI_RESOLVED = 'RFI Resolved';
    private static final String SERVICE_REQUEST = 'Service Request';
    
    // ===== Request DTOs =====
    public class CaseRequest {
        public Id accountId;
        public Id contactId;
        public String caseDescription;
        public String category;
        public String subCategory;
        public String origin;
        public String caseStatus;
        public String brokerInvoiceNumber;
    }
    
    public class CaseGetRequest {
        public Id accountId;
        public Id contactId;
    }
    
    // ===== Response DTOs =====
    public class CaseResponse {
        public String caseStatus;
        public String caseId;
        public String caseNumber;
        public String message;
        public String status;
    }
    
    public class CaseGetResponse {
        public Id accountId;
        public String accountName;
        public Id contactId;
        public Id caseId;
        public String contactName;
        public String description;
        public String caseStatus;
        public String approvalStatus;
        public String approvalComments;
        public String rejectionComments;
        public String category;
        public String subcategory;
        public String caseNumber;
        public String createdOnDate;
        public String typeOfEstablishment;
        public Map<String, Object> agentDetails;
        public Map<String, Object> agencyDetails;
        public Map<String, Object> other;
        public Map<String, Object> openHouseDetails;
        public List<RFIDetails> rfiDetails;
    }
    
    public class RFIDetails {
        public Boolean isRFI;
        public Date rfiRaisedOn;
        public String rfiRaisedBy;
        public String comments;
    }
    
    public class DocumentResponse {
        public Id parentId;
        public Id parentDocId;
        public String fileType;
        public String fileSizeMB;
        public String fileName;
        public String documentName;
        public Id contentVersionId;
        public Id contentDocumentId;
    }
    
    public class AccountContactWrapper {
        public Account accountRec { get; set; }
        public Contact contactRec { get; set; }
    }
    
    // ===== Public REST Methods =====
    public static void getServiceRequests() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        setJsonHeader();
        
        try {
            CaseGetRequest input = (CaseGetRequest) parseBody(req.requestBody, CaseGetRequest.class);
            AccountContactWrapper wrapper = validateAccountAndContact(input != null ? String.valueOf(input.accountId) : null, input != null ? String.valueOf(input.contactId) : null);
            if (wrapper == null) return;
            
            Account acc = wrapper.accountRec;
            Contact contact = wrapper.contactRec;
            List<Case> cases = CaseService.getInstance().getCasesByContactId(input.contactId);
            if (cases == null || cases.isEmpty()) {
                sendResponse(200, new Map<String,Object>{
                    'status'  => STATUS_SUCCESS,
                        'message' => Label.BAPP_NoServiceRequestsFound,
                        'cases'   => null
                        });
                return;
            }
            
            // Collect related contact IDs
            Set<Id> contactIdsToUpdate = new Set<Id>();
            for (Case c : cases) {
                if (String.isNotBlank(c.Broker_Agent__c)) {
                    contactIdsToUpdate.add(Id.valueOf(c.Broker_Agent__c));
                }
            }
            
            Map<Id, Contact> contactToUpdateMap = new Map<Id, Contact>();
            if (!contactIdsToUpdate.isEmpty()) {
                contactToUpdateMap = ContactService.getInstance().getContactsByIds(contactIdsToUpdate);
            }
            
            // Collect related documents
            Set<Id> caseIds = new Map<Id, Case>(cases).keySet();
            Map<Id, List<DocumentResponse>> docMap = new Map<Id, List<DocumentResponse>>();
            
            if (!caseIds.isEmpty()) {
                // Commented by Mayank 02Nov2026: replaced with the merged DocumentService method below.
                // List<Document__c> docs = DocumentService.getInstance().getExistingDocumentsByCaseId(caseIds);
                List<Document__c> docs = DocumentService.getInstance().getDocumentsByParentIds(caseIds, Case.SObjectType);
                for (Document__c doc : docs) {
                    if (!docMap.containsKey(doc.Case__c)) {
                        docMap.put(doc.Case__c, new List<DocumentResponse>());
                    }
                    DocumentResponse d = new DocumentResponse();
                    d.parentId = doc.Case__c;
                    d.parentDocId = doc.Id;
                    d.fileType = doc.FileType__c;
                    d.fileSizeMB = doc.FileSizeMB__c != null ? String.valueOf(doc.FileSizeMB__c) : null;
                    d.fileName = doc.FileName__c;
                    d.documentName = doc.DocumentType__r != null ? doc.DocumentType__r.Type__c : null;
                    d.contentVersionId = doc.Content_Version_Id__c;
                    d.contentDocumentId = doc.ContentDocumentId__c;
                    docMap.get(doc.Case__c).add(d);
                }
            }
            
            // Build responses
            Map<Id, List<RequiredItem__c>> reqItemMap = RequiredItemService.getInstance().getRequiredItemsByCaseIds(caseIds);
            List<CaseGetResponse> caseResponses = new List<CaseGetResponse>();
            for (Case c : cases) {
                CaseGetResponse responseObj = new CaseGetResponse();
                responseObj.accountId = acc.Id;
                responseObj.accountName = acc.Name;
                responseObj.contactId = contact.Id;
                responseObj.contactName = contact.Name;
                responseObj.description = c.Description;
                if (c.Step__c == STEP_1 && String.isNotBlank(c.SubStatus__c) && (c.SubStatus__c.equalsIgnoreCase(SUBSTATUS_RFI) || c.SubStatus__c.equalsIgnoreCase(SUBSTATUS_RFI_RESOLVED))) {
                    responseObj.caseStatus = c.SubStatus__c;
                } else {
                    responseObj.caseStatus = c.Status;
                }
                responseObj.category = c.ServiceCatalog__r != null ? c.ServiceCatalog__r.Category__c : null;
                responseObj.subcategory = c.ServiceCatalog__r != null ? c.ServiceCatalog__r.SubCategory__c : null;
                if (responseObj.subcategory == 'Other Service Request') {
                    responseObj.subcategory = 'Other';
                }
                if (responseObj.subcategory == SUBCATEGORY_OPEN_HOUSE_REQUEST && c.CancellationReason__c == SERVICE_REQUEST_REJECTED) {
                    responseObj.approvalStatus = REJECTED;
                    responseObj.rejectionComments = c.CancellationRemarks__c;
                } else {
                    responseObj.approvalStatus = c.ApprovalStatus__c;
                    responseObj.rejectionComments = c.RejectionComments__c;
                }
                responseObj.approvalComments = c.ApprovalComments__c;
                responseObj.rfiDetails = buildRfiDetails(c);
                responseObj.caseNumber = c.CaseNumber;
                responseObj.caseId = c.Id;
                responseObj.createdOnDate = c.CreatedDate != null ? String.valueOf(Date.newInstance(c.CreatedDate.year(), c.CreatedDate.month(), c.CreatedDate.day())) : null;
                responseObj.typeOfEstablishment = c.TypeofEstablishment__c;
                
                List<DocumentResponse> relatedDocs = docMap.containsKey(c.Id) ? docMap.get(c.Id) : new List<DocumentResponse>();
                List<RequiredItem__c> relatedReqItems = reqItemMap.containsKey(c.Id) ? reqItemMap.get(c.Id) : new List<RequiredItem__c>();
                String subCat = responseObj.subcategory;
                
                if (subCat == SUBCATEGORY_BROKER_AGENT_DETAILS_UPDATE) {
                    responseObj.agentDetails = buildAgentDetails(c, contact, relatedDocs, contactToUpdateMap);
                } else if (subCat == SUBCATEGORY_BROKER_AGENCY_DETAILS_UPDATE) {
                    responseObj.agencyDetails = buildAgencyDetails(c, acc, relatedDocs);
                } else if (subCat == SUBCATEGORY_DELAYED_COMMISSION_PAYMENT || subCat == SUBCATEGORY_INCORRECT_COMMISSION_AMOUNT || subCat == SUBCATEGORY_OTHER_SR || subCat == SUBCATEGORY_OTHER) {
                    responseObj.other = buildOtherDetails(c, relatedDocs);
                } else if (subCat == 'Open House Request') {
                    responseObj.openHouseDetails = buildOpenHouseDetails(c, relatedDocs, relatedReqItems);
                }
                caseResponses.add(responseObj);
            }
            sendResponse(200, caseResponses);
        } catch (Exception e) {
            returnError('Unexpected error: ' + e.getMessage(), 500);
        }
    }
    
    public static void handleCaseServiceRequest() {
        try {
            CaseRequest input = (CaseRequest) parseBody(RestContext.request.requestBody, CaseRequest.class);
            if (input == null) input = new CaseRequest();
            
            AccountContactWrapper wrapper = validateAccountAndContact(String.valueOf(input.accountId), String.valueOf(input.contactId));
            if (wrapper == null) return;
            
            Account acc = wrapper.accountRec;
            Contact contact = wrapper.contactRec;
            
            if (String.isBlank(input.subCategory)) {
                returnError(Label.BAPP_SubCategoryRequired, 400);
                return;
            }
            if (String.isBlank(input.category)) {
                returnError(Label.BAPP_CategoryRequired, 400);
                return;
            }
            
            String requestedSubCategory = input.subCategory;
            String normalizedSubType = requestedSubCategory.replaceAll('\\s+', '');
            if (requestedSubCategory.equalsIgnoreCase('Incorrect Commission Amount')) {
                normalizedSubType = 'BrokerCommissionIssue';
            } else if (requestedSubCategory.equalsIgnoreCase('Delayed Commission Payment')) {
                normalizedSubType = 'BrokerCommissionIssue';
            } else if (requestedSubCategory.equalsIgnoreCase(SUBCATEGORY_OTHER)) {
                // internally use this label
                requestedSubCategory = 'Other Service Request';
                normalizedSubType = 'BrokerGeneralServiceRequest';
            }
            
            Id caseRecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, normalizedSubType);
            if (caseRecordTypeId == null) {
                returnError(Label.BAPP_InvalidSubCategory, 400);
                return;
            }
            
            ServiceCatalog__c sc = ServiceCatalogService.getInstance().getBySubCategory(normalizedSubType, requestedSubCategory);
            if (sc == null) {
                returnError(Label.BAPP_NoServiceCatalogFound, 400);
                return;
            }
            Id bbmQueueId;
                try {
                    bbmQueueId = QueueService.getInstance().getGroupByDeveloperNameAndType(MetadataService.getInstance().getAppSettingTextValue('BLOOM_BROKER_MANAGEMENT_BBM'), 'Queue').Id;
                } catch (Exception e) {
                    bbmQueueId = null;
                }
            
            Id commissionId;
            if (String.isNotBlank(input.brokerInvoiceNumber)) {
                BrokerCommission__c commission = BrokerCommissionService.getInstance().getByInvoiceNumber(input.brokerInvoiceNumber);
                if (commission == null) {
                    returnError(Label.BAPP_BrokerCommissionNotFound + input.brokerInvoiceNumber, 400);
                    return;
                }
                commissionId = commission.Id;
            }
            
            Case caseRecord = new Case(
                ContactId           = input.contactId,
                AccountId			= input.accountId,
                Description         = input.caseDescription,
                Origin              = ORIGIN_PORTAL,
                Status              = input.caseStatus,
                Type				= input.category,
                RecordTypeId        = caseRecordTypeId,
                ServiceCatalog__c   = sc.Id,
                SubType__c			= requestedSubCategory,
                BrokerCommission__c = commissionId,
                Subject				= requestedSubCategory,
                OwnerId             = bbmQueueId,
                CustomerName__c     = acc.Name,
                CaseType__c = SERVICE_REQUEST,
                ApprovalStatus__c   = 'Not Approved'
            );
            
            List<Case> inserted = CaseService.getInstance().insertCaseWithTrigger(new List<Case>{ caseRecord });
            if (inserted.isEmpty()) {
                returnError(Label.BAPP_CaseNotCreated, 500);
                return;
            }
            
            Case created = CaseService.getInstance().getCaseById(inserted[0].Id);
            if (created == null) {
                returnError(Label.BAPP_CaseNotRetrieved, 500);
                return;
            }
            Case createdCase = CaseService.getInstance().getCaseById(inserted[0].Id);
            
            Case latestCase = CaseService.getInstance().getCaseById(created.Id);
            latestCase.ApprovalStatus__c = APPROVAL_STATUS_PENDING;
            CaseService.getInstance().updateCase(latestCase);

            List<Document__c> relatedDocs = DocumentService.getInstance().getExistingDocuments(new Set<Id>{ created.Id });
            List<Map<String, String>> agentDocs = new List<Map<String, String>>();
            for (Document__c doc : relatedDocs) {
                agentDocs.add(new Map<String, String>{
                    'id'   => doc.Id,
                        'type' => (doc.DocumentType__r != null ? doc.DocumentType__r.Type__c : null)
                        });
            }
            
            Map<String, Object> responseMap = new Map<String, Object>{
                'status'     => STATUS_SUCCESS,
                    'message'    => Label.BAPP_CaseCreatedSuccess,
                    'caseNumber' => created.CaseNumber,
                    'caseId'     => created.Id,
                    'caseStatus' => created.Status,
                    'documents'  => agentDocs.isEmpty() ? null : agentDocs
                        };
                            
            sendResponse(201, responseMap);
            
        } catch (Exception e) {
            returnError('Unexpected error: ' + e.getMessage(), 500);
        }
    }
    
    // ===== Helper Methods =====
    private static Map<String, Object> buildAgentDetails(Case c, Contact contact, List<DocumentResponse> docs, Map<Id, Contact> contactToUpdateMap) {
        Contact contactToUpdate;
        if (String.isNotBlank(c.Broker_Agent__c)) {
            Id cid = Id.valueOf(c.Broker_Agent__c);
            if (contactToUpdateMap != null && contactToUpdateMap.containsKey(cid)){
                contactToUpdate = contactToUpdateMap.get(cid);
            }
        }
        
        Contact targetContact = contactToUpdate != null ? contactToUpdate : contact;
        return new Map<String, Object>{
            	'mobileNumber'        => targetContact != null ? targetContact.PrimaryMobilePhone__c : null,
                'nationalIDExpiryDate'=> c.NationalIDExpiryDate__c,
                'passportExpiryDate'  => c.PassportExpiryDate__c,
                'brnReraExpiryDate'   => c.BRN_RERA_Expiry_Date__c,
                'contactIdToUpdate'   => c.Broker_Agent__c,
                'contactToUpdateName' => contactToUpdate != null ? contactToUpdate.Name : null,
                'roleToUpdate'        => contactToUpdate != null ? contactToUpdate.BrokerContactRole__c : null,
                'countryCode'         => targetContact != null ? targetContact.MobileCountryCode__c : null,
                 'documents'          => docs
			};
	}
    
    private static Map<String, Object> buildAgencyDetails(Case c, Account acc, List<DocumentResponse> docs) {
        Map<String, Object> agencyInformation = new Map<String, Object>{
            'tradeLicenseExpiryDate'      => c.TradeLicenseExpiryDate__c,
			'commercialLicenseExpiryDate' => c.CommercialLicenseExpiryDate__c,
			'vatUndertakingIssueDate'     => c.VATUndertakingIssue_Date__c,
			'taxRegistrationNumber'       => c.TaxRegistrationNumber__c,
			'agencyName'     			  => c.AgencyName__c, //US-912
			'agencyType'                  => c.AgencyType__c //US-912
		};
                    
		if (c.Type == TYPE_VAT_DETAILS_UPDATE && c.IsVATRegistered__c != null) {
			agencyInformation.put('isVATRegistered', c.IsVATRegistered__c);
		}
        
        return new Map<String, Object>{
            		'agencyInformation' => agencyInformation,
                	'addressDetails' => new Map<String, Object>{
                    'addressLine01'      => c.Address1__c,
					'addressLine02'      => c.Address2__c,
					'companyPhoneNumber' => c.PhoneNumber__c,
					'countryCode'        => c.Mobile_Country_Code__c
				},
				'bankDetails' => new Map<String, Object>{
				'bankBranchAddress' => c.BankAddress__c,
				'iban'              => c.IBANNumber__c,
				'swiftCode'         => c.SwiftCode__c,
				'bankName'          => c.BankName__c,
				'accountNumber'     => c.AccountNumber__c
			},
			'documents' => docs
		};
	}
    
    private static Map<String, Object> buildOtherDetails(Case c, List<DocumentResponse> docs) {
        return new Map<String, Object>{
            'commissionId' => c.BrokerCommission__c,
			'documents'    => docs
		};
	}
    
    private static Map<String, Object> buildOpenHouseDetails(Case c, List<DocumentResponse> docs, List<RequiredItem__c> requiredItemRecords) {
        Map<String, Object> openHouseDetails = new Map<String, Object>();
        openHouseDetails.put('caseId', c.Id);
        openHouseDetails.put('caseNumber', c.CaseNumber);
        openHouseDetails.put('eventName', c.EventName__c);
        openHouseDetails.put('eventStartDate', c.EventStartDate__c);
        openHouseDetails.put('eventEndDate', c.EventEndDate__c);
        openHouseDetails.put('requestType', c.EventRequestType__c);
        openHouseDetails.put('eventStartTime', formatTimeForResponse(c.EventStartTime__c));
        openHouseDetails.put('floorBuilding', c.FloorBuilding__c);
        openHouseDetails.put('salesAgentRequired', c.SalesAgentRequired__c);
        openHouseDetails.put('salesManagerName', c.SalesManager__r != null ? c.SalesManager__r.Name : null);
        openHouseDetails.put('salesManagerEmail', c.SalesManager__r != null ? c.SalesManager__r.Email : null);
        
        // Location
        if (c.LatitudeLongitude__Latitude__s != null || c.LatitudeLongitude__Longitude__s != null) {
            openHouseDetails.put('location', new Map<String, Object>{'latitude'  => c.LatitudeLongitude__Latitude__s, 'longitude' => c.LatitudeLongitude__Longitude__s});
        } else {
            openHouseDetails.put('location', null);
        }
        
        // Required Items (Pre-fetched in bulk)
        if (requiredItemRecords == null) {
            requiredItemRecords = new List<RequiredItem__c>();
        }
        
        List<Map<String, Object>> requiredItems = new List<Map<String, Object>>();
        for (RequiredItem__c item : requiredItemRecords) {
            requiredItems.add(
                new Map<String, Object>{
                    	'id'              => item.Id,
                        'itemType'        => item.ItemType__c,
                        'projectName'     => item.ProjectName__c,
                        'projectType'     => item.ProjectType__c,
                        'quantity'        => item.Quantity__c,
                        'additionalNotes'=> item.AdditionalNotes__c
					}
            );
        }
        openHouseDetails.put('requiredItems', requiredItems);
        // Documents
        openHouseDetails.put('documents', docs);
        return openHouseDetails;
    }
    
    private static String formatTimeForResponse(Time t) {
        if (t == null) {
            return null;
        }
        
        Integer hour = t.hour();
        String amPm = hour < 12 ? 'AM' : 'PM';
        
        Integer displayHour = Math.mod(hour, 12);
        if (displayHour == 0) {
            displayHour = 12;
        }
        
        String minute = String.valueOf(t.minute()).leftPad(2, '0');
        return String.valueOf(displayHour) + ':' + minute + ' ' + amPm; 
    }
    
    private static List<RFIDetails> buildRfiDetails(Case fullCase) {
        List<RFIDetails> rfiList = new List<RFIDetails>();
        if (fullCase.CaseComments != null) {
            for (CaseComment caseComment : fullCase.CaseComments) {
                RFIDetails rfi = new RFIDetails();
                rfi.isRFI = true;
                rfi.rfiRaisedOn = Date.newInstance(caseComment.CreatedDate.year(), caseComment.CreatedDate.month(), caseComment.CreatedDate.day());
                rfi.rfiRaisedBy = caseComment.CreatedBy.Name;
                rfi.comments = caseComment.CommentBody;
                rfiList.add(rfi);
            }
        }
        return rfiList;
    }
    
    // ===== Common Utility Methods =====
    private static void setJsonHeader() {
        RestContext.response.addHeader('Content-Type', CONTENT_TYPE_JSON);
    }
    
    private static void sendResponse(Integer statusCode, Object body) {
        RestContext.response.statusCode = statusCode;
        setJsonHeader();
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(body));
    }
    
    private static void returnError(String msg, Integer code) {
        sendResponse(code, new Map<String, Object>{'status'  => STATUS_ERROR, 'message' => msg});
    }
    
    private static AccountContactWrapper validateAccountAndContact(String accountId, String contactId) {
        // Validate required parameters
        if (String.isBlank(accountId) || String.isBlank(contactId)) {
            returnError(Label.BAPP_AccountAndContactRequired, 400);
            return null;
        }
        
        // Keep original existence checks to preserve behavior
        if (!Utility.recordExists(accountId)) {
            returnError(Label.BAPP_InvalidAccountId, 400);
            return null;
        }
        if (!Utility.recordExists(contactId)) {
            returnError(Label.BAPP_InvalidContactId, 400);
            return null;
        }
        
        Account acc = AccountService.getInstance().getAccountById(accountId);
        Contact con = ContactService.getInstance().getContactById(contactId);
        if (con == null || con.AccountId != accountId) {
            returnError(Label.BAPP_InvalidAccountContactRelation, 403);
            return null;
        }
        
        AccountContactWrapper wrapper = new AccountContactWrapper();
        wrapper.accountRec = acc;
        wrapper.contactRec = con;
        return wrapper;
    }
    
    private static Object parseBody(Blob body, Type targetType) {
        String jsonBody = body == null ? null : body.toString();
        return String.isNotBlank(jsonBody) ? JSON.deserialize(jsonBody, targetType) : null;
    }
}