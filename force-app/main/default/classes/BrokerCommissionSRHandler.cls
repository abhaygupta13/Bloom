/*****************************************************************************************
Class       : BrokerCommissionSRHandler
Author      : Swapnil Patil
Description : Handles Broker Commission Service Request
test Class  : BrokerCommissionSRHandlerTest
Created Date: 5/25/2026
*****************************************************************************************/
public inherited sharing class BrokerCommissionSRHandler {

    private static final String CLOSED = 'Closed';
    private static final String PENDING = 'Pending';
    private static final String NOT_APPROVED = 'Not Approved';
    private static final String REJECTED = 'Rejected';
    private static final String STATUS_NEW = 'New';
    private static final String DELAYED_COMMISSION_PAYMENT = 'Delayed Commission Payment';
    private static final String INCORRECT_COMMISSION_AMOUNT = 'Incorrect Commission Amount';

    private static BrokerCommissionSRHandler instance;

    private BrokerCommissionSRHandler() {
        
    }

    public static BrokerCommissionSRHandler getInstance() { 
        if (instance == null) {
            instance = new BrokerCommissionSRHandler();
        }
        return instance;
    }

    // Creates initial task for the service request
    public void createFirstTask(List<Case> listOfCases) {
        ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(listOfCases);
    }

    // Validates case status and processes approval/rejection review
    public Map<String, Object> validateCaseForNextReview(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();

        if (caseRecord == null) {
            response.put('status', 'error');
            response.put('message', 'Invalid Case record.');
            return response;
        }

        if (caseRecord.Status == CLOSED) {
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

    // Handles subsequent tasks and next steps
    public void handleNextSteps(Case caseRec) {
        ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{ caseRec });
    }

    // Creates and inserts Case record in a single DML operation (7 parameters)
    public Case createCaseRecord(ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin, Boolean stopEmailsToCustomer) {
        Case newCase = new Case();
        newCase.AccountId = accountId;
        newCase.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, sc.RecordTypeDevName__c);
        newCase.Unit__c = unitId;
        newCase.Status = STATUS_NEW;
        newCase.Origin = origin;
        newCase.ServiceCatalog__c = sc.Id;
        newCase.CaseType__c = selectedType;
        newCase.Description = description;
        newCase.SubType__c = sc.SubCategory__c;
        newCase.ApprovalStatus__c = PENDING;
        newCase.Type = sc.Category__c;
        if (sc.SubCategory__c == DELAYED_COMMISSION_PAYMENT) {
            newCase.Subject = DELAYED_COMMISSION_PAYMENT;
        } else if (sc.SubCategory__c == INCORRECT_COMMISSION_AMOUNT) {
            newCase.Subject = INCORRECT_COMMISSION_AMOUNT;
        }
        newCase.StopEmailsToCustomer__c = stopEmailsToCustomer;

        List<Case> inserted = CaseService.getInstance().insertCaseWithTrigger(new List<Case>{ newCase });
        return inserted[0];
    }

    // Clean method without stopEmailsToCustomer (6 parameters)
    public Case createCaseRecord(ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin) {
        return createCaseRecord(sc, accountId, unitId, selectedType, description, origin, false);
    }
}