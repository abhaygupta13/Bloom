/***
Class       : CommonWebServiceHelper
Author      : Aman Bharti
Description :
TestClass   : CommonWebServiceHelperTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version              Date                Details
1.          V1.0              15/09/26           Initial Version
****************************************************************************************************************/
public class CommonWebServiceHelper {
    
    private static final string SCHEDULED_STR { get { return 'Scheduled'; } }
    private static final string RESCHEDULED_STR { get { return 'Rescheduled'; } }
    private static final string CANCELLED_STR { get { return 'Cancelled'; } }
    private static final string APPOINTMENT_STR { get { return 'Appointment'; } }
    private static final string MEETING_STR { get { return 'Meeting'; } }
    private static final string APPOINTMENT_BOOKED_FROM_APP { get { return 'Appointment Booked From App'; } }

    
    private static CommonWebServiceHelper instance;
    
    private CommonWebServiceHelper() {
        
    }
    
    public static CommonWebServiceHelper getInstance() {
        if(instance == null) {
            instance = new CommonWebServiceHelper();
        }
        return instance;
    }
    
    public Map<String, Object> sendOTP(String processType, String email, String mobile, string commType, String parentId) {
        Map<String, Object> data = new Map<String, Object>();
        OTPHandler objOTPHandler = OTPHandler.getInstance();
        OTP__c objOTP = objOTPHandler.generateSuperAppOTP(processType, email, mobile, commType, parentId);
        data.put('transactionId', objOTP.Id);
        return data;
    }
    
    public Map<String, Object> verifyOTP(String parentId, string otp, String transactionId) {
        Map<String, Object> data = new Map<String, Object>();
        OTPHandler objOTPHandler = OTPHandler.getInstance();
        Boolean isValid = objOTPHandler.verifySuperAppOTP(parentId, otp, transactionId);
        data.put('isValid', isValid);
        return data;
    }
    
    public Map<String, Object> manageAppointment(String customerId, String appointmentSlotId, String actionType, String reason, String eventId, String mode){
        Map<String, Object> data = new Map<String, Object>();
        ActivityService objActivityService = ActivityService.getInstance();
        AppointmentSlotService objAppointmentSlotService = AppointmentSlotService.getInstance();
        List<AppointmentSlot__c> appointmentSlots = new List<AppointmentSlot__c>();
        
        if(actionType == SCHEDULED_STR && String.isNotBlank(appointmentSlotId)){
            appointmentSlots = objAppointmentSlotService.getAppointmentSlotsByIds(new Set<Id>{appointmentSlotId});
            Event objEvent = objActivityService.createEventObj(customerId, appointmentSlotId, SCHEDULED_STR, appointmentSlots[0].StartDateTime__c, appointmentSlots[0].EndDateTime__c, MEETING_STR, APPOINTMENT_STR, mode);
            objEvent.AppointmentType__c = APPOINTMENT_BOOKED_FROM_APP;
            objActivityService.insertEvents(new List<Event>{objEvent});
            
            data.put('event_id', objEvent.Id);
            data.put('meeting_link', objEvent.MeetingLink__c);
        }
        else if(actionType == CANCELLED_STR && String.isNotBlank(eventId)){
            Event objEvent = new Event();
            objEvent.Id = eventId;
            objEvent.AppointmentStatus__c = CANCELLED_STR;
            objEvent.RescheduledCancellationReason__c = reason;
            objActivityService.updateEvents(new List<Event>{objEvent});
            data.put('event_id', objEvent.Id);
        }
        else if(actionType == RESCHEDULED_STR && String.isNotBlank(appointmentSlotId) && String.isNotBlank(eventId)){
            appointmentSlots = objAppointmentSlotService.getAppointmentSlotsByIds(new Set<Id>{appointmentSlotId});
            Event oldEvent = new Event();
            oldEvent.Id = eventId;
            oldEvent.AppointmentStatus__c = RESCHEDULED_STR;
            oldEvent.RescheduledCancellationReason__c = reason;
            objActivityService.updateEvents(new List<Event>{oldEvent});
            
            //new event
            Event newEvent = objActivityService.createEventObj(customerId, appointmentSlotId, SCHEDULED_STR, appointmentSlots[0].StartDateTime__c, appointmentSlots[0].EndDateTime__c, MEETING_STR, APPOINTMENT_STR, mode);
            newEvent.AppointmentType__c = APPOINTMENT_BOOKED_FROM_APP;
            objActivityService.insertEvents(new List<Event>{newEvent});
            data.put('event_id', newEvent.Id);
            data.put('meeting_link', newEvent.MeetingLink__c);
        }
        return data;
    }
    
