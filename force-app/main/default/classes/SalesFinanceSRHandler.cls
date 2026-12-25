/*****************************************************************************************
Class       : SalesFinanceSRHandler
Author      : Samiksha Mahajan
Description : 
test Class  : SalesFinanceSRHandlerTest
Created Date: 16-Oct-2026
*****************************************************************************************/

public inherited sharing class SalesFinanceSRHandler {

    private static final String SALES_FINANCE_REQUEST_RT = 'Sales_Finance_Request';
     private static final String MTD_OWE_NO_REPLY_BLOOM_SALES_ID { get { return 'BloomNoReplySalesOWEmailId'; } }
    private static final string MTD_NEW_SERVICE_REQUEST_ACKNOWLEDGEMENT_EMAIL_TEMPLATE_ID { get { return 'NewServiceRequestAssignmentId'; } }
    private static final string INSTALLMENT_POSTPONEMENT_EMAIL_TEMPLATE_ID { get { return 'InstallmentPostponementEmailTemplateId'; } }
 public static final List<String> requiredDocNames = new List<String>{'Approval Email'};
    private static SalesFinanceSRHandler instance;

    private SalesFinanceSRHandler() {
    }

    public static SalesFinanceSRHandler getInstance() {
        if (instance == null) {
            instance = new SalesFinanceSRHandler();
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
        response.put('message', 'Invalid Case ID.');
        return response;
    }

    if (caseRecord.OwnerId != null &&
        caseRecord.OwnerId.getSObjectType() == Group.SObjectType) {
        response.put('status', 'error');
        response.put('message','Please assign the case to yourself before proceeding.');
        return response;
    }
        // Validate attachment only when Case Step is 1
    if (caseRecord.Step__c == '1') {
        if(caseRecord.Cheque_Deposit_Type__c == null){
        response.put('status', 'error');
        response.put('message', 'Please select the Cheque Deposit Type');
        return response;
        }
        
        List<Document__c> approvalEmailDocs = DocumentService.getInstance().getDocumentsByNameAndParentIds(requiredDocNames, new Set<Id>{ caseRecord.Id }, Case.SObjectType);
        Set<Id> approvalEmailDocIds = new Set<Id>{approvalEmailDocs[0].Id};
        List<ContentDocumentLink> attachments = ContentDocumentLinkService.getInstance().getExistingCasesLinks(approvalEmailDocIds);
        if (attachments.isEmpty()) {
        response.put('status', 'error');
        response.put('message', 'Please attach the Approval Email document.');
        return response;
       }
    
        // Validation 2: At least one Case Installment must be selected
    List<CaseInstallment__c> selectedInstallments = CaseInstallmentService.getInstance().getInstallmentsToBeDeposited(caseRecord.Id);
    if (selectedInstallments.isEmpty()) {
        response.put('status', 'error');
        response.put('message','Please select at least one installment to be deposited.');
        return response;
       }
    }
    ServiceRequestTaskHandler obj =ServiceRequestTaskHandler.getInstance();
    obj.createNewAndCloseCurrentTask(new List<Case>{caseRecord});
    response.put('status', 'success');
    response.put('message', 'Case validation completed successfully.');
    return response;
}
        
     public Case createCaseRecord(SalesOrder__c salesOrderObj, ServiceCatalog__c sc, String accountId, String unitId, String selectedType, String description, String origin, Boolean stopEmailsToCustomer) {
        AccountService accService = AccountService.getInstance();
      
        Case newCase = new Case();
        newCase.AccountId = salesOrderObj != null ? salesOrderObj.Account__c : accountId;
        newCase.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, sc.RecordTypeDevName__c);
        newCase.Unit__c = salesOrderObj != null ? salesOrderObj.Unit__c : unitId;
        newCase.Status = 'New';
        newCase.Origin = origin;
        newCase.ServiceCatalog__c = sc.Id;
        newCase.CaseType__c = selectedType;
        newCase.Description = description;
        
        if (salesOrderObj != null) {
            newCase.Subject = 'Cheque Deposit-'+ salesOrderObj.Account__r.Name +'-'+ salesOrderObj.Unit__r.Name;
            newCase.ContactId = accService.getRelatedContact(salesOrderObj.Account__r.Id);
            newCase.CustomerName__c = accService.getRelatedContactName(salesOrderObj.Account__r.Id);
            newCase.Sales_Order__c = salesOrderObj.Id;
            newCase.RequesterContactNumber__c = salesOrderObj.Account__r.isPersonAccount ? salesOrderObj.Account__r.PersonMobilePhone : null;
        }
        newCase.StopEmailsToCustomer__c = stopEmailsToCustomer;
        System.debug('newCase :::::'+newCase);
        System.debug('newCase :::::'+newCase.Sales_Order__c);

        CaseService caseServiceObj = CaseService.getInstance();
        newCase = caseServiceObj.insertCase(newCase);

        return newCase; 
    } 
    
    
 //Logic to add CaseInstallments based on Installment lines on related Sales order
    public  void createCaseInstallments(List<Case> listOfCases) {
        
        Set<Id> salesOrderIds = new Set<Id>();
        Map<Id, List<InstallmentLines__c>> orderVsInstallmentLines = new Map<Id, List<InstallmentLines__c>>(); 
        List<CaseInstallment__c> caseInstallmentToCreate = new List<CaseInstallment__c>();
        InstallmentLineService servObj = InstallmentLineService.getInstance();
        
        // Step 1: Filter cases with valid SalesOrder and ServiceCatalog and collect SalesOrder IDs
        for (Case caseObj : listOfCases) {
            if (caseObj.Sales_Order__c != null && caseObj.ServiceCatalog__c != null) {
                salesOrderIds.add(caseObj.Sales_Order__c);
            }
        }
        
        // Step 2: Fetch related InstallmentLines in one bulk query
        List<InstallmentLines__c> installmentsRelatedToSO = new List<InstallmentLines__c>();
        
        if (!salesOrderIds.isEmpty()) {
            installmentsRelatedToSO =servObj.getInstallmentLinesBySalesOrder(salesOrderIds);
        }
        
        // Step 3: Prepare a map of SalesOrder ID to InstallmentLines
        for (InstallmentLines__c installmentObj : installmentsRelatedToSO) {
            if (!orderVsInstallmentLines.containsKey(installmentObj.SalesOrder__c)) {
                orderVsInstallmentLines.put(installmentObj.SalesOrder__c, new List<InstallmentLines__c>());
            }
            orderVsInstallmentLines.get(installmentObj.SalesOrder__c).add(installmentObj);
        }
        
        // Step 4: Create CaseInstallment records for each valid case and its related installments
        for (Case validCase : listOfCases) {
            if (orderVsInstallmentLines.containsKey(validCase.Sales_Order__c)) {
                for (InstallmentLines__c line : orderVsInstallmentLines.get(validCase.Sales_Order__c)) {
                    CaseInstallment__c caseInstallment = new CaseInstallment__c();
                    caseInstallment.Case__c = validCase.Id;
                    caseInstallment.Installment__c = line.Id;
                    caseInstallmentToCreate.add(caseInstallment);
                }
            }
        }
        // Step 5: Insert CaseInstallment records in bulk if any
        if (!caseInstallmentToCreate.isEmpty()) {
            CaseInstallmentService caseInsService = CaseInstallmentService.getInstance();
            caseInsService.insertCaseInstallments(caseInstallmentToCreate);
        }
    }
  
public void createApprovalEmailPlaceholder(List<Case> caseList) {

    DocumentService docService = DocumentService.getInstance();

    List<DocumentType__c> docTypes = docService.getActiveDocumentTypesByTypeAndObjectType('Case',new List<String>{ 'Approval Email' });

    Id documentTypeId = docTypes[0].Id;

    List<Document__c> docsToInsert = new List<Document__c>();

    for (Case c : caseList) {
        docsToInsert.add(new Document__c(Case__c = c.Id,DocumentType__c = documentTypeId,Document_Name__c = 'Approval Email'));
    }
        docService.insertDocuments(docsToInsert);    
}
}