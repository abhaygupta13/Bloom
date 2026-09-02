public class OpenHouseRequestSRHandler {
    
    private static OpenHouseRequestSRHandler instance;
    
    private OpenHouseRequestSRHandler() {}
    
    public static OpenHouseRequestSRHandler getInstance() {
        if(instance == null) {
            instance = new OpenHouseRequestSRHandler();
        }
        return instance;
    }
    
    public void handleNextSteps(Case caseRec){
        // 🔹 1. Step 2 when SalesAgentRequired is Yes & Agent Available is 'No'
        if(caseRec.SalesAgentRequired__c == true && caseRec.AgentAvailable__c == 'No' && caseRec.Step__c == '2'){
            List<Case> listOfCase = new List<Case>();
            List<Task> openTasks = [SELECT Id, Status FROM Task WHERE WhatId = :caseRec.Id AND Status != 'Closed'];
            if (!openTasks.isEmpty()) {
                for (Task t : openTasks) {
                    t.Status = 'Closed';
                }
                ActivityService.getInstance().updateTasks(openTasks);
            }
            
            caseRec.Step__c = 'Final';
            listOfCase.add(caseRec);
            CaseService.getInstance().updateUnits(listOfCase);
            directCompleteBBM(listOfCase);
            
            assignFinalTaskAndCaseToBBM(caseRec.Id);
        } 
        // 🔹 2. Step 2 when SalesAgentRequired is Yes & Agent Available is 'Yes' -> Assign to SalesManager__c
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

            // 🔹 If Mockup is Rejected by Sales Head Team -> Close Step 2, Move to Final, Assign to BBM Queue
            if (hasMockupItem && caseRec.SubStatus__c == 'Rejected by Sales Head Team') {
                List<Case> listOfCase = new List<Case>();
                List<Task> openTasks = [SELECT Id, Status FROM Task WHERE WhatId = :caseRec.Id AND Status != 'Closed'];
                if (!openTasks.isEmpty()) {
                    for (Task t : openTasks) {
                        t.Status = 'Closed';
                    }
                    ActivityService.getInstance().updateTasks(openTasks);
                }
                
                caseRec.Step__c = 'Final';
                caseRec.SubStatus__c = 'Rejected by Sales Head Team';
                listOfCase.add(caseRec);
                CaseService.getInstance().updateCases(listOfCase);
                
                assignFinalTaskAndCaseToBBM(caseRec.Id);
            } 
            else {
                ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{caseRec});
                Case freshCase = CaseService.getInstance().getCaseById(caseRec.Id);
                if(freshCase != null && freshCase.Status != 'Closed' && freshCase.Step__c == 'Final'){
                    assignFinalTaskAndCaseToBBM(caseRec.Id);
                }
            }
        }
        // 🔹 4. Step 3 or Final step completion using standard framework
        else {
            ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{caseRec});
            Case freshCase = CaseService.getInstance().getCaseById(caseRec.Id);
            if(freshCase != null && freshCase.Status != 'Closed' && freshCase.Step__c == 'Final'){
                assignFinalTaskAndCaseToBBM(caseRec.Id);
            }
        }
    }
    
    private static void assignTaskAndCaseToUser(Id caseId, Id targetOwnerId) {
        if (caseId == null || targetOwnerId == null) return;
        
        // 1. Update Case Owner
        CaseService.getInstance().updateCases(new List<Case>{ new Case(Id = caseId, OwnerId = targetOwnerId) });
        
        // 2. Fetch current/new step task and ensure it stays OPEN for target user
        List<Task> tasksToUpdate = [
            SELECT Id, Status, OwnerId 
            FROM Task 
            WHERE WhatId = :caseId 
            AND (SubType__c = 'Sales Agent Task' OR Status = 'Open')
            ORDER BY LastModifiedDate DESC LIMIT 1
        ];
        
        if (!tasksToUpdate.isEmpty()) {
            for (Task t : tasksToUpdate) {
                t.OwnerId = targetOwnerId;
                t.Status = 'Open';
            }
            ActivityService.getInstance().updateTasks(tasksToUpdate);
        }
    }
    
    private static void assignFinalTaskAndCaseToBBM(Id caseId) {
        if (caseId == null) return;
        
        Case updatedCase = CaseService.getInstance().getCaseById(caseId);
        Group bbmQueue = QueueService.getInstance().getGroupByDeveloperNameAndType('Bloom_Broker_Management_BBM', 'Queue');
        
        if (updatedCase != null && updatedCase.Step__c == 'Final' && updatedCase.Status != 'Closed' && bbmQueue != null) {
            assignTaskAndCaseToUser(caseId, bbmQueue.Id);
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
        
        Case specificFields = [SELECT Id, SalesAgentRequired__c, AgentAvailable__c, SalesManager__c, AgentEventInviteStatus__c, SubStatus__c, ApprovalStatus__c 
                               FROM Case 
                               WHERE Id = :caseRecord.Id LIMIT 1];
        
        caseRecord.SalesAgentRequired__c = specificFields.SalesAgentRequired__c;
        caseRecord.AgentAvailable__c = specificFields.AgentAvailable__c;
        caseRecord.SalesManager__c = specificFields.SalesManager__c;
        caseRecord.AgentEventInviteStatus__c = specificFields.AgentEventInviteStatus__c;
        caseRecord.SubStatus__c = specificFields.SubStatus__c;
        caseRecord.ApprovalStatus__c = specificFields.ApprovalStatus__c;
        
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
                if (caseRecord.SubStatus__c != 'Approved by Sales Head Team' && caseRecord.SubStatus__c != 'Rejected by Sales Head Team') {
                    response.put('status','error');
                    response.put('message','Please select Sub Status as "Approved by Sales Head Team" or "Rejected by Sales Head Team" before completing the task.');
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
        system.debug('listOfCases-->'+listOfCases);
        ServiceCatalogService servObj = ServiceCatalogService.getInstance();
        Map<Id,ServiceAction__c> caseCatalogVsNextAction  = servObj.getCurrentCaseServiceAction(listOfCases);
        Map<Id,ServiceAction__c> caseCatalogVsCurrentAction = servObj.getCurrentCaseServiceAction(listOfCases);
        
        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        system.debug('listOfCases-->'+listOfCases);
        system.debug('caseCatalogVsNextAction-->'+caseCatalogVsNextAction);
        system.debug('caseCatalogVsCurrentAction-->'+caseCatalogVsCurrentAction);
        obj.processCasesAndHandleNextActions(listOfCases, caseCatalogVsNextAction, caseCatalogVsCurrentAction);
    }
}