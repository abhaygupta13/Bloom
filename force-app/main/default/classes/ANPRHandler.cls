/*****************************************************************************************
Class       : ANPRHandler
Author      : prashant sahu
Description : ANPRHandler
Test Class  : 
Created Date: 17 AUG 2026 
*****************************************************************************************/
public inherited sharing class ANPRHandler {
    private static ANPRHandler instance;
    private static final String VEHICLE_PARKING_REQUEST_RT { get { return 'VehicleParkingRequest'; } }
    private static final String WEB_STR { get { return 'Web';}}
    private static final String VEHICLE_PARKING_REGISTRATION_APPROVAL { get { return 'VehicleParkingRegistration'; } }
    private static final String BLOOM_NO_REPLY_SALES_OW_EMAIL_ID { get { return 'BloomNoReplySalesOWEmailId'; } }
    private static final String VEHICLE_REGISTRATION_URL { get { return 'VehicleRegistrationURL'; } }
    private static final String VEHICLE_REGISTRATION_APPROVED_EMAIL_TEMPID { get { return 'VehicleRegistrationApprovedTempId'; } }
    private static final String VEHICLE_REGISTRATION_REJECTED_EMAIL_TEMPID { get { return 'VehicleRegistrationRejectedTempId'; } }
    private static final String TITLE_DEED_DOCUMENT_STR { get { return 'Title Deed Document'; } }
    private static final String TAWTHEEQ_EJARI_DOCUMENT_STR { get { return 'Tawtheeq /Ejari Document'; } }
    private static final String MULKIYA_DOCUMENT_STR { get { return 'Mulkiya Document'; } }
    private static final String EMIRATES_ID_STR { get { return 'Emirates Id'; } }
    private static final String VEHICLE_PARKING_APPROVAL_PROCESS_SUBMITTER { get { return 'VehicleParkingApprovalProcessSubmitter'; } }
    private static final String ACTIVE_STR { get { return 'Active'; } }
    private static final String INACTIVE_STR { get { return 'Inactive'; } }
    private static final string BLOOM_CUSTOM_NOTIFICATION_ID { get { return 'BloomCustomNotifications'; } }
    
    
    private ANPRHandler() {
        
    }
    
    public static ANPRHandler getInstance() { 
        if(instance == null) {
            instance = new ANPRHandler();
        }
        return instance;
    }
    public  void createFirstTask(List<Case> listOfCases) {
        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        obj.createNewAndCloseCurrentTask(listOfCases);
    }
    public  Map<String, Object> validateCaseForNextReview(Case caseRecord) {
        CaseService caseServiceObj = CaseService.getInstance();
        Map<String, Object> response = new Map<String, Object>();
        response.put('status', 'success');
        response.put('message', 'Case has been updated successfully');
        
        if (caseRecord == null) {
            response.put('status', 'error');
            response.put('message', 'Invalid Case ID.');
            return response;
        }
        
        if(response.get('status') == 'success'){
            caseRecord.Step__c = 'Final';           
            ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{caseRecord}); 
        }
        
        if (response.get('status') == 'error') {
            return response;
        }
        return response;
    }
    
    
    
    public List<Document__c> createDocuments(Case caseRec, List<String> docNames){
        DocumentService objDocumentService = DocumentService.getInstance();
        List<DocumentType__c> caseDocTypeList = objDocumentService.getDocTypes('Case', VEHICLE_PARKING_REQUEST_RT);
        List<Document__c> documentList = new List<Document__c>();
        for(DocumentType__c objDocumentType :caseDocTypeList){
            if(docNames.contains(objDocumentType.Type__c)){
                documentList.add(new Document__c(Case__c = caseRec.Id, DocumentType__c = objDocumentType.Id, Document_Name__c = objDocumentType.Type__c));
            }
        }
        return objDocumentService.insertDocuments(documentList);
    }

    public Map<String, Map<String, Object>> parseUploadedFiles(Object filesObj){
        Map<String, Map<String, Object>> filesByDocName = new Map<String, Map<String, Object>>();
        if(!(filesObj instanceof List<Object>)){
            return filesByDocName;
        }
        for(Object fileObj : (List<Object>) filesObj){
            if(fileObj instanceof Map<String, Object>){
                Map<String, Object> file = (Map<String, Object>) fileObj;
                String docName = (String) file.get('docName');
                if(String.isNotBlank(docName) && String.isNotBlank((String) file.get('base64'))){
                    filesByDocName.put(docName, file);
                }
            }
        }
        return filesByDocName;
    }

    public void validateRequiredFiles(List<String> docNames, Map<String, Map<String, Object>> filesByDocName){
        List<String> missingDocs = new List<String>();
        for(String docName : docNames){
            if(!filesByDocName.containsKey(docName)){
                missingDocs.add(docName);
            }
        }
        if(!missingDocs.isEmpty()){
            AuraHandledException ex = new AuraHandledException('');
            ex.setMessage('Please upload the following required documents: ' + String.join(missingDocs, ', ') + '.');
            throw ex;
        }
    }

    public void attachFilesToDocuments(List<Document__c> docs, Map<String, Map<String, Object>> filesByDocName){
        ContentService objContentService = ContentService.getInstance();
        List<ContentVersion> cvList = new List<ContentVersion>();
        for(Document__c doc : docs){
            Map<String, Object> file = filesByDocName.get(doc.Document_Name__c);
            if(file == null){
                continue;
            }
            String fileName = (String) file.get('filename');
            ContentVersion cv = objContentService.CreateContentVersionObj(fileName, fileName, EncodingUtil.base64Decode((String) file.get('base64')), 'C');
            cv.FirstPublishLocationId = doc.Id;
            cvList.add(cv);
        }
        objContentService.createContentVersion(cvList);
    }
    
    public  void invokeANPRApprovaProcess(List<Case> caseList){
        if (caseList == null || caseList.isEmpty()) return;
        MetadataService objMetadataService = MetadataService.getInstance();
        
        List<Approval.ProcessSubmitRequest> approvalList = new List<Approval.ProcessSubmitRequest>();
        for(Case c : caseList){
            //Create an approval request 
            Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
            req.setObjectId(c.Id);
            req.setProcessDefinitionNameOrId(VEHICLE_PARKING_REGISTRATION_APPROVAL);
            req.setSubmitterId(objMetadataService.getAppSettingTextValue(VEHICLE_PARKING_APPROVAL_PROCESS_SUBMITTER));
            approvalList.add(req);
        }
        // Submit the approval request
        if (!approvalList.isEmpty()) {
            Approval.ProcessResult[] results = Approval.process(approvalList);
        }
    }
    
    public  void inactiveVehicleParkingByUnitIds(Set<Id> unitIds){
        VehicleParkingService objVehicleParkingService = VehicleParkingService.getInstance();
        List<VehicleParking__c> vpToUpdateList = new List<VehicleParking__c>();
        for(VehicleParking__c vp : objVehicleParkingService.getVehicleParkingByUnitIds(unitIds, ACTIVE_STR)){
            vp.Status__c = INACTIVE_STR;
            vp.EndDate__c = Date.today();
            vpToUpdateList.add(vp);
        }
        update vpToUpdateList;
    }
    
    public  void invokeApprovedNRejectedEmail(Set<Id> approvedCaseIds, Set<Id> rejectedCaseIds){
        MetadataService objMetadataService = MetadataService.getInstance();
        EmailService objEmailService = EmailService.getInstance();
        AccountService objAccountService = AccountService.getInstance();
        CaseService objCaseService = CaseService.getInstance();
        Set<Id> allCaseIds = new Set<Id>();
        allCaseIds.addAll(approvedCaseIds);
        allCaseIds.addAll(rejectedCaseIds);
        List<Case> caseList = objCaseService.getCaseByIds(allCaseIds);
        Id noReplyBloomSalesOWDId = objMetadataService.getAppSettingTextValue(BLOOM_NO_REPLY_SALES_OW_EMAIL_ID);
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        
        Map<Id, ProcessInstanceStep> caseIdToStepMap = new Map<Id, ProcessInstanceStep>();
        
        for(ProcessInstanceStep step :[SELECT Id,Comments,StepStatus,CreatedDate,Actor.Name,ProcessInstance.TargetObjectId FROM ProcessInstanceStep WHERE ProcessInstance.TargetObjectId IN : rejectedCaseIds AND StepStatus = 'Rejected' ORDER BY CreatedDate DESC]){
            caseIdToStepMap.put(step.ProcessInstance.TargetObjectId, step);
        }
        
        Set<Id> accSet = new Set<Id>();
        for(case c : caseList){
            if(!c.Account.isPersonAccount){
                accSet.add(c.AccountId);
            }
        }
        Map<Id, Account> accMap = new Map<Id, Account>(objAccountService.getAccountsWithPrimrayContact(accSet));
        String baseLink = objMetadataService.getAppSettingTextValue(VEHICLE_REGISTRATION_URL);
        Id approvedTempId = objMetadataService.getAppSettingTextValue(VEHICLE_REGISTRATION_APPROVED_EMAIL_TEMPID);
        Id rejectedTempId = objMetadataService.getAppSettingTextValue(VEHICLE_REGISTRATION_REJECTED_EMAIL_TEMPID);
        EmailTemplate approvedEmailTemp = objEmailService.getEmailTemplateById(approvedTempId);
        EmailTemplate rejectedEmailTemp = objEmailService.getEmailTemplateById(rejectedTempId);
        for(case c : caseList){
            String emailBody;
            String emailSubject;
            if(c.ApprovalStatus__c == 'Approved'){
                emailBody = approvedEmailTemp.HtmlValue;
                emailSubject = approvedEmailTemp.Subject;
            }
            else if(c.ApprovalStatus__c == 'Rejected'){
                emailBody = rejectedEmailTemp.HtmlValue;
                emailSubject = rejectedEmailTemp.Subject;
            }else{
                continue;
            }
            emailBody = emailBody.replace('[Link]', '<a href="' + baseLink + c.AccountId + '">Click here</a>'); 
            emailBody = emailBody.replace('[Reason]', caseIdToStepMap.containsKey(c.Id) ? caseIdToStepMap.get(c.Id).Comments : ''); 
            emailBody = emailBody.replace('[RequesterName]', c.Account.Name);
            emailBody = emailBody.replace('[RequesterArabicName]', c.Account.NameinArabic__c != null ? c.Account.NameinArabic__c : ''); 
            
            emails.add(objEmailService.getSingleEmailMessage(null, c.AccountId, (c.Account.isPersonAccount == true ?  c.Account.PersonContactId : !accMap.get(c.AccountId).Contacts.isEmpty() ? accMap.get(c.AccountId).Contacts[0].id : ''), emailSubject, emailBody, noReplyBloomSalesOWDId));
        }
        objEmailService.sendEmail(emails);
    }
    //create vehicle parking case record
    public  Case createVehicleParkingCaseObj(Map<String, Object> data){
        MetadataService objMetadataService = MetadataService.getInstance();
        ServiceCatalog__c serviceCatelogRec =ServiceCatalogService.getInstance().getServiceCatalogByNameAndSubCategory('Service-Request-ANPR-Enquiry','ANPR Service Request');
        Case newCase = new Case();
        newCase.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, VEHICLE_PARKING_REQUEST_RT);
        newCase.Origin = WEB_STR;
        newCase.AccountId = (String)data.get('accId');
        newCase.Unit__c = (String)data.get('unitId');
        newCase.Project__c = (String)data.get('projectId');
        newCase.Subject = 'ANPR Request-'+(String)data.get('accName')+'-'+(String)data.get('unitNumber');
        newCase.Status = 'In Progress';
        newCase.CaseType__c = 'Service Request';
        newCase.ServiceCatalog__c =serviceCatelogRec != null ? serviceCatelogRec.Id : null;
        newCase.TawtheeqContractStartDate__c = String.isNotBlank((String) data.get('tawtheeqStartDate')) ? Date.valueOf((String) data.get('tawtheeqStartDate')) : null ;
        newCase.TawtheeqContractEndDate__c = String.isNotBlank((String) data.get('tawtheeqEndDate')) ? Date.valueOf((String) data.get('tawtheeqEndDate')) : null ;
        return newCase;
    } 
    
    // Tenant: Tawtheeq/Ejari, Owner: Title Deed, plus Mulkiya Document and Emirates Id (front and back in one file) for both
    public  List<String> fetchDocumentName(Map<String, Object> data) {
        Boolean isTenant = (data.get('isTenant') != null) && Boolean.valueOf(String.valueOf(data.get('isTenant')));
        Boolean isOwner = (data.get('isOwner') != null) && Boolean.valueOf(String.valueOf(data.get('isOwner')));
        if (!isTenant && !isOwner) return new List<String>();
        return new List<String>{
            isTenant ? TAWTHEEQ_EJARI_DOCUMENT_STR : TITLE_DEED_DOCUMENT_STR,
            MULKIYA_DOCUMENT_STR,
            EMIRATES_ID_STR
        };
    }
}