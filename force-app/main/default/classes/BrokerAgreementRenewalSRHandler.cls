/*****************************************************************************************
Class       : BrokerAgreementRenewalSRHandler
Author      : Swapnil Patil
Description : Handler class for managing Broker Agreement Renewal Service Request lifecycle,
agreement generation, child case creation, and document transfer to Account.
Created Date: 16/07/2026
*****************************************************************************************/
public inherited sharing class BrokerAgreementRenewalSRHandler {
    
    // ===== Static Constants =====
    private static final String BROKER_AGREEMENT_RENEWAL_RT = 'BrokerAgreementRenewal';
    private static final String BROKER_AGREEMENT_RENEWAL_SUB_CATEGORY = 'Broker Agreement Renewal';
    private static final String CASE_DOCUMENT_NAME = 'Broker Agreement - Signed';
    private static final String ACCOUNT_DOCUMENT_NAME = 'Broker Agreement';
    private static final String OBJECT_TYPE_CASE = 'Case';
    private static final String STATUS_NEW = 'New';
    private static final String STATUS_CLOSED = 'Closed';
    private static final String STATUS_PENDING = 'Pending';
    private static final String STATUS_APPROVED = 'Approved';
    private static final String STATUS_NOT_APPROVED = 'Not Approved';
    private static final String RESPONSE_STATUS_SUCCESS = 'success';
    private static final String RESPONSE_STATUS_ERROR = 'error';
    private static final String SUBTYPE_BANK_DETAILS_UPDATE = 'Bank Details Update';
    private static final String SUBTYPE_VAT_DETAILS_UPDATE = 'VAT Details Update';
    private static final String SUBTYPE_LEGAL_DOCUMENTS_UPDATE = 'Legal Documents Update';
    private static final String SUBTYPE_TRADE_LICENSE_EXPIRY_UPDATE = 'Trade License Expiry Update';
    private static final String SUBTYPE_AGENCY_NAME_OR_TYPE_UPDATE = 'Agency Name or Type Update';
    private static final String SUBTYPE_BROKER_AGREEMENT_RENEWAL_COMPLETE = 'Broker Agreement Renewal Complete Details Update';
    private static final String POST_APPROVAL_ACTION_GENERATE_RENEWAL = 'Generate Renewal Agreement';
    private static final String ORIGIN_SYSTEM_GENERATED = 'System Generated';
    private static final String CASE_SUBJECT_RENEWAL = 'Broker Agreement Renewal';
    private static final String SHARE_TYPE_VIEWER = 'V';
    private static final String VISIBILITY_ALL_USERS = 'AllUsers';
    
    private static final List<String> CASE_DOCUMENT_LIST = new List<String>{ CASE_DOCUMENT_NAME };
        private static final List<String> ACCOUNT_DOCUMENT_LIST = new List<String>{ ACCOUNT_DOCUMENT_NAME };
            
            private static BrokerAgreementRenewalSRHandler instance;
    
    // Description - Private constructor to enforce Singleton pattern
    private BrokerAgreementRenewalSRHandler() {}
    
    // Description - Returns single instance of BrokerAgreementRenewalSRHandler
    public static BrokerAgreementRenewalSRHandler getInstance() {
        if (instance == null) {
            instance = new BrokerAgreementRenewalSRHandler();
        }
        return instance;
    }
    
    // Description - Completes current task and triggers creation of next step task
    public void handleNextSteps(Case caseRec) {
        if (caseRec == null) return;
        ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(new List<Case>{ caseRec });
    }
    
    // Description - Creates the initial task for a list of Broker Agreement Renewal cases
    public void createFirstTask(List<Case> listOfCases) {
        if (listOfCases == null || listOfCases.isEmpty()) return;
        ServiceRequestTaskHandler.getInstance().createNewAndCloseCurrentTask(listOfCases);
    }
    
    // Description - Validates and processes a Case for the next review step
    public Map<String, Object> validateCaseForNextReview(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
        
        if (caseRecord == null) {
            response.put('status', RESPONSE_STATUS_ERROR);
            response.put('message', 'Invalid Case record.');
            return response;
        }
        
        if (caseRecord.Status == STATUS_CLOSED) {
            response.put('status', RESPONSE_STATUS_ERROR);
            response.put('message', 'Cannot proceed. Case is already Closed.');
            return response;
        }
        
        if (caseRecord.ServiceCatalog__c == null) {
            response.put('status', RESPONSE_STATUS_ERROR);
            response.put('message', 'Service Catalog is missing.');
            return response;
        }
        
        if (caseRecord.Step__c == null) {
            response.put('status', RESPONSE_STATUS_ERROR);
            response.put('message', 'Step value is missing.');
            return response;
        }
        
        Case latestCase = CaseService.getInstance().getCaseById(caseRecord.Id);
        
        if (latestCase != null && (latestCase.ApprovalStatus__c == STATUS_PENDING || latestCase.ApprovalStatus__c == STATUS_NOT_APPROVED)) {
            latestCase.ApprovalStatus__c = STATUS_APPROVED;
            latestCase.Status = STATUS_CLOSED;
            CaseService.getInstance().updateCases(new List<Case>{ latestCase });
        }
        
        response.put('status', RESPONSE_STATUS_SUCCESS);
        response.put('message', 'Validation successful. Processing next step.');
        
        handleNextSteps(caseRecord);
        
        return response;
    }
    
    // Description - Generates Drawloop broker agreement configuration payload for cases
    public static void generateBrokerAgreement(List<Case> cases) {
        if (cases == null || cases.isEmpty()) {
            return;
        }
        
        //List<DocumentType__c> docGenSetups = DocumentTypeService.getInstance().getActiveDocusignDocumentTypeRecords(OBJECT_TYPE_CASE);
        List<DocumentType__c> docGenSetups = DocumentTypeService.getInstance().getBrokerActiveDocusignDocumentTypeRecords(
            OBJECT_TYPE_CASE,
            BROKER_AGREEMENT_RENEWAL_RT, // 'BrokerAgreementRenewal'
            ACCOUNT_DOCUMENT_NAME        // 'Broker Agreement'
        );
        
        if (docGenSetups == null || docGenSetups.isEmpty()) {
            return;
        }
        
        DocumentType__c docGenSetup = docGenSetups[0];
        Set<Id> caseIds = new Set<Id>();
        
        for (Case cs : cases) {
            if (cs.Id != null) {
                caseIds.add(cs.Id);
            }
        }
        
        if (caseIds.isEmpty()) {
            return;
        }
        
        List<Document__c> docs = DocumentService.getInstance().getDocumentsByNameAndParentIds(new List<String>{ docGenSetup.Type__c }, caseIds, Case.SObjectType);
        Map<Id, Document__c> docMap = new Map<Id, Document__c>();
        
        if (docs != null) {
            for (Document__c doc : docs) {
                docMap.put(doc.Case__c, doc);
            }
        }
        
        List<Case> casesToUpdate = new List<Case>();
        
        for (Case cs : cases) {
            if (!docMap.containsKey(cs.Id)) {
                continue;
            }
            
            Document__c doc = docMap.get(cs.Id);
            String drawloopNextVal = 'SFCase:' + cs.Id + ';SFDocument__c:' + doc.Id + ';DDPId:' + docGenSetup.DocGenPackage__c + ';Deploy:' + docGenSetup.DeliveryOption__c;
            casesToUpdate.add(new Case(Id = cs.Id, Drawloop_Next_1__c = drawloopNextVal));
        }
        
        if (!casesToUpdate.isEmpty()) {
            CaseService.getInstance().updateCaseWithoutTrigger(casesToUpdate);
            System.debug(LoggingLevel.INFO, '[BrokerAgreementRenewalSRHandler.generateBrokerAgreement] Updated Drawloop values for cases: ' + casesToUpdate);
        }
        
    }
    
    // Description - Creates child Broker Agreement Renewal cases for approved parent cases
    public static void createChildCases(List<Case> parentCases) {
        if (parentCases == null || parentCases.isEmpty()) return;
        System.debug(LoggingLevel.INFO, '[BrokerAgreementRenewalSRHandler.createChildCases] Processing parentCases: ' + parentCases);
        
        Id brokerAgreementRenewalRecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, BROKER_AGREEMENT_RENEWAL_RT);
        ServiceCatalog__c sc = ServiceCatalogService.getInstance().getBySubCategory(BROKER_AGREEMENT_RENEWAL_RT, BROKER_AGREEMENT_RENEWAL_SUB_CATEGORY);
        
        List<Case> caseToInsert = new List<Case>();
        
        for (Case cs : parentCases) {
            Boolean isRenewalEligible = (cs.PostApprovalAction__c == POST_APPROVAL_ACTION_GENERATE_RENEWAL &&
                                         (cs.SubType__c == SUBTYPE_BANK_DETAILS_UPDATE || 
                                          cs.SubType__c == SUBTYPE_VAT_DETAILS_UPDATE || 
                                          cs.SubType__c == SUBTYPE_LEGAL_DOCUMENTS_UPDATE ||
                                          cs.SubType__c == SUBTYPE_TRADE_LICENSE_EXPIRY_UPDATE));
            
            Boolean isNameOrTypeUpdate = (cs.SubType__c == SUBTYPE_AGENCY_NAME_OR_TYPE_UPDATE || 
                                          cs.SubType__c == SUBTYPE_BROKER_AGREEMENT_RENEWAL_COMPLETE);
            
            if (isRenewalEligible || isNameOrTypeUpdate) {
                Case newCase = new Case();
                newCase.AccountId = cs.AccountId;
                newCase.RecordTypeId = brokerAgreementRenewalRecordTypeId;
                newCase.Status = STATUS_NEW;
                newCase.Draft__c = true;
                newCase.ParentId = cs.Id;
                newCase.Type = cs.Type;
                if (sc != null) {
                    newCase.ServiceCatalog__c = sc.Id;
                }
                newCase.ApprovalStatus__c = STATUS_NOT_APPROVED;
                newCase.Subject = CASE_SUBJECT_RENEWAL;
                newCase.Origin = ORIGIN_SYSTEM_GENERATED;
                caseToInsert.add(newCase);
            }
        }
        
        CaseService.getInstance().insertCaseWithTrigger(caseToInsert);
        
    }
    
    // Description - Transfers signed agreement documents from Case to Account and extends agreement expiry
    public static void moveSignedAgreementdToAccount(List<Case> cases) {
        if (cases == null || cases.isEmpty()) return;
        DocumentService docService = DocumentService.getInstance();
        List<Account> accountsToUpdate = new List<Account>();
        Set<Id> caseIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> caseDocIds = new Set<Id>();
        
        for (Case cs : cases) {
            if (cs.Id != null) caseIds.add(cs.Id);
            if (cs.AccountId != null) accountIds.add(cs.AccountId);
        }
        
        if (accountIds.isEmpty()) return;
        
        // Update AgreementExpiryDate__c when case approved
        List<Account> accounts = AccountService.getInstance().getAccountByIds(accountIds);
        if (accounts != null && !accounts.isEmpty()) {
            for (Account acc : accounts) {
                Date newExpiryDate;
                newExpiryDate = Date.today().addYears(1);
                accountsToUpdate.add(new Account(
                    Id = acc.Id,
                    AgreementExpiryDate__c = newExpiryDate
                ));
            }
        }
        
        List<Document__c> caseDocs = !caseIds.isEmpty() ? docService.getDocumentsByNameAndParentIds(CASE_DOCUMENT_LIST, caseIds, Case.SObjectType) : new List<Document__c>();
        List<Document__c> accountDocs = !accountIds.isEmpty() ? docService.getDocumentsByNameAndParentIds(ACCOUNT_DOCUMENT_LIST, accountIds, Account.SObjectType) : new List<Document__c>();
        
        Map<Id, Document__c> caseDocByCaseId = new Map<Id, Document__c>();
        Map<Id, Document__c> accountDocByAccountId = new Map<Id, Document__c>();
        
        if (caseDocs != null) {
            for (Document__c doc : caseDocs) {
                caseDocByCaseId.put(doc.Case__c, doc);
                caseDocIds.add(doc.Id);
            }
        }
        
        if (accountDocs != null) {
            for (Document__c doc : accountDocs) {
                accountDocByAccountId.put(doc.Account__c, doc);
            }
        }
        
        List<ContentDocumentLink> caseLinks = !caseDocIds.isEmpty() ? ContentDocumentLinkService.getInstance().getExistingCasesLinks(caseDocIds) : new List<ContentDocumentLink>();
        
        Map<Id, Id> contentDocByCaseDocId = new Map<Id, Id>();
        for (ContentDocumentLink cdl : caseLinks) {
            contentDocByCaseDocId.put(cdl.LinkedEntityId, cdl.ContentDocumentId);
        }
        
        List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();
        
        for (Case cs : cases) {
            Document__c caseDoc = caseDocByCaseId.get(cs.Id);
            Document__c accountDoc = accountDocByAccountId.get(cs.AccountId);
            
            if (caseDoc != null && caseDoc.Id != null) {
                Id contentDocumentId = contentDocByCaseDocId.get(caseDoc.Id);
                if (contentDocumentId != null && accountDoc != null) {
                    linksToInsert.add(new ContentDocumentLink(
                        ContentDocumentId = contentDocumentId,
                        LinkedEntityId = accountDoc.Id,
                        ShareType = SHARE_TYPE_VIEWER,
                        Visibility = VISIBILITY_ALL_USERS
                    ));
                }
            }
        }
        
        ContentDocumentLinkService.getInstance().insertContentDocumentLinkWithTrigger(linksToInsert);
        AccountService.getInstance().updateAccountsWithoutTrigger(accountsToUpdate);
        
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
        
        newCase.Status = STATUS_NEW;
        newCase.Draft__c = true;
        newCase.ApprovalStatus__c = STATUS_NOT_APPROVED;
        newCase.Origin = origin;
        newCase.CaseType__c = selectedType;
        newCase.Description = description;
        newCase.Subject = CASE_SUBJECT_RENEWAL;
        newCase.TypeofEstablishment__c = typeOfEstablishment;
        
        List<Case> inserted = CaseService.getInstance().insertCaseWithTrigger(new List<Case>{ newCase });
        
        if (!inserted.isEmpty()) {
            Case caseToUpdate = new Case(
                Id = inserted[0].Id,
                ApprovalStatus__c = STATUS_PENDING,
                Draft__c = false
            );
            
            CaseService.getInstance().updateCase(caseToUpdate);
            newCase.Id = inserted[0].Id;
        }
        
        return newCase;
    }
}