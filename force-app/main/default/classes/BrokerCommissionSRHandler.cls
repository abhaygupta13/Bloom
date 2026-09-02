/*****************************************************************************************
Class       : BrokerCommissionSRHandler
Author      : Rushikesh Jadhav
Description : Handles Broker Commission Service Request
test Class  : BrokerCommissionSRHandlerTest
Created Date: 5/25/2026
*****************************************************************************************/
public virtual inherited sharing class BrokerCommissionSRHandler {

    private static final String BLOOM_BROKER_MANAGEMENT_BBM { get { return MetadataService.getInstance().getAppSettingTextValue('BLOOM_BROKER_MANAGEMENT_BBM'); } }
    private static final String QUEUE { get { return 'Queue'; } }
    private static final String CLOSED { get { return 'Closed'; } }
    private static final String PENDING { get { return 'Pending'; } }
    private static final String NOT_APPROVED { get { return 'Not Approved'; } }
    private static final String REJECTED { get { return 'Rejected'; } }
    private static final String STATUS_NEW { get { return 'New'; } }
    private static final String DELAYED_COMMISSION_PAYMENT { get { return 'Delayed Commission Payment'; } }
    private static final String INCORRECT_COMMISSION_AMOUNT { get { return 'Incorrect Commission Amount'; } }

    private static Group bloomQueue;
    
    private static Group getBloomQueue() {
        if (bloomQueue == null) {
            bloomQueue = QueueService.getInstance().getGroupByDeveloperNameAndType(BLOOM_BROKER_MANAGEMENT_BBM, QUEUE);
        }
        return bloomQueue;
    }
    
    private static BrokerCommissionSRHandler instance;
    private BrokerCommissionSRHandler() {
        
    }
    
    public static BrokerCommissionSRHandler getInstance() { 
        if(instance == null) {
            instance = new BrokerCommissionSRHandler();
        }
        return instance;
    }
    
    public void createFirstTask(List<Case> listOfCases) {
        ServiceRequestTaskHandler.getInstance()
            .createNewAndCloseCurrentTask(listOfCases);
    }
    
    public Map<String,Object> validateCaseForNextReview(Case caseRecord) {
        Map<String,Object> response = new Map<String,Object>();
        
        if(caseRecord == null){
            response.put('status','error');
            response.put('message','Invalid Case record.');
            return response;
        }
        
        if(caseRecord.Status == CLOSED){
            response.put('status','error');
            response.put('message','Cannot proceed. Case is already Closed.');
            return response;
        }
        
        if(caseRecord.ServiceCatalog__c == null){
            response.put('status','error');
            response.put('message','Service Catalog is missing.');
            return response;
        }
        
        if(caseRecord.Step__c == null){
            response.put('status','error');
            response.put('message','Step value is missing.');
            return response;
        }
        
        Case latestCase = CaseService.getInstance().getCaseById(caseRecord.Id);
        
        if (latestCase.ApprovalStatus__c == PENDING || latestCase.ApprovalStatus__c == NOT_APPROVED) {
            response.put('status', 'error');
            response.put('message', System.Label.BAPP_Validation_Approval_Status);
            return response;
        }
        
        if (latestCase.ApprovalStatus__c == REJECTED) {
            latestCase.Status = CLOSED;
            CaseService.getInstance().updateCases(new List<Case>{ latestCase });
            handleNextSteps(latestCase);
            response.put('status', 'success');
            response.put('message', System.Label.BAPP_Message_Case_Rejection);
            return response;
        }
        
        // If Approved
        latestCase.Status = CLOSED;
        CaseService.getInstance().updateCases(new List<Case>{ latestCase });
        
        response.put('status', 'success');
        response.put('message', 'Validation successful. Case approved and task completed.');
        
        handleNextSteps(latestCase);
        
        return response;
    }
    
    public void handleNextSteps(Case caseRec){
        ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{caseRec});
    }
    
    public Case createCaseRecord(SalesOrder__c salesOrderObj, ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin, Boolean stopEmailsToCustomer) {
        Case newCase = new Case();
        newCase.AccountId = salesOrderObj != null ? salesOrderObj.Account__c : accountId;
        newCase.Project__c = salesOrderObj != null ? salesOrderObj.Project__c : null;
        newCase.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, sc.RecordTypeDevName__c);
        newCase.Unit__c = salesOrderObj != null ? salesOrderObj.Unit__c : unitId;
        newCase.Status = STATUS_NEW;
        newCase.Origin = origin;
        newCase.ServiceCatalog__c = sc.Id;
        newCase.CaseType__c = selectedType;
        newCase.Description = description;
        newCase.SubType__c = sc.SubCategory__c;
        newCase.ApprovalStatus__c   = NOT_APPROVED;
        newCase.Type = sc.Category__c;
        if(sc.SubCategory__c == DELAYED_COMMISSION_PAYMENT){
            newCase.Subject = DELAYED_COMMISSION_PAYMENT;
        }else if (sc.SubCategory__c == INCORRECT_COMMISSION_AMOUNT){
            newCase.Subject = INCORRECT_COMMISSION_AMOUNT;
        }
        
        Group bloomQueue = getBloomQueue();
        if (bloomQueue != null) {
            newCase.OwnerId = bloomQueue.Id;
        }
        
        newCase.Sales_Order__c = salesOrderObj != null ? salesOrderObj.Id : null;
        newCase.StopEmailsToCustomer__c = stopEmailsToCustomer;
        List<Case> inserted = CaseService.getInstance().insertCaseWithTrigger(new List<Case>{ newCase });
        
        Case created = CaseService.getInstance().getCaseById(inserted[0].Id);
        
        Case latestCase = CaseService.getInstance().getCaseById(created.Id);
        latestCase.ApprovalStatus__c = PENDING;
        CaseService.getInstance().updateCase(latestCase);
        return newCase; 
    }
}