    public Map<String, Object> downloadDocument(String documentType, Id parentId, Id customerId, Boolean sendAsEmail) {
        Map<String, Object> data = new Map<String, Object>();
        Id documentId;
        String documentName;
        String docExtnType;
        DocumentService objDocumentService = DocumentService.getInstance();
        ContentService objContentService = ContentService.getInstance();
        
        if(documentType == 'SALES_SOA'){
            SalesOrder__c objSO = SalesOrderService.getInstance().getSalesOrderById(parentId);
            if(objSO.Account__r.PersonContactId == customerId || objSO.Contact__c == customerId){
                documentName = 'SOA-' + objSO.Unit__r.Name + '.pdf';
                ContentVersion cv = DocumentGenerationPDFHandler.generateAndAttachDocument(parentId, null, documentType, documentName);
                docExtnType = 'pdf';
                documentId = cv.Id;
            }
        }else if(documentType == 'SALES_RECEIPT'){
            SalesOrder__c objSO = SalesOrderService.getInstance().getSalesOrderById(parentId);
            if(objSO.Account__r.PersonContactId == customerId || objSO.Contact__c == customerId){
                documentName = 'RECEIPT-' + objSO.Unit__r.Name + '.pdf';
                ContentVersion cv = DocumentGenerationPDFHandler.generateAndAttachDocument(parentId, null, documentType, documentName);
                docExtnType = 'pdf';
                documentId = cv.Id;
            }
        }else if(documentType == 'TITLE_DEED'){
            List<Document__c> docsList = objDocumentService.getDocumentsByParentIdsAndDocumentType(new Set<Id>{ parentId }, new List<String>{ 'Title Deed' }, parentId.getSObjectType());
            if (!docsList.isEmpty()) {
                List<ContentVersion> cvList = objContentService.getContentVersionsByCDIds(new Set<Id>{docsList[0].ContentDocumentId__c});
                documentName =docsList[0].DocumentType__r.Type__c;
                documentId = docsList[0].Content_Version_Id__c;
                docExtnType = !cvList.isEmpty() ? cvList[0].FileType : '';
            }
        }else if(documentType == 'SPA'){
            List<Document__c> docsList = objDocumentService.getDocumentsByParentIdsAndDocumentType(new Set<Id>{ parentId }, new List<String>{ 'SPA - Signed' }, parentId.getSObjectType());
            if (!docsList.isEmpty()) {
                List<ContentVersion> cvList = objContentService.getContentVersionsByCDIds(new Set<Id>{docsList[0].ContentDocumentId__c});
                documentName =docsList[0].DocumentType__r.Type__c;
                documentId = docsList[0].Content_Version_Id__c;
                docExtnType = !cvList.isEmpty() ? cvList[0].FileType : '';
            }
        }else if(documentType == 'COMMUNITY_SOA'){
            
        }else if(documentType == 'COMMUNITY_RECEIPT'){
            
        }else if(documentType == 'PASSPORT'){
            List<Document__c> docsList = objDocumentService.getDocumentsByParentIdsAndDocumentType(new Set<Id>{ parentId }, new List<String>{ 'Passport' }, parentId.getSObjectType());
            if (!docsList.isEmpty()) {
                List<ContentVersion> cvList = objContentService.getContentVersionsByCDIds(new Set<Id>{docsList[0].ContentDocumentId__c});
                documentName =docsList[0].DocumentType__r.Type__c;
                documentId = docsList[0].Content_Version_Id__c;
                docExtnType = !cvList.isEmpty() ? cvList[0].FileType : '';
            }
        }else if(documentType == 'EID_FRONT'){
            List<Document__c> docsList = objDocumentService.getDocumentsByParentIdsAndDocumentType(new Set<Id>{ parentId }, new List<String>{ 'Emirates ID Front' }, parentId.getSObjectType());
            if (!docsList.isEmpty()) {
                List<ContentVersion> cvList = objContentService.getContentVersionsByCDIds(new Set<Id>{docsList[0].ContentDocumentId__c});
                documentName =docsList[0].DocumentType__r.Type__c;
                documentId = docsList[0].Content_Version_Id__c;
                docExtnType = !cvList.isEmpty() ? cvList[0].FileType : '';
            }
        }else if(documentType == 'EID_BACK'){
            List<Document__c> docsList = objDocumentService.getDocumentsByParentIdsAndDocumentType(new Set<Id>{ parentId }, new List<String>{ 'Emirates ID Back' }, parentId.getSObjectType());
            if (!docsList.isEmpty()) {
                List<ContentVersion> cvList = objContentService.getContentVersionsByCDIds(new Set<Id>{docsList[0].ContentDocumentId__c});
                documentName =docsList[0].DocumentType__r.Type__c;
                documentId = docsList[0].Content_Version_Id__c;
                docExtnType = !cvList.isEmpty() ? cvList[0].FileType : '';
            }
        }else if(documentType == 'SALES_INVOICE'){
            List<InstallmentLines__c> objInstallmentList = InstallmentLineService.getInstance().getInstallmentLinesByIds(new Set<Id>{parentId});
            InstallmentLines__c objInstallment = objInstallmentList != null && !objInstallmentList.isEmpty() ?  objInstallmentList[0] : null;
            if(objInstallment.SalesOrder__r.Account__r.PersonContactId == customerId || objInstallment.SalesOrder__r.Contact__c == customerId){
                documentName = 'SALES INVOICE' + objInstallment.SalesOrder__r.Unit__r.Name + '.pdf';
                ContentVersion cv = DocumentGenerationPDFHandler.generateAndAttachDocument(parentId, null, documentType, documentName);
                docExtnType = 'pdf';
                documentId = cv.Id;
            }
        }else if(documentType == 'SALES_PORFORMA_INVOICE'){
            List<InstallmentLines__c> objInstallmentList = InstallmentLineService.getInstance().getInstallmentLinesByIds(new Set<Id>{parentId});
            InstallmentLines__c objInstallment = objInstallmentList != null && !objInstallmentList.isEmpty() ?  objInstallmentList[0] : null;
            if(objInstallment.SalesOrder__r.Account__r.PersonContactId == customerId || objInstallment.SalesOrder__r.Contact__c == customerId){
                documentName = 'PORFORMA INVOICE' + objInstallment.SalesOrder__r.Unit__r.Name + '.pdf';
                ContentVersion cv = DocumentGenerationPDFHandler.generateAndAttachDocument(parentId, null, documentType, documentName);
                docExtnType = 'pdf';
                documentId = cv.Id;
            }
        }else if(documentType == 'FLOOR_PLAN'){
            List<Document__c> docsList = objDocumentService.getDocumentsByParentIdsAndDocumentType(new Set<Id>{ parentId }, new List<String>{ 'Floor Plan' }, parentId.getSObjectType());
            if (!docsList.isEmpty()) {
                List<ContentVersion> cvList = objContentService.getContentVersionsByCDIds(new Set<Id>{docsList[0].ContentDocumentId__c});
                documentName =docsList[0].Document_Name__c;
                documentId = docsList[0].Content_Version_Id__c;
                docExtnType = !cvList.isEmpty() ? cvList[0].FileType : '';
            }
        }
        data.put('doc_name', documentName);
        data.put('doc_id', documentId);
        data.put('doc_type', docExtnType);
        return data;
    }
    
