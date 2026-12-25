/*****************************************************************************************
Class       : OpenHouseRequestSRHandler 
Author      : Swapnil Patil
Description : Handler class responsible for orchestrating the business logic, step-by-step 
workflow execution, validations, mockup approval routing, and BBM Queue 
re-assignments for Open House Service Requests.
Test Class  : OpenHouseRequestSRHandlerTest
Created Date: 01-08-2026
*****************************************************************************************/
public inherited sharing class OpenHouseRequestSRHandler {
    
    private static final String STEP_1 = '1';
    private static final String SUB_STATUS_IN_PROGRESS = 'In Progress';
    
    private static OpenHouseRequestSRHandler instance;
    
    private OpenHouseRequestSRHandler() {}
    
    public static OpenHouseRequestSRHandler getInstance() {
        if(instance == null) {
            instance = new OpenHouseRequestSRHandler();
        }
        return instance;
    }
    
    public void handleNextSteps(Case caseRec){
        // 🔹 0. Step 1: When Next is clicked on Step 1 -> set SubStatus to 'In Progress' and move to Step 2
        if(caseRec.Step__c == STEP_1){
            caseRec.SubStatus__c = SUB_STATUS_IN_PROGRESS;
            ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{caseRec});
            CaseService.getInstance().updateCases(new List<Case>{ new Case(Id = caseRec.Id, SubStatus__c = SUB_STATUS_IN_PROGRESS) });
        }
        // 🔹 1. Step 2 when SalesAgentRequired is Yes & Agent Available is 'No'
        if(caseRec.SalesAgentRequired__c == true && caseRec.AgentAvailable__c == 'No' && caseRec.Step__c == '2'){
            List<Case> listOfCase = new List<Case>();
            ServiceRequestTaskHandler.getInstance().closeAllOpenTasks(new Set<Id>{caseRec.Id});
            caseRec.Step__c = 'Final';
            listOfCase.add(caseRec);
            CaseService.getInstance().updateUnits(listOfCase);
            directCompleteBBM(listOfCase);
        } 
        // 🔹 2. Step 2 when SalesAgentRequired is Yes & Agent Available is 'Yes' -> Progress to Step 3 (Sales Manager)
        else if(caseRec.SalesAgentRequired__c == true && caseRec.AgentAvailable__c == 'Yes' && caseRec.Step__c == '2'){
            ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{caseRec});
            if(caseRec.SalesManager__c != null){
                assignTaskAndCaseToUser(caseRec.Id, caseRec.SalesManager__c);
            }
        } 
        // 🔹 3. Branch B: SalesAgentRequired is false (No Sales Agent needed - Mockup Flow)
        else if(caseRec.SalesAgentRequired__c == false && caseRec.Step__c == '2'){
            List<RequiredItem__c> reqItems = RequiredItemService.getInstance().getRequiredItemsByCaseId(caseRec.Id);
            Boolean hasMockupItem = false;
            if (reqItems != null && !reqItems.isEmpty()) {
                for (RequiredItem__c item : reqItems) {
                    if (item.ItemType__c == 'Mockup') {
                        hasMockupItem = true;
                        break;
                    }
                }
            }
            
            // 🔹 3A. If Mockup is Rejected (MockupRequestApproved__c = 'No') -> Move to Final and complete BBM via existing framework
            if (hasMockupItem && caseRec.MockupRequestApproved__c == 'No') {
                List<Case> listOfCase = new List<Case>();
                ServiceRequestTaskHandler.getInstance().closeAllOpenTasks(new Set<Id>{caseRec.Id});
                caseRec.Step__c = 'Final';
                listOfCase.add(caseRec);
                CaseService.getInstance().updateCases(listOfCase);
                directCompleteBBM(listOfCase);
            } 
            // 🔹 3B. If Mockup is Approved (MockupRequestApproved__c = 'Yes') -> Move to Order 5 (Marketing Team Task)
            else if (hasMockupItem && caseRec.MockupRequestApproved__c == 'Yes') {
                List<Case> listOfCase = new List<Case>();
                ServiceRequestTaskHandler.getInstance().closeAllOpenTasks(new Set<Id>{caseRec.Id});
                caseRec.Step__c = '4'; // Framework (4 + 1 = 5) creates Order 5 Marketing Team Task
                listOfCase.add(caseRec);
                CaseService.getInstance().updateCases(listOfCase);
                ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(listOfCase);
            }
            // 🔹 3C. If No Mockup Item -> Move directly to Final via existing framework
            else {
                ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{caseRec});
            }
        }
        // 🔹 4. Step 5 (Marketing Team Task) completed -> Move to Final and complete BBM via existing framework
        else if(caseRec.Step__c == '5'){
            List<Case> listOfCase = new List<Case>();
            ServiceRequestTaskHandler.getInstance().closeAllOpenTasks(new Set<Id>{caseRec.Id});
            caseRec.Step__c = 'Final';
            listOfCase.add(caseRec);
            CaseService.getInstance().updateCases(listOfCase);
            directCompleteBBM(listOfCase);
        }
        // 🔹 5. Step 3 or Final step completion using standard framework
        else {
            ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{caseRec});
        }
    }
    
    private static void assignTaskAndCaseToUser(Id caseId, Id targetOwnerId) {
        if (caseId == null || targetOwnerId == null) return;
        // 1. Update Case Owner
        CaseService.getInstance().updateCases(new List<Case>{ new Case(Id = caseId, OwnerId = targetOwnerId) });
        // 2. Fetch current/new step task and ensure it stays OPEN for target user
        List<Task> tasksToUpdate = ActivityService.getInstance().fetchLatestOpenTaskOnCase(caseId);
        if (!tasksToUpdate.isEmpty()) {
            for (Task t : tasksToUpdate) {
                t.OwnerId = targetOwnerId;
                t.Status = 'Open';
            }
            ActivityService.getInstance().updateTasks(tasksToUpdate);
        }
    }
    
    public void createFirstTask(List<Case> listOfCases) {
        if(listOfCases == null || listOfCases.isEmpty()) return;
        ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(listOfCases);
    }
    
    public Map<String,Object> validateCaseForNextReview(Case caseRecord) {
        Map<String,Object> response = new Map<String,Object>();
        
        if(caseRecord == null){
            response.put('status','error');
            response.put('message','Invalid Case record.');
            return response;
        }
        
        if(caseRecord.Status == 'Closed'){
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
        
        //Need to move in service class
        Case specificFields = [SELECT Id, SalesAgentRequired__c, AgentAvailable__c, SalesManager__c, AgentEventInviteStatus__c, SubStatus__c, ApprovalStatus__c, MockupRequestApproved__c 
                               FROM Case 
                               WHERE Id = :caseRecord.Id LIMIT 1];
        
        if (caseRecord.SalesAgentRequired__c == null) caseRecord.SalesAgentRequired__c = specificFields.SalesAgentRequired__c;
        if (String.isBlank(caseRecord.AgentAvailable__c)) caseRecord.AgentAvailable__c = specificFields.AgentAvailable__c;
        if (caseRecord.SalesManager__c == null) caseRecord.SalesManager__c = specificFields.SalesManager__c;
        if (String.isBlank(caseRecord.AgentEventInviteStatus__c)) caseRecord.AgentEventInviteStatus__c = specificFields.AgentEventInviteStatus__c;
        if (String.isBlank(caseRecord.SubStatus__c)) caseRecord.SubStatus__c = specificFields.SubStatus__c;
        if (String.isBlank(caseRecord.ApprovalStatus__c)) caseRecord.ApprovalStatus__c = specificFields.ApprovalStatus__c;
        if (String.isBlank(caseRecord.MockupRequestApproved__c)) caseRecord.MockupRequestApproved__c = specificFields.MockupRequestApproved__c;
        
        // 🔹 Validations for Step 2 (when SalesAgentRequired = Yes)
        if(caseRecord.Step__c == '2' && caseRecord.SalesAgentRequired__c == true){
            if(caseRecord.AgentAvailable__c == null){
                response.put('status','error');
                response.put('message','Agent Available is required when Sales Agent Required is Yes.');
                return response;
            }
            if(caseRecord.AgentAvailable__c == 'Yes' && caseRecord.SalesManager__c == null){
                response.put('status','error');
                response.put('message','Please select Sales Manager before completing the task.');
                return response;
            }
        }
        
        // 🔹 Validations for Step 2 (Branch B: when SalesAgentRequired = No / false & Mockup item present)
        List<RequiredItem__c> reqItems = RequiredItemService.getInstance().getRequiredItemsByCaseId(caseRecord.Id);
        Boolean hasMockupItem = false;
        if (reqItems != null && !reqItems.isEmpty()) {
            for (RequiredItem__c item : reqItems) {
                if (item.ItemType__c == 'Mockup') {
                    hasMockupItem = true;
                    break;
                }
            }
        }
        
        if (caseRecord.Step__c == '2' && caseRecord.SalesAgentRequired__c == false) {
            if (hasMockupItem) {
                if (String.isBlank(caseRecord.MockupRequestApproved__c) || 
                    (caseRecord.MockupRequestApproved__c != 'Yes' && caseRecord.MockupRequestApproved__c != 'No')) {
                        response.put('status','error');
                        response.put('message','Mockup review is mandatory. Please select Mockup Request Approved as "Yes" or "No" before completing the task.');
                        return response;
                    }
            }
        }
        
        // 🔹 Validations for Step 3
        if(caseRecord.Step__c == '3' && caseRecord.SalesManager__c != null){
            if (String.isBlank(caseRecord.AgentEventInviteStatus__c) || caseRecord.AgentEventInviteStatus__c == 'Pending') {
                response.put('status','error');
                response.put('message','Please select Agent Event Invite Status before proceeding.');
                return response;
            }
        }
        
        response.put('status','success');
        response.put('message','Validation successful. Processing next step.');
        
        handleNextSteps(caseRecord);
        
        return response;
    }
    
    public static void directCompleteBBM(List<Case> listOfCases){
        ServiceCatalogService servObj = ServiceCatalogService.getInstance();
        Map<Id,ServiceAction__c> caseCatalogVsNextAction  = servObj.getCurrentCaseServiceAction(listOfCases);
        Map<Id,ServiceAction__c> caseCatalogVsCurrentAction = servObj.getCurrentCaseServiceAction(listOfCases);
        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        obj.processCasesAndHandleNextActions(listOfCases, caseCatalogVsNextAction, caseCatalogVsCurrentAction);
        Group bbmQueue = QueueService.getInstance().getGroupByDeveloperNameAndType('Bloom_Broker_Management_BBM', 'Queue');
        if (bbmQueue != null && listOfCases != null && !listOfCases.isEmpty()) {
            List<Case> casesToUpdate = new List<Case>();
            List<Task> tasksToUpdate = new List<Task>();
            Set<Id> caseIds = new Set<Id>();
            
            for (Case c : listOfCases) {
                caseIds.add(c.Id);
                casesToUpdate.add(new Case(Id = c.Id, OwnerId = bbmQueue.Id, PendingWith__c = 'Broker Management'));
            }
            CaseService.getInstance().updateCases(casesToUpdate);
            
            List<Task> openTasks = ActivityService.getInstance().getOpenTasksBywhatIds(caseIds);
            for (Task t : openTasks) {
                t.OwnerId = bbmQueue.Id;
                tasksToUpdate.add(t);
            }
            ActivityService.getInstance().updateTasks(tasksToUpdate);
        }
    }
    
    // Description - Creates a new Case record for Broker Agreement Renewal
    public Case createCaseRecord(SalesOrder__c salesOrderObj, ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin, String typeOfEstablishment) {
        Case newCase = new Case();
        if (salesOrderObj != null) {
            newCase.AccountId = salesOrderObj.Account__c;
            newCase.Project__c = salesOrderObj.Project__c;
            newCase.Unit__c = salesOrderObj.Unit__c;
            newCase.Sales_Order__c = salesOrderObj.Id;
        } else {
            newCase.AccountId = accountId;
            newCase.Unit__c = unitId;
        }
        
        if (sc != null) {
            newCase.ServiceCatalog__c = sc.Id;
            newCase.Type = sc.Category__c;
            if (String.isNotBlank(sc.RecordTypeDevName__c)) {
                newCase.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, sc.RecordTypeDevName__c);
            }
        }
        
        newCase.Status = 'New';
        newCase.Draft__c = true;
        newCase.ApprovalStatus__c = 'Not Approved';
        newCase.Origin = origin;
        newCase.CaseType__c = selectedType;
        newCase.Description = description;
        newCase.Subject = 'Open House Request';
        newCase.TypeofEstablishment__c = typeOfEstablishment;
        
        List<Case> inserted = CaseService.getInstance().insertCaseWithTrigger(new List<Case>{ newCase });
        
        if (!inserted.isEmpty()) {
            Case caseToUpdate = new Case(
                Id = inserted[0].Id,
                ApprovalStatus__c = 'Pending',
                Draft__c = false
            );
            
            CaseService.getInstance().updateCase(caseToUpdate);
            newCase.Id = inserted[0].Id;
        }
        
        return newCase;
    }
}