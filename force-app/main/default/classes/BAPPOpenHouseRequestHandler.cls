/*****************************************************************************************
Class       : BAPPOpenHouseRequestHandler 
Author      : Swapnil Patil
Description : REST Web Service Handler class to manage the lifecycle of Open House 
Service Requests, including creation, updates, required items 
synchronization.
test Class  : BAPPOpenHouseRequestHandlerTest
Created Date: 01 AUG 2026
*****************************************************************************************/
public with sharing class BAPPOpenHouseRequestHandler {
    
    // ---------- Constants ----------
    private static final String OPEN_HOUSE_REQUEST_RT = 'OpenHouseRequest';
    private static final String SUBMITTED = 'Submitted';
    private static final String DRAFT = 'Draft';
    private static final String RFI_RESOLVED = 'RFI Resolved';
    private static final String REJECTED = 'Rejected';
    private static final String STATUS_NEW = 'New';
    private static final String STATUS_IN_PROGRESS = 'In Progress';
    private static final String SERVICE_REQUEST = 'Service Request';
    private static final String PORTAL = 'Portal';
    private static final String OPEN_HOUSE_REQUEST_SUBJECT = 'Open House Request';
    private static final String SERVICE_REQUEST_REJECTED = 'Service Request Rejected';
    private static final String STATUS_SUCCESS = 'success';
    private static final String CONTENT_TYPE = 'Content-Type';
    private static final String APPLICATION_JSON = 'application/json';
    private static final String STEP_1 = '1';
    
    // Request Wrapper
    private class OpenHouseRequest {
        public Id accountId;
        public Id contactId;
        public String caseId;
        public String caseStatus;
        public String serviceRequestType;
        public String requestDescription;
        public String category;
        public String subCategory;
        public OpenHouseDetails openHouseDetails;
    }
    
    // Open House Details
    private class OpenHouseDetails {
        public String eventName;
        public Date eventStartDate;
        public Date eventEndDate;
        public String eventStartTime;
        public Location location;
        public String floorBuilding;
        public Boolean salesAgentRequired;
        public List<RequiredItem> requiredItems;
    }
    
    // Location
    private class Location {
        public Decimal latitude;
        public Decimal longitude;
    }
    
    // Required Items
    private class RequiredItem {
        public Id id;
        public String itemType;
        public String projectName;
        public String projectType;
        public String quantity;
        public String additionalNotes;
    }
    
    // Response Wrapper
    private class OpenHouseResponse {
        public String status;
        public String accountName;
        public String contactName;
        public String requestType;
        public String requestDescription;
        public String category;
        public String subCategory;
        public String caseStatus;
        public String caseSubStatus;
        public String approvalStatus;
        public String approvalComments;
        public String rejectionComments;
        public String caseMessage;
        public String salesManagerName;
        public String salesManagerEmail;
        public List<AdditionalSalesManagerResponse> additionalSalesManagers;
        public List<RFIDetails> rfiDetails;
        public MarketingRequestDetails marketingRequestDetails;
    }
    
    private class RFIDetails {
        public Boolean isRFI;
        public Date rfiRaisedOn;
        public String rfiRaisedBy;
        public String comments;
    }
    
    private class AdditionalSalesManagerResponse {
        public String name;
        public String email;
    }
    
    private class MarketingRequestDetails {
        public String caseId;
        public String caseNumber;
        public String eventName;
        public Date eventStartDate;
        public Date eventEndDate;
        public String eventStartTime;
        public Location location;
        public String floorBuilding;
        public Boolean salesAgentRequired;
        public List<RequiredItem> requiredItems;
        public List<DocumentResponse> documents;
    }
    
    private class DocumentResponse {
        public Id parentId;
        public Id parentDocId;
        public String fileType;
        public String fileSizeMB;
        public String fileName;
        public String documentName;
        public Id contentVersionId;
        public Id contentDocumentId;
    }
    private class AccountContactWrapper {
        public Account accountRec { get; set; }
        public Contact contactRec { get; set; }
    }
    
    public static Case createOpenHouseRequest(String jsonBody) {
        try {
            // Deserialize Request
            BAPPOpenHouseRequestHandler.OpenHouseRequest input = (BAPPOpenHouseRequestHandler.OpenHouseRequest) JSON.deserialize(jsonBody, BAPPOpenHouseRequestHandler.OpenHouseRequest.class);
            String requestedSubCategory = input.subCategory;
            
            AccountContactWrapper wrapper = validateAccountAndContact(String.valueOf(input.accountId), String.valueOf(input.contactId));
            Account acc = wrapper.accountRec;
            Contact con = wrapper.contactRec;
            
            // Validate caseStatus
            if (String.isNotBlank(input.caseStatus)) {
                String status = input.caseStatus.trim();
                if (!status.equalsIgnoreCase(DRAFT) && !status.equalsIgnoreCase(SUBMITTED) && !status.equalsIgnoreCase(RFI_RESOLVED)) {
                    returnError('Invalid case status provided.', 400);
                    return null;
                }
            }
            
            Id recordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, OPEN_HOUSE_REQUEST_RT);
            ServiceCatalog__c sc = ServiceCatalogService.getInstance().getBySubCategory(OPEN_HOUSE_REQUEST_RT, requestedSubCategory);
            
            Case cs;
            if (String.isBlank(input.caseId)) {
                cs = new Case();
                cs.RecordTypeId = recordTypeId;
                cs.AccountId = acc.Id;
                cs.ContactId = con.Id;
                cs.Type = input.category;
                cs.SubType__c = input.subCategory;
                cs.Subject = OPEN_HOUSE_REQUEST_SUBJECT;
                cs.EventRequestType__c = input.serviceRequestType;
                cs.Description = input.requestDescription;
                cs.ServiceCatalog__c = sc.Id;
                cs.Status = STATUS_NEW;
                cs.Draft__c = true;
                cs.CaseType__c = SERVICE_REQUEST;
                cs.Origin = PORTAL;
                cs.CustomerName__c = acc.Name;
            } else {
                cs = new Case(Id = input.caseId);
                cs.Draft__c = false;
                if (String.isNotBlank(input.caseStatus)) {
                    if (input.caseStatus.equalsIgnoreCase(SUBMITTED)) {
                        cs.SubStatus__c = STATUS_IN_PROGRESS;
                        cs.Status = STATUS_IN_PROGRESS;
                    } else if (input.caseStatus.equalsIgnoreCase(RFI_RESOLVED)) {
                        cs.SubStatus__c = RFI_RESOLVED;
                    } else if (input.caseStatus.equalsIgnoreCase(DRAFT)) {
                        cs.Draft__c = true;
                    }
                }
            }
            
            // Map common request fields for both insert and update
            cs.EventRequestType__c = input.serviceRequestType;
            cs.Description = input.requestDescription;
            
            List<RequiredItem> requiredItemsForResponse = new List<RequiredItem>();
            if (input.openHouseDetails != null) {
                cs.EventName__c = input.openHouseDetails.eventName;
                cs.EventStartDate__c = input.openHouseDetails.eventStartDate;
                cs.EventEndDate__c = input.openHouseDetails.eventEndDate;
                
                if (!String.isBlank(input.openHouseDetails.eventStartTime)) {
                    cs.EventStartTime__c = getTimeFromString(input.openHouseDetails.eventStartTime);
                }
                
                cs.FloorBuilding__c = input.openHouseDetails.floorBuilding;
                cs.SalesAgentRequired__c = input.openHouseDetails.salesAgentRequired;
                
                if (input.openHouseDetails.location != null) {
                    cs.LatitudeLongitude__Latitude__s = input.openHouseDetails.location.latitude;
                    cs.LatitudeLongitude__Longitude__s = input.openHouseDetails.location.longitude;
                }
            }
            
            if (String.isBlank(input.caseId)) {
                List<Case> insertedCases = CaseService.getInstance().insertCaseWithTrigger(new List<Case>{cs});
                cs = insertedCases[0];
            } else {
                CaseService.getInstance().updateCase(cs);
            }
            
            if (input.openHouseDetails != null && input.openHouseDetails.requiredItems != null) {
                requiredItemsForResponse = syncRequiredItems(cs.Id, input.openHouseDetails.requiredItems);
            }
            
            Case fullCase = CaseService.getInstance().getCaseWithCommentsById(cs.Id);
            
            List<DocumentResponse> documentResponses = new List<DocumentResponse>();
            List<Document__c> docs = DocumentService.getInstance().getDocumentsByParentIds(new Set<Id>{ fullCase.Id }, Case.SObjectType);
            for(Document__c doc : docs){
                DocumentResponse d = new DocumentResponse();
                d.parentId = doc.Case__c;
                d.parentDocId = doc.Id;
                d.fileType = doc.FileType__c;
                d.fileSizeMB = doc.FileSizeMB__c != null ? String.valueOf(doc.FileSizeMB__c) : null;
                d.fileName = doc.FileName__c;
                d.documentName = doc.DocumentType__r != null ? doc.DocumentType__r.Type__c : null;
                d.contentVersionId = doc.Content_Version_Id__c;
                d.contentDocumentId = doc.ContentDocumentId__c;
                documentResponses.add(d);
            }
            
            OpenHouseResponse resp = buildResponse(acc, con, input, fullCase, requiredItemsForResponse, documentResponses);
            RestContext.response.statusCode = 200;
            RestContext.response.addHeader(CONTENT_TYPE, APPLICATION_JSON);
            RestContext.response.responseBody = Blob.valueOf(JSON.serialize(resp));
            return cs;
            
        } catch (Exception e) {
            RestContext.response.statusCode = 500;
            RestContext.response.addHeader(CONTENT_TYPE, APPLICATION_JSON);
            Map<String, Object> responseMap = new Map<String, Object>();
            responseMap.put('success', false);
            responseMap.put('message', e.getMessage());
            responseMap.put('lineNumber', e.getLineNumber());
            RestContext.response.responseBody = Blob.valueOf(JSON.serialize(responseMap));
            return null;
        }
    }
    
    // Response Builder
    private static OpenHouseResponse buildResponse(Account acc, Contact con, OpenHouseRequest input, Case fullCase, List<RequiredItem> requiredItemsForResponse, List<DocumentResponse> documentResponses) {
        
        OpenHouseResponse resp = new OpenHouseResponse();
        resp.status = STATUS_SUCCESS;
        resp.accountName = acc.Name;
        resp.contactName = con.Name;
        resp.requestType = fullCase.EventRequestType__c;
        resp.requestDescription = fullCase.Description;
        resp.category = fullCase.Type;
        resp.subCategory = fullCase.SubType__c;
        //resp.caseStatus = fullCase.Status;
        resp.caseStatus = (fullCase.Step__c == STEP_1 && (fullCase.SubStatus__c == RFI_RESOLVED || fullCase.SubStatus__c == 'RFI')) ? fullCase.SubStatus__c : fullCase.Status;
        resp.caseSubStatus = fullCase.SubStatus__c;
        if (fullCase.CancellationReason__c == SERVICE_REQUEST_REJECTED) {
            resp.approvalStatus = REJECTED;
            resp.rejectionComments = fullCase.CancellationRemarks__c;
        } else {
            resp.approvalStatus = fullCase.ApprovalStatus__c;
            resp.rejectionComments = fullCase.RejectionComments__c;
        }
        resp.approvalComments = fullCase.ApprovalComments__c;
        resp.caseMessage = null;
        resp.salesManagerName = fullCase.SalesManager__r != null ? fullCase.SalesManager__r.Name : null;
        resp.salesManagerEmail = fullCase.SalesManager__r != null ? fullCase.SalesManager__r.Email : null;
        resp.additionalSalesManagers = getAdditionalSalesManagers(fullCase.AdditionalSalesManager__c);
        resp.rfiDetails = buildRfiDetails(fullCase);
        
        MarketingRequestDetails mrd = new MarketingRequestDetails();
        mrd.caseId = fullCase.Id;
        mrd.caseNumber = fullCase.CaseNumber;
        mrd.eventName = fullCase.EventName__c;
        mrd.eventStartDate = fullCase.EventStartDate__c;
        mrd.eventEndDate = fullCase.EventEndDate__c;
        mrd.eventStartTime = formatTimeForResponse(fullCase.EventStartTime__c);
        
        if (fullCase.LatitudeLongitude__Latitude__s != null || fullCase.LatitudeLongitude__Longitude__s != null) {
            Location loc = new Location();
            loc.latitude = fullCase.LatitudeLongitude__Latitude__s;
            loc.longitude = fullCase.LatitudeLongitude__Longitude__s;
            mrd.location = loc;
        }
        
        mrd.floorBuilding = fullCase.FloorBuilding__c;
        mrd.salesAgentRequired = fullCase.SalesAgentRequired__c;
        mrd.requiredItems = requiredItemsForResponse;
        mrd.documents = documentResponses;
        resp.marketingRequestDetails = mrd;
        return resp;
    }
    
    private static List<RFIDetails> buildRfiDetails(Case fullCase) {
        
        List<RFIDetails> rfiList = new List<RFIDetails>();
        if (fullCase.CaseComments != null) {
            for (CaseComment caseComment : fullCase.CaseComments) {
                RFIDetails rfi = new RFIDetails();
                rfi.isRFI = true;
                rfi.rfiRaisedOn = Date.newInstance(caseComment.CreatedDate.year(),caseComment.CreatedDate.month(),caseComment.CreatedDate.day());
                rfi.rfiRaisedBy = caseComment.CreatedBy.Name;
                rfi.comments = caseComment.CommentBody;
                rfiList.add(rfi);
            }
        }
        return rfiList;
    }
    
    private static String formatTimeForResponse(Time t) {
        if (t == null) {
            return null;
        }
        Integer hour = t.hour();
        String amPm = hour < 12 ? 'AM' : 'PM';
        Integer displayHour = math.mod(hour, 12);
        if (displayHour == 0) {
            displayHour = 12;
        }
        String minute = String.valueOf(t.minute()).leftPad(2, '0');
        return String.valueOf(displayHour) + ':' + minute + ' ' + amPm;
    }
    
    private static Time getTimeFromString(String timeString) {
        
        if (String.isBlank(timeString)) {
            return null;
        }
        List<String> parts = timeString.split(' ');
        List<String> timeParts = parts[0].split(':');
        Integer hour = Integer.valueOf(timeParts[0]);
        Integer minute = Integer.valueOf(timeParts[1]);
        String amPm = parts[1];
        if (amPm == 'PM' && hour < 12) {
            hour += 12;
        }
        if (amPm == 'AM' && hour == 12) {
            hour = 0;
        }
        return Time.newInstance(hour, minute, 0, 0);
    }
    
    private static List<RequiredItem> syncRequiredItems(Id caseId, List<RequiredItem> inputItems) {
        List<RequiredItem__c> existingItems = RequiredItemService.getInstance().getRequiredItemsByCaseId(caseId);
        Map<Id, RequiredItem__c> existingMap = new Map<Id, RequiredItem__c>(existingItems);
        Set<Id> incomingIds = new Set<Id>();
        List<RequiredItem__c> itemsToUpsert = new List<RequiredItem__c>();
        
        for (RequiredItem item : inputItems) {
            RequiredItem__c record;
            if (item.id != null && existingMap.containsKey(item.id)) {
                record = existingMap.get(item.id);
                incomingIds.add(item.id);
            } else {
                record = new RequiredItem__c();
                record.Case__c = caseId;
            }
            
            record.ItemType__c = item.itemType;
            record.ProjectName__c = item.projectName;
            record.ProjectType__c = item.projectType;
            record.Quantity__c = item.quantity;
            record.AdditionalNotes__c = item.additionalNotes;
            itemsToUpsert.add(record);
        }
        
        RequiredItemService.getInstance().upsertRequiredItems(itemsToUpsert);
        List<RequiredItem__c> itemsToDelete = new List<RequiredItem__c>();
        for (RequiredItem__c existingItem : existingItems) {
            if (!incomingIds.contains(existingItem.Id)) {
                itemsToDelete.add(existingItem);
            }
        }
        
        RequiredItemService.getInstance().deleteRequiredItems(itemsToDelete);
        List<RequiredItem> responseList = new List<RequiredItem>();
        for (RequiredItem__c item : itemsToUpsert) {
            RequiredItem response = new RequiredItem();
            response.id = item.Id;
            response.itemType = item.ItemType__c;
            response.projectName = item.ProjectName__c;
            response.projectType = item.ProjectType__c;
            response.quantity = item.Quantity__c;
            response.additionalNotes = item.AdditionalNotes__c;
            responseList.add(response);
        }
        return responseList;
    }
    
    private static List<AdditionalSalesManagerResponse> getAdditionalSalesManagers(String additionalSalesManagerText) {
        List<AdditionalSalesManagerResponse> responseList = new List<AdditionalSalesManagerResponse>();
        
        if (String.isBlank(additionalSalesManagerText)) {
            return responseList;
        }
        
        String formatted = additionalSalesManagerText.replaceAll('(?i)<br\\s*/?>|</p>|</div>|</li>', '\n');
        String plainText = formatted.replaceAll('<[^>]*>', '').replace('&nbsp;', ' ');
        List<String> managerNames = plainText.split('[\r\n,;]+');
        
        Set<String> nameSet = new Set<String>();
        for (String managerName : managerNames) {
            if (String.isNotBlank(managerName)) {
                nameSet.add(managerName.trim());
            }
        }
        
        if (nameSet.isEmpty()) {
            return responseList;
        }
        
        List<User> userList = UserService.getInstance().getUsersByNameOrUsername(nameSet);
        if (userList.isEmpty()) {
            return responseList;
        }

        Map<String, User> usersByName = new Map<String, User>();
        for (User usr : userList) {
            usersByName.put(usr.Name.toLowerCase(), usr);
            if (String.isNotBlank(usr.Username)) {
                usersByName.put(usr.Username.toLowerCase(), usr);
            }
        }
        
        Set<Id> addedUserIds = new Set<Id>();
        for (String managerName : managerNames) {
            String trimmedName = managerName.trim();
            if (String.isBlank(trimmedName)) {
                continue;
            }
            
            User usr = usersByName.get(trimmedName.toLowerCase());
            if (usr != null && !addedUserIds.contains(usr.Id)) {
                addedUserIds.add(usr.Id);
                AdditionalSalesManagerResponse manager = new AdditionalSalesManagerResponse();
                manager.name = usr.Name;
                manager.email = usr.Email;
                responseList.add(manager);
            }
        }
        
        return responseList;
    }
    
    private static AccountContactWrapper validateAccountAndContact(String accountId, String contactId) {
        if (String.isBlank(accountId) || String.isBlank(contactId)) {
            returnError(Label.BAPP_AccountAndContactRequired, 400);
            return null;
        }
        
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
    
    private static void returnError(String message, Integer statusCode) {
        RestContext.response.statusCode = statusCode;
        RestContext.response.addHeader(CONTENT_TYPE, APPLICATION_JSON);
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
            'success' => false,
                'message' => message
                }));
    }
}