    public Map<String, Object> uploadDocument(String documentType, Id parentId, Id customerId) {
        Map<String, Object> data = new Map<String, Object>();
        Id documentId;
        DocumentService objDocumentService = DocumentService.getInstance();
        ContactService objContactService = ContactService.getInstance();
        List<Document__c> objDocumentList = new List<Document__c>();
        if(documentType == 'PASSPORT'){
            List<Contact> conList = objContactService.getContactByIds(new List<Id>{customerId});
            if(!conList.isEmpty()){
                objDocumentList = objDocumentService.getDocumentsByParentIdsAndDocumentType(new Set<Id>{ parentId }, new List<String>{ 'Passport' }, parentId.getSObjectType());
            }
        }else if(documentType == 'EID_FRONT'){
            List<Contact> conList = objContactService.getContactByIds(new List<Id>{customerId});
            if(!conList.isEmpty()){
                objDocumentList = objDocumentService.getDocumentsByParentIdsAndDocumentType(new Set<Id>{ parentId }, new List<String>{ 'Emirates ID Front' }, parentId.getSObjectType());
            }
        }else if(documentType == 'EID_BACK'){
            List<Contact> conList = objContactService.getContactByIds(new List<Id>{customerId});
            if(!conList.isEmpty()){
                objDocumentList = objDocumentService.getDocumentsByParentIdsAndDocumentType(new Set<Id>{ parentId }, new List<String>{ 'Emirates ID Back' }, parentId.getSObjectType());
            }
        }
        if(!objDocumentList.isEmpty()){
            data.put('doc_id', objDocumentList[0].Id);
        }else {
            data.put('doc_id', null);
        }
        return data;
    }
}