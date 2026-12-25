/*****************************************************************************************
Class       : BrokerAgencyDetailsUpdateSRHandler
Author      : Swapnil Patil
Description : Handles Broker Agency Service Request lifecycle for Broker App
test Class  : BrokerAgencyDetailsUpdateSRHandlerTest
Created Date: 3/25/2026
*****************************************************************************************/
public inherited sharing class BrokerAgencyDetailsUpdateSRHandler {

    private static final String BROKER_AGENCY_DETAILS_UPDATE = 'BrokerAgencyDetailsUpdate';
    private static final String BROKER_AGENCY_DETAILS_UPDATE_SUBJECT = 'Broker Agency Details Update';
    private static final String NEW_STATUS = 'New';
    private static final String CLOSED_STATUS = 'Closed';
    private static final String REJECTED = 'Rejected';
    private static final String PENDING = 'Pending';
    private static final String NOT_APPROVED = 'Not Approved';
    private static final String PORTAL = 'Portal';
    private static final String APPROVED = 'Approved';
    private static final String STEP_1 = '1';
    private static final String STEP_FINAL = 'Final';

    // SubType Constants
    private static final String SUB_TYPE_TRADE_LICENSE = 'Trade License Expiry Update';
    private static final String SUB_TYPE_COMMERCIAL_LICENSE = 'Commercial License Expiry Update';
    private static final String SUB_TYPE_VAT_DETAILS = 'VAT Details Update';
    private static final String SUB_TYPE_BANK_DETAILS = 'Bank Details Update';
    private static final String SUB_TYPE_AGENCY_ADDRESS = 'Agency Address Update';
    private static final String SUB_TYPE_LEGAL_DOCS = 'Legal Documents Update';

    private static final String DOC_BANK_CONFIRMATION = 'Bank confirmation letter';

    private static BrokerAgencyDetailsUpdateSRHandler instance;

    private BrokerAgencyDetailsUpdateSRHandler() {}

    public static BrokerAgencyDetailsUpdateSRHandler getInstance() { 
        if (instance == null) {
            instance = new BrokerAgencyDetailsUpdateSRHandler();
        }
        return instance;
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

        // Fetch latest Case to avoid stale data
        Case latestCase = CaseService.getInstance().getCaseById(caseRecord.Id);

        // Sub-Type Specific Validations
        if (String.isBlank(latestCase.SubType__c)) {
            response.put('status', 'error');
            response.put('message', System.Label.BAPP_Validation_SubType);
            return response;
        }

        // Manual Approval Status Check
        if ((latestCase.ApprovalStatus__c == PENDING || latestCase.ApprovalStatus__c == NOT_APPROVED) && (latestCase.Step__c == STEP_1 || latestCase.Step__c == STEP_FINAL)) {
            response.put('status', 'error');
            response.put('message', System.Label.BAPP_Validation_Approval_Status);
            return response;
        }

        if (latestCase.ApprovalStatus__c == REJECTED) {
                if (latestCase.Step__c == '2') {
                    handleNextSteps(latestCase); 
                } else {
                    directcompleteBBM(new List<Case>{ latestCase });
                }
            response.put('status', 'success');
            response.put('message', System.Label.BAPP_Message_Case_Rejection);
            return response;
        }

        List<String> missingFields = new List<String>();
        if (latestCase.Origin != PORTAL) {
            if (latestCase.SubType__c == SUB_TYPE_TRADE_LICENSE) {
                if (latestCase.TradeLicenseExpiryDate__c == null) missingFields.add('Trade License Expiry Date');
            } else if (latestCase.SubType__c == SUB_TYPE_COMMERCIAL_LICENSE) {
                if (latestCase.CommercialLicenseExpiryDate__c == null) missingFields.add('Commercial License Expiry Date');
            } else if (latestCase.SubType__c == SUB_TYPE_VAT_DETAILS) {
                if (latestCase.IsVATRegistered__c == null) {
                    missingFields.add('Is VAT Registered');
                } else {
                    if (latestCase.IsVATRegistered__c == true && String.isBlank(latestCase.TaxRegistrationNumber__c)) {
                        missingFields.add('Tax Registration Number');
                    } else if (latestCase.IsVATRegistered__c == false && latestCase.VATUndertakingIssue_Date__c == null) {
                        missingFields.add('VAT Undertaking Issue Date');
                    }
                }
            } else if (latestCase.SubType__c == SUB_TYPE_BANK_DETAILS) {
                if (String.isBlank(latestCase.BankName__c)) missingFields.add('Bank Name');
                if (String.isBlank(latestCase.AccountNumber__c)) missingFields.add('Account Number');
                if (String.isBlank(latestCase.BankAddress__c)) missingFields.add('Bank Address');
                if (String.isBlank(latestCase.IBANNumber__c)) missingFields.add('IBAN Number');
                if (String.isBlank(latestCase.SwiftCode__c)) missingFields.add('Swift Code');
            } else if (latestCase.SubType__c == SUB_TYPE_AGENCY_ADDRESS) {
                if (String.isBlank(latestCase.PhoneNumber__c)) missingFields.add('Phone Number');
                if (String.isBlank(latestCase.Address1__c)) missingFields.add('Address Line 1');
            }
        }

        if (!missingFields.isEmpty()) {
            response.put('status', 'error');
            response.put('message', 'Please populate the following required fields: ' + String.join(missingFields, ', ') + '.');
            return response;
        }

        // Document Upload Validations
        if (latestCase.SubType__c == SUB_TYPE_BANK_DETAILS) {
            List<Document__c> caseDocs = DocumentService.getInstance().getDocumentsByParentIds(new Set<Id>{ latestCase.Id }, Case.SObjectType);
            Boolean hasBankLetter = false;
            for (Document__c doc : caseDocs) {
                if (doc.Document_Name__c == DOC_BANK_CONFIRMATION && doc.ContentDocumentId__c != null) {
                    hasBankLetter = true;
                    break;
                }
            }
            if (!hasBankLetter) {
                response.put('status', 'error');
                response.put('message', System.Label.BAPP_Validation_Bank_Confirmation);
                return response;
            }
        } else if (latestCase.SubType__c == SUB_TYPE_LEGAL_DOCS) {
            List<Document__c> caseDocs = DocumentService.getInstance().getDocumentsByParentIds(new Set<Id>{ latestCase.Id }, Case.SObjectType);
            Boolean hasAtLeastOneDoc = false;
            for (Document__c doc : caseDocs) {
                if (doc.ContentDocumentId__c != null) {
                    hasAtLeastOneDoc = true;
                    break;
                }
            }
            if (!hasAtLeastOneDoc) {
                response.put('status', 'error');
                response.put('message', System.Label.BAPP_Validation_Legal_Documents);
                return response;
            }
        }

        // Update Approval Status on final step
        if (latestCase.ApprovalStatus__c == PENDING && (latestCase.Step__c == STEP_1 || latestCase.Step__c == STEP_FINAL)) {
            latestCase.ApprovalStatus__c = APPROVED;
        }

        CaseService.getInstance().updateCase(latestCase);

        // Complete task without creating next task if Step == '1' or 'Final'
        if (latestCase.Step__c == STEP_1 || latestCase.Step__c == STEP_FINAL) {
            directcompleteBBM(new List<Case>{ latestCase });
        } else {
            handleNextSteps(latestCase);
        }

        response.put('status', 'success');
        response.put('message', System.Label.BAPP_Success_Case_Approved);
        return response;
    }

    @TestVisible
    private static void directcompleteBBM(List<Case> listOfCases) {
        ServiceCatalogService servObj = ServiceCatalogService.getInstance();
        Map<Id, ServiceAction__c> caseCatalogVsNextAction = new Map<Id, ServiceAction__c>();
        Map<Id, ServiceAction__c> caseCatalogVsCurrentAction = servObj.getCurrentCaseServiceAction(listOfCases);

        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        obj.processCasesAndHandleNextActions(listOfCases, caseCatalogVsNextAction, caseCatalogVsCurrentAction);
    }

    public void handleNextSteps(Case caseRec) {
        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        obj.createNewAndCloseCurrentTask(new List<Case>{ caseRec });
    }

    public void createFirstTask(List<Case> listOfCases) {
        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        obj.createNewAndCloseCurrentTask(listOfCases);
    }

    // Clean method without SalesOrder dependency (for Broker Service Request)
    public Case createCaseRecord(ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin, String typeOfEstablishment, Boolean stopEmailsToCustomer) {
        Case newCase = new Case();
        newCase.AccountId = accountId;
        newCase.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, sc.RecordTypeDevName__c);
        newCase.Unit__c = unitId;
        newCase.Status = NEW_STATUS;
        newCase.Draft__c = false;
        newCase.ApprovalStatus__c = PENDING;
        newCase.Origin = origin;
        newCase.ServiceCatalog__c = sc.Id;
        newCase.CaseType__c = selectedType;
        newCase.Description = description;
        newCase.Type = sc.Category__c;
        newCase.Subject = BROKER_AGENCY_DETAILS_UPDATE_SUBJECT;
        newCase.TypeofEstablishment__c = typeOfEstablishment;
        newCase.StopEmailsToCustomer__c = stopEmailsToCustomer;

        List<Case> inserted = CaseService.getInstance().insertCaseWithTrigger(new List<Case>{ newCase });
        return inserted[0];
    }

    // Overloaded clean method without stopEmailsToCustomer (7 parameters)
    public Case createCaseRecord(ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin, String typeOfEstablishment) {
        return createCaseRecord(sc, accountId, unitId, selectedType, description, origin, typeOfEstablishment, false);
    }
}