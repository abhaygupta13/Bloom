/*****************************************************************************************
Class       : BrokerOtherSRHandler
Author      : Swapnil Patil
Description : Handles General / Other Service Request lifecycle for Broker App 
test Class  : BrokerOtherSRHandlerTest
Created Date: 2/20/2026
*****************************************************************************************/
public inherited sharing class BrokerOtherSRHandler {
    
    private static final String REJECTED = 'Rejected';
    private static final String CLOSED_STATUS = 'Closed';
    private static final String PENDING = 'Pending';
    private static final String NOT_APPROVED = 'Not Approved';
    private static final String NEW_STATUS = 'New';
    private static final String BROKER_SERVICE_REQUEST = 'Broker Service Request';
     
    private static BrokerOtherSRHandler instance;

    private BrokerOtherSRHandler() {}
    
    public static BrokerOtherSRHandler getInstance() { 
        if (instance == null) {
            instance = new BrokerOtherSRHandler();
        }
        return instance;
    } 
    
    public void createFirstTask(List<Case> listOfCases) {
        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        obj.createNewAndCloseCurrentTask(listOfCases); 
    }
    
    public Map<String, Object> validateCaseForNextReview(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
        
        if (caseRecord == null) {
            response.put('status', 'error');
            response.put('message', 'Invalid Case record.');
            return response;
        }
        
        if (caseRecord.Status == CLOSED_STATUS) {
            response.put('status', 'error');
            response.put('message', 'Cannot proceed. Case is already Closed.');
            return response;
        }
        
        if (caseRecord.ServiceCatalog__c == null) {
            response.put('status', 'error');
            response.put('message', 'Service Catalog is missing.');
            return response;
        }
        
        if (caseRecord.Step__c == null) {
            response.put('status', 'error');
            response.put('message', 'Step value is missing.');
            return response;
        }
        
        Case latestCase = CaseService.getInstance().getCaseById(caseRecord.Id);
        
        if (latestCase.ApprovalStatus__c == PENDING || latestCase.ApprovalStatus__c == NOT_APPROVED) {
            response.put('status', 'error');
            response.put('message', System.Label.BAPP_Validation_Approval_Status);
            return response;
        }
        
        if (latestCase.ApprovalStatus__c == REJECTED) {
            handleNextSteps(latestCase);
            response.put('status', 'success');
            response.put('message', System.Label.BAPP_Message_Case_Rejection);
            return response;
        }
        
        // If Approved
        
        response.put('status', 'success');
        response.put('message', 'Validation successful. Case approved and task completed.');
        handleNextSteps(latestCase);
        
        return response;
    } 
    
    public void handleNextSteps(Case caseRec) {
        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        obj.createNewAndCloseCurrentTask(new List<Case>{ caseRec });
    }
    
    // Clean method without SalesOrder dependency (for Broker Service Request)
    public Case createCaseRecord(ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin, Boolean stopEmailsToCustomer) {
        Case newCase = new Case();
        newCase.AccountId = accountId;
        newCase.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, sc.RecordTypeDevName__c);
        newCase.Unit__c = unitId;
        newCase.Status = NEW_STATUS;
        newCase.Origin = origin;
        newCase.ServiceCatalog__c = sc.Id;
        newCase.CaseType__c = selectedType;
        newCase.Description = description;
        newCase.SubType__c = sc.SubCategory__c;
        newCase.ApprovalStatus__c = PENDING;
        newCase.Subject = BROKER_SERVICE_REQUEST;
        newCase.Type = BROKER_SERVICE_REQUEST;
        newCase.StopEmailsToCustomer__c = stopEmailsToCustomer;
        
        List<Case> inserted = CaseService.getInstance().insertCaseWithTrigger(new List<Case>{ newCase });
        return inserted[0];
    }

    // Overloaded method (without stopEmailsToCustomer)
    public Case createCaseRecord(ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin) {
        return createCaseRecord(sc, accountId, unitId, selectedType, description, origin, false);
    }
}