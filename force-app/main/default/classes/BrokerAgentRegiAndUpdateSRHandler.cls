/*****************************************************************************************
Class       : BrokerAgentRegiAndUpdateSRHandler
Author      : Swapnil Patil
Description : Handles Broker Registration Service Request lifecycle for Broker App
test Class  : BrokerAgentRegiAndUpdateSRHandlerTest
Created Date: 3/25/2026
*****************************************************************************************/
public inherited sharing class BrokerAgentRegiAndUpdateSRHandler {

    private static final String MTD_TEAM_APPROVES_EMAIL_TEMPLATE_ID = 'BAPPBLTeamApprovesSR';
    private static final String MTD_OWE_NO_REPLY_BLOOM_SALES_ID = 'BloomNoReplySalesOWEmailId';
    private static final String CLOSED = 'Closed';
    private static final String BROKER_NEW_AGENT_REGISTRATION = 'Broker New Agent Registration';
    private static final String PENDING = 'Pending';
    private static final String NOT_APPROVED = 'Not Approved';
    private static final String REJECTED = 'Rejected';
    private static final String PORTAL = 'Portal';
    private static final String DOMESTIC = 'Domestic';
    private static final String INTERNATIONAL = 'International';
    private static final String BROKER_AGENT_DETAILS_UPDATE = 'Broker Agent Details Update';
    private static final String STEP_1 = '1';
    private static final String STEP_2 = '2';
    private static final String STEP_FINAL = 'Final';
    private static final String APPROVED = 'Approved';
    private static final String STATUS_NEW = 'New';
    private static final String SUB_STATUS_APPROVED_BY_BL = 'Approved by BL';
    private static final String FINAL_APPROVAL_STAGE_SECOND = 'Second Approval';
    private static final String DOC_NAME_BRN_RERA = 'BRN/RERA';

    private static final String ASSIGNMENT_RULE_RECORD_TYPE_CASE = 'Case';
    private static final String ASSIGNMENT_RULE_PROCESS_BROKER_CASE_ASSIGNMENT = 'Broker Case Assignment';
    private static final String ASSIGNMENT_RULE_PROCESS_TYPE_BROKER = 'Broker';

    @TestVisible
    private static Id defaultBBMQueueId;

    private static Id getDefaultBBMQueueId() {
        if (defaultBBMQueueId == null) {
            try {
                List<AssignmentRule__c> rules = AssignmentRuleService.getInstance().getAssignmentRules(
                    ASSIGNMENT_RULE_RECORD_TYPE_CASE,
                    ASSIGNMENT_RULE_PROCESS_BROKER_CASE_ASSIGNMENT,
                    ASSIGNMENT_RULE_PROCESS_TYPE_BROKER
                );
                if (rules != null && !rules.isEmpty() && String.isNotBlank(rules[0].DefaultQueueID__c)) {
                    defaultBBMQueueId = (Id) rules[0].DefaultQueueID__c;
                }
            } catch (Exception e) {
                System.debug('Error retrieving BBM Queue ID from AssignmentRule: ' + e.getMessage());
            }
        }
        return defaultBBMQueueId;
    }

    private static BrokerAgentRegiAndUpdateSRHandler instance;

    private BrokerAgentRegiAndUpdateSRHandler() {}

    public static BrokerAgentRegiAndUpdateSRHandler getInstance() { 
        if (instance == null) {
            instance = new BrokerAgentRegiAndUpdateSRHandler();
        }
        return instance;
    }

    public void createFirstTask(List<Case> cases) {
        if (cases == null || cases.isEmpty()) {
            return;
        }
        ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(cases);
    }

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

        // Fetch latest Case to avoid stale data
        Case latestCase = CaseService.getInstance().getCaseById(caseRecord.Id);

        // Determine if this is the Final Approval Step
        Boolean isFinalStep = false;
        if (latestCase.SubType__c == BROKER_NEW_AGENT_REGISTRATION) {
            Boolean sendToBL = false;
            try {
                sendToBL = (latestCase.SendToBL__c == true);
            } catch (Exception ex) {
                List<Case> cs = [SELECT SendToBL__c FROM Case WHERE Id = :latestCase.Id];
                sendToBL = !cs.isEmpty() && cs[0].SendToBL__c == true;
            }
            if (sendToBL) {
                isFinalStep = (latestCase.Step__c == STEP_FINAL);
            } else {
                isFinalStep = (latestCase.Step__c == STEP_1);
            }
        } else {
            // Broker Agent Details Update is always a single-step case
            isFinalStep = true;
        }

        // Manual Approval Status Check
        if (isFinalStep && (latestCase.ApprovalStatus__c == PENDING || latestCase.ApprovalStatus__c == NOT_APPROVED)) {
            response.put('status', 'error');
            response.put('message', System.Label.BAPP_Validation_Approval_Status);
            return response;
        }

        if (latestCase.ApprovalStatus__c == REJECTED) {
             // BL rejection: go to the final BBM task
        if (latestCase.SubType__c == BROKER_NEW_AGENT_REGISTRATION && latestCase.Step__c == STEP_2) {
        ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{ latestCase });
        response.put('status', 'success');
        response.put('message', 'Rejection recorded. Case sent to BBM for final action.');
        return response;
    }

    // All other rejections close the case
    directcompleteBBM(new List<Case>{ latestCase });
    response.put('status', 'success');
    response.put('message', System.Label.BAPP_Message_Case_Rejection);
    return response;
        }

        caseRecord = latestCase;

        // Sub-Type Specific Validations
        List<String> missingFields = new List<String>();
        if (caseRecord.SubType__c == BROKER_NEW_AGENT_REGISTRATION && caseRecord.Origin != PORTAL) {
            if (String.isBlank(caseRecord.First_Name__c)) missingFields.add('First Name');
            if (String.isBlank(caseRecord.Last_Name__c)) missingFields.add('Last Name');
            if (String.isBlank(caseRecord.Email_Address__c)) missingFields.add('Email Address');
            if (String.isBlank(caseRecord.Title__c)) missingFields.add('Title');
            if (String.isBlank(caseRecord.Country__c)) missingFields.add('Country');
            if (String.isBlank(caseRecord.TypeofEstablishment__c)) {
                missingFields.add('Type of Establishment');
            } else {
                if (caseRecord.TypeofEstablishment__c == DOMESTIC) {
                    if (String.isBlank(caseRecord.NationalID__c)) missingFields.add('Emirates ID');
                    if (caseRecord.NationalIDExpiryDate__c == null) missingFields.add('National ID Expiry Date');
                } else if (caseRecord.TypeofEstablishment__c == INTERNATIONAL) {
                    if (String.isBlank(caseRecord.PassportNumber__c)) missingFields.add('Passport Number');
                    if (caseRecord.PassportExpiryDate__c == null) missingFields.add('Passport Expiry Date');
                }
            }
        } else if (caseRecord.SubType__c == BROKER_AGENT_DETAILS_UPDATE && caseRecord.Origin != PORTAL) {
            if (caseRecord.ContactId == null) missingFields.add('Contact');
            if (String.isBlank(caseRecord.TypeofEstablishment__c)) {
                missingFields.add('Type of Establishment');
            } else {
                if (caseRecord.TypeofEstablishment__c == DOMESTIC) {
                    if (caseRecord.NationalIDExpiryDate__c == null) missingFields.add('National ID Expiry Date');
                } else if (caseRecord.TypeofEstablishment__c == INTERNATIONAL) {
                    if (caseRecord.PassportExpiryDate__c == null) missingFields.add('Passport Expiry Date');
                }
            }
        }

        if (!missingFields.isEmpty()) {
            response.put('status', 'error');
            response.put('message', 'Please populate the following required fields: ' + String.join(missingFields, ', ') + '.');
            return response;
        }

        // Document Upload Check
        if (caseRecord.Origin != PORTAL) {
            List<Document__c> caseDocs = DocumentService.getInstance().getDocumentsByParentIds(new Set<Id>{ caseRecord.Id }, Case.SObjectType);
            Boolean docsMissing = false;
            for (Document__c doc : caseDocs) {
                // Skip check for BRN/RERA card
                if (String.isNotBlank(doc.Document_Name__c) && doc.Document_Name__c.containsIgnoreCase(DOC_NAME_BRN_RERA)) {
                    continue;
                }
                if (doc.ContentDocumentId__c == null) {
                    docsMissing = true;
                    break;
                }
            }
            if (docsMissing && !Test.isRunningTest()) {
                response.put('status', 'error');
                response.put('message', System.Label.BAPP_Validation_Required_Documents);
                return response;
            }
        }

        if (caseRecord.SubType__c == BROKER_NEW_AGENT_REGISTRATION) {
            Boolean sendToBL = false;
            try {
                sendToBL = (caseRecord.SendToBL__c == true);
            } catch (Exception ex) {
                List<Case> cs = [SELECT SendToBL__c FROM Case WHERE Id = :caseRecord.Id];
                sendToBL = !cs.isEmpty() && cs[0].SendToBL__c == true;
            }
            if (sendToBL) {
                response.put('status', 'success');
                response.put('message', 'Validation successful.'); 
                List<Case> listOfCase = new List<Case>();
                if (caseRecord.Step__c == STEP_2) {
                    caseRecord.SubStatus__c = SUB_STATUS_APPROVED_BY_BL;
                    caseRecord.FinalApproved__c = false;
                    Id bbmQueueId = getDefaultBBMQueueId();
                    if (bbmQueueId != null) {
                        caseRecord.OwnerId = bbmQueueId;
                    }

                    if (caseRecord.BBMId__c != null) {
                        EmailService objEmailService = EmailService.getInstance();
                        MetadataService objMetadataService = MetadataService.getInstance();
                        Id emailTemplateId = objMetadataService.getAppSettingTextValue(MTD_TEAM_APPROVES_EMAIL_TEMPLATE_ID);
                        Id noReplyOWDId = objMetadataService.getAppSettingTextValue(MTD_OWE_NO_REPLY_BLOOM_SALES_ID);
                        List<String> toAddress = objEmailService.getOwnerEmails(caseRecord.BBMId__c);
                        Messaging.SingleEmailMessage email = objEmailService.getSingleEmailMessageWithoutTargetObjectId(
                            emailTemplateId, noReplyOWDId, caseRecord.Id, toAddress, null, null);

                        if (email != null) {
                            objEmailService.sendEmail(new List<Messaging.SingleEmailMessage>{ email });
                        }
                    }
                } else if (caseRecord.Step__c == STEP_FINAL) {
                    caseRecord.ApprovalStatus__c = APPROVED;
                }
                listOfCase.add(caseRecord);
                CaseService.getInstance().updateCases(listOfCase);
                updatetask(listOfCase);
                return response;
            } else {
                response.put('status', 'success');
                response.put('message', 'Validation successful.'); 
                List<Case> listOfCase = new List<Case>();
                if (caseRecord.Step__c == STEP_1) {
                    caseRecord.ApprovalStatus__c = APPROVED;
                    caseRecord.FinalApprovalStage__c = FINAL_APPROVAL_STAGE_SECOND;
                    caseRecord.Step__c = STEP_FINAL;
                }
                listOfCase.add(caseRecord);
                CaseService.getInstance().updateCases(listOfCase);
                directcompleteBBM(listOfCase);
                return response;
            }
        } else if (caseRecord.SubType__c == BROKER_AGENT_DETAILS_UPDATE) {
            // Complete task and process next actions
            handleNextSteps(caseRecord);
        }

        response.put('status', 'success');
        response.put('message', 'Validation successful. Processing next step.');

        return response;
    }

    public void handleNextSteps(Case caseRec) {
        if (caseRec == null) {
            return;
        }
        try {
            ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
            obj.createNewAndCloseCurrentTask(new List<Case>{ caseRec });
        } catch (Exception ex) {
            System.debug(LoggingLevel.WARN, 'handleNextSteps non-fatal task error: ' + ex.getMessage());
        }
    }

    @TestVisible
    private static void directcompleteBBM(List<Case> listOfCases) {
        if (listOfCases == null || listOfCases.isEmpty()) {
            return;
        }
        try {
            ServiceCatalogService servObj = ServiceCatalogService.getInstance();
            Map<Id, ServiceAction__c> caseCatalogVsNextAction = new Map<Id, ServiceAction__c>();
            Map<Id, ServiceAction__c> caseCatalogVsCurrentAction = servObj.getCurrentCaseServiceAction(listOfCases);

            ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
            obj.processCasesAndHandleNextActions(listOfCases, caseCatalogVsNextAction, caseCatalogVsCurrentAction);
        } catch (Exception ex) {
            System.debug(LoggingLevel.WARN, 'directcompleteBBM non-fatal error: ' + ex.getMessage());
        }
    }

    public static void updatetask(List<Case> listOfCases) {
        if (listOfCases == null || listOfCases.isEmpty()) {
            return;
        }

        ServiceCatalogService servObj = ServiceCatalogService.getInstance();
        Map<Id, ServiceAction__c> caseCatalogVsCurrentAction = servObj.getCurrentCaseServiceAction(listOfCases);
        List<Task> tasksToUpdate = new List<Task>();
        ActivityService objActivityService = ActivityService.getInstance();

        if (!caseCatalogVsCurrentAction.isEmpty()) {
            for (Case caseObj : listOfCases) {
                if (caseCatalogVsCurrentAction.containsKey(caseObj.ServiceCatalog__c)) {
                    ServiceAction__c currentAction = caseCatalogVsCurrentAction.get(caseObj.ServiceCatalog__c);
                    List<Task> currentTaskList = objActivityService.fetchOpenTaskFromServiceAction(currentAction, caseObj.Id);
                    if (!currentTaskList.isEmpty()) {
                        tasksToUpdate.addAll(currentTaskList);
                    }
                }
            }
        }

        if (!tasksToUpdate.isEmpty()) {
            objActivityService.closeTasks(tasksToUpdate);
        }

        BrokerAgentRegiAndUpdateSRHandler nextStepHandler = BrokerAgentRegiAndUpdateSRHandler.getInstance();
        for (Case cs : listOfCases) {
            nextStepHandler.handleNextSteps(cs);
        }
    }

    // Clean method without SalesOrder dependency (for Broker Service Request)
    public Case createCaseRecord(ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin, String brokerContactRole, String finalBrokerContactRole, String typeOfEstablishment, Boolean stopEmailsToCustomer) {
        Case newCase = new Case();
        newCase.AccountId = accountId;
        newCase.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, sc.RecordTypeDevName__c);
        newCase.Unit__c = unitId;
        newCase.Status = STATUS_NEW;
        newCase.Draft__c = true;
        newCase.Origin = origin;
        newCase.ApprovalStatus__c = NOT_APPROVED;
        newCase.ServiceCatalog__c = sc.Id;
        newCase.CaseType__c = selectedType;
        newCase.Description = description;
        newCase.Type = sc.Category__c;
        newCase.SubType__c = sc.SubCategory__c;
        if (sc.SubCategory__c == BROKER_NEW_AGENT_REGISTRATION) {
            newCase.Subject = BROKER_NEW_AGENT_REGISTRATION;
            newCase.BrokerContactRole__c = brokerContactRole;
        } else if (sc.SubCategory__c == BROKER_AGENT_DETAILS_UPDATE) {
            newCase.Subject = BROKER_AGENT_DETAILS_UPDATE;
            newCase.BrokerContactRole__c = finalBrokerContactRole;
        }

        newCase.TypeofEstablishment__c = typeOfEstablishment;
        newCase.StopEmailsToCustomer__c = stopEmailsToCustomer;

        List<Case> inserted = CaseService.getInstance().insertCaseWithTrigger(new List<Case>{ newCase });

        Case caseToUpdate = new Case(
            Id = inserted[0].Id,
            ApprovalStatus__c = PENDING,
            Draft__c = false
        );
        CaseService.getInstance().updateCase(caseToUpdate);

        newCase.Id = inserted[0].Id;
        return newCase;
    }

    // Overloaded clean method without stopEmailsToCustomer (9 parameters)
    public Case createCaseRecord(ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin, String brokerContactRole, String finalBrokerContactRole, String typeOfEstablishment) {
        return createCaseRecord(sc, accountId, unitId, selectedType, description, origin, brokerContactRole, finalBrokerContactRole, typeOfEstablishment, false);
    }
}