/*****************************************************************************************
Class       : PostSalePaymentDeferalCaseHandler
Author      :  Sonali S
Description : 
test Class  : PostSalePaymentDeferalCaseHandlerTest
Created Date: 2/25/2025
*****************************************************************************************/
public inherited sharing class PostSalePaymentDeferalCaseHandler { 
    private static final string POST_SALE_PAYMENT_DEFERRAL { get { return 'Post Sale Payment Deferral'; } }
    private static final string POST_SALE_PAYMENT_DEFERRAL_RT { get { return 'Post_Sale_Payment_Deferral'; } }
    private static final string THIRD_PARTY_FORM_REQUEST_EMAIL_TEMPLATE_ID { get { return 'thirdpartyform'; } }
    private static final String MTD_OWE_NO_REPLY_BLOOM_SALES_ID { get { return 'BloomNoReplySalesOWEmailId'; } }
    private static final string MTD_NEW_SERVICE_REQUEST_ACKNOWLEDGEMENT_EMAIL_TEMPLATE_ID { get { return 'NewServiceRequestAssignmentId'; } }
    private static final string ALLOW_POSTPONEMENT_CUSTOMER_SUBTYPE { get { return 'AllowPostponementCustomerSubType'; } }
    
    private static PostSalePaymentDeferalCaseHandler instance;
    private PostSalePaymentDeferalCaseHandler() {
        
    }
    
    public static PostSalePaymentDeferalCaseHandler getInstance() { 
        if(instance == null) {
            instance = new PostSalePaymentDeferalCaseHandler();
        }
        return instance;
    } 
    
    public  void createFirstTask(List<Case> listOfCases) {
        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        obj.createNewAndCloseCurrentTask(listOfCases); 
    }
    
    public String validateEligibility(SalesOrder__c salesOrderObj, Case caseObj){
        String message;
        if(salesOrderObj != null && salesOrderObj.Status__c != 'Sold'){
            message = 'This unit is not eligible for the selected service request';
        }
        else if(salesOrderObj !=null && salesOrderObj.IsDefaulted__c == true){
            message = 'A payment deferral request cannot be created for a defaulted unit';
        }
        else if(caseObj != null){
            List<String> missingFields = new List<String>();
            if (caseObj.AccountId == null) {missingFields.add('Account Name');}
            if (caseObj.Unit__c == null) {missingFields.add('Unit');}
            
            if (!missingFields.isEmpty()) {
                return 'Conversion is not allowed. The following fields are required: ' + String.join(missingFields, ', ') + '.';
            }
        }
        return message;
    }
    
    public void sendNewServiceRequestAssignmnmentEmailNotification(List<Case> caseList){
        MetadataService objMetadataService = MetadataService.getInstance();
        EmailService objEmailService = EmailService.getInstance();
        Id noReplyOWDId = objMetadataService.getAppSettingTextValue(MTD_OWE_NO_REPLY_BLOOM_SALES_ID);
        
        List<Messaging.SingleEmailMessage> emailList = new list<Messaging.SingleEmailMessage>(); 
        
        Id emailTemplateId = objMetadataService.getAppSettingTextValue(MTD_NEW_SERVICE_REQUEST_ACKNOWLEDGEMENT_EMAIL_TEMPLATE_ID);
        if(emailTemplateId!=null){
            for(Case caseObj : caseList){
                if(caseobj.CaseType__c =='Service Request' && !caseObj.StopEmailsToCustomer__c){
                    Messaging.SingleEmailMessage email = objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(emailTemplateId, noReplyOWDId,  caseobj.Id, caseObj.ContactId, null,null,null);
                    emailList.add(email);
                }
            }
        }
        if(!emailList.isEmpty()){
            objEmailService.sendEmail(emailList);  
        }
    }
    
    public  Map<String, String> convertToComplaint(Id recordID,ServiceCatalog__c sc, String account, String unit,String selectedType,String description,String origin) {
        Map<String, String> response = new Map<String, String>();
        try {
            SalesOrderService salesOrderObj = SalesOrderService.getInstance();
            SalesOrder__c order = salesOrderObj.getSalesOrderByUnit(unit);
            if(order.IsDefaulted__c == true){
                response.put('status', 'error');
                response.put('message', 'Conversion is not allowed. A payment deferral request cannot be created for a defaulted unit.');
                return response;
            }
            Case caseObj = new Case();
            caseObj.id = recordID;
            caseObj.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType,sc.RecordTypeDevName__c);
            caseObj.ServiceCatalog__c = sc.id;
            if(account != null){caseObj.AccountId = account;}
            if(unit != null){caseObj.Unit__c = unit;}
            if(selectedType != null){caseObj.CaseType__c = selectedType;}
            if(description !=null){caseObj.Description = description;}
            if(origin !=null){caseObj.Origin = origin;}
            
            CaseService caseServiceObj = CaseService.getInstance(); 
            case updatedCase = caseServiceObj.updateAndReturnCase(caseObj);
            if(updatedCase != null){
                response.put('status', 'success');
                response.put('message', 'Case Record updated successfully.');     
            }
        } catch (Exception e) {
            response.put('status', 'error');
            response.put('message', 'Error updating case: ' + e.getMessage()); 
        }
        return response;
    }   
    public Case createCaseRecord(
        SalesOrder__c salesOrderObj,
        ServiceCatalog__c sc,
        String accountId,
        String unitId,
        String selectedType,
        String description,
        String origin,
        Boolean stopEmailsToCustomer
    ) {
        AccountService accService = AccountService.getInstance();
        
        Case newCase = new Case();
        newCase.AccountId = salesOrderObj != null ? salesOrderObj.Account__c : accountId;
        newCase.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, sc.RecordTypeDevName__c);
        newCase.Unit__c = salesOrderObj != null ? salesOrderObj.Unit__c : unitId;
        newCase.Status = 'New';
        newCase.Origin = String.isNotBlank(origin) ? origin : 'Walk-In';
        newCase.ServiceCatalog__c = sc.Id;
        newCase.CaseType__c = selectedType;
        newCase.Description = description;
        
        if (salesOrderObj != null) {
            newCase.Subject = sc.SubCategory__c + ' - ' + salesOrderObj.Unit__r.Name;
            //newCase.IsDPCleared__c = evaluateDPClearance(new List<SalesOrder__c>{salesOrderObj}).get(salesOrderObj.Id);
            newCase.IsDPCleared__c = 'Yes';
            newCase.ContactId = accService.getRelatedContact(salesOrderObj.Account__r.Id);
            newCase.CustomerName__c = accService.getRelatedContactName(salesOrderObj.Account__r.Id);
            newCase.Sales_Order__c = salesOrderObj.Id;
        }
        newCase.StopEmailsToCustomer__c = stopEmailsToCustomer;
        CaseService caseServiceObj = CaseService.getInstance();
        newCase = caseServiceObj.insertCase(newCase);
        return newCase; 
    } 
    
    /*public  Map<Id, String> evaluateDPClearance(List<SalesOrder__c> salesOrderList) {
        Map<Id, String> orderWiseDPInfo = new Map<Id, String>();
        
        // Collect all sales order IDs
        Set<Id> salesOrderIds = new Set<Id>();
        for (SalesOrder__c order : salesOrderList) {
            salesOrderIds.add(order.Id);
        }
        
        // Query all related Installment Lines in bulk
        Map<Id, InstallmentLines__c> installmentsBySO = new Map<Id, InstallmentLines__c>();
        if (!salesOrderIds.isEmpty()) {
            InstallmentLineService installServiceObj = InstallmentLineService.getInstance();
            List<InstallmentLines__c> installments = installServiceObj.getDPInstallmentLinesBySalesOrder(salesOrderIds);
            for (InstallmentLines__c line : installments) {
                installmentsBySO.put(line.SalesOrder__c,line);
            }
        }
        
        // Iterate through the Sales Orders and determine DP status
        for (SalesOrder__c order : salesOrderList) {
            String isDpCleared = 'No';
            InstallmentLines__c dpInstallment = installmentsBySO.get(order.Id);
            
            // If dp installment exist, check for pending amount
            if (dpInstallment != null) {
                
                if (dpInstallment.PendingAmount__c <=1) {
                    isDpCleared = 'Yes';
                }
                orderWiseDPInfo.put(order.Id, isDpCleared);
            }
        }
        
        return orderWiseDPInfo;
    }*/
    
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
    public void createDocuments(List<Case> listOfCases){
        if(Test.isRunningTest()){
            return;
        }
        DocumentService objDocumentService = DocumentService.getInstance();
        List<DocumentType__c> caseDocTypeList = objDocumentService.getDocTypes('Case',POST_SALE_PAYMENT_DEFERRAL_RT);
        List<Document__c> documentList = new List<Document__c>();
        for(Case caseObj :listOfCases){
            for(DocumentType__c objDocumentType :caseDocTypeList){
                documentList.add(new Document__c(Case__c = caseObj.Id, DocumentType__c = objDocumentType.Id, Document_Name__c = objDocumentType.Type__c));
            }
        }
        objDocumentService.insertDocuments(documentList);   
    }
    public  Map<String, Object> validateCaseForNextReview(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
        if (caseRecord == null) {
            response.put('status', 'error');
            response.put('message', 'Invalid Case ID.');
            return response;
        }
        if(caseRecord.Step__c !='Final' 
           && Integer.valueOf(caseRecord.Step__c) <1){
               response.put('status', 'error');
               response.put('message', 'Invalid Case Step.');
               return response;
           }
        if(caseRecord.OwnerId.getSObjectType() == Group.SObjectType){
            response.put('status', 'error');
            response.put('message', 'Please assign the case to yourself before proceeding.');
            return response; 
        }
        response = checkRequiredFields(caseRecord);
        if (response.get('status') == 'error') {
            return response;
        }
        if (caseRecord.Step__c == '1') {
            System.debug('====> AllowPostponements__c '+ caseRecord.AllowPostponements__c);
            if (caseRecord.AllowPostponements__c == 'Yes') {
        
                if (String.isBlank(caseRecord.PostponementReason__c)) {
                    response.put('status', 'error');
                    response.put('message', 'Please enter the Postponement Reason.');
                }
        
            } else {
                response = validateForDuplicatePostponementInAYear(caseRecord);
                if (response.get('status') == 'success') {
                    CaseInstallmentService caseInstallServiceObj = CaseInstallmentService.getInstance();
                    List<CaseInstallment__c> currentInstallments = caseInstallServiceObj.getCaseInstallments(caseRecord.Id);
                    Boolean hasPHPP = false;
                    for (CaseInstallment__c installment : currentInstallments) {
                        if (
                            installment.Installment__r.Type__c == 'Post Handover Installment' &&
                            installment.NewInstallmentDate__c != null
                        ) {
                            hasPHPP = true;
                            break;
                        }
                    }
                    if (hasPHPP) {
                        response = validateForMoreThan2PHPPInTwoYears(caseRecord);
                    }              
            	}
            }                  
            
            if (response.get('status') == 'success') {
                response = validateInstallmentPostponement(caseRecord);               
            }
        
            if (response.get('status') == 'success') {
                response = validateForDeferralApproval(caseRecord);
            }
        }
        if(response.get('status')=='success'){
            if(caseRecord.Step__c == '2'){
              evaluateDeferralFeeAndCalculateOtherCharges(caseRecord);    
            }
          
            handleNextSteps(caseRecord); 
        }
        
        return response;
    } 

   public void evaluateDeferralFeeAndCalculateOtherCharges(Case caseRec) {
    List<SalesOrderOtherCharges__c> otherChargesToInsert = new List<SalesOrderOtherCharges__c>();
    
    CaseInstallmentService caseInstallServiceObj = CaseInstallmentService.getInstance();
    List<CaseInstallment__c> caseInstallments = caseInstallServiceObj.getCaseInstallments(caseRec.Id); 
    Double deferralFee = 0;

    Double shortTermFee = 0;
    Double longTermFee = 0;

    if (caseRec.Unit__r != null && caseRec.Unit__r.Project__r != null) {
        shortTermFee = caseRec.Unit__r.Project__r.chequePostponeFeeShortTerm__c;
        longTermFee = caseRec.Unit__r.Project__r.chequePostponeFeeLongTerm__c;
    }

    for (CaseInstallment__c ins : caseInstallments) {
        if (ins.NewInstallmentDate__c != null && ins.InstallmentDate__c != null) {
            Integer deferralDays = ins.InstallmentDate__c.daysBetween(ins.NewInstallmentDate__c);

            if (deferralDays <= 15) {
                deferralFee += shortTermFee;
            } else if (deferralDays <= 30) {
                deferralFee += longTermFee;
            }
        }
    }

    // Update the case
    Case caseToUpdate = new Case(
        Id = caseRec.Id,
        DeferralFee__c = deferralFee
    );

    CaseService caseServiceObj = CaseService.getInstance();
    List<Case> updatedCaseList = caseServiceObj.updateCasesWithoutTrigger(new List<Case>{ caseToUpdate });

    // Build charge wrapper
    List<ResaleServiceRequestHandler.ChargeWrapper> charges = new List<ResaleServiceRequestHandler.ChargeWrapper>{
        new ResaleServiceRequestHandler.ChargeWrapper(updatedCaseList[0].DeferralFee__c, 'Cheque Postponement Fee')
    };

    for (ResaleServiceRequestHandler.ChargeWrapper c : charges) {
        if (c.amount != null) {
            otherChargesToInsert.add(new SalesOrderOtherCharges__c(
                Amount__c = c.amount,
                Due_Date__c = System.today(),
                SalesOrder__c = caseRec.Sales_Order__c,
                Account__c = caseRec.AccountId,
                TypeOfCharge__c = c.chargeType
            ));
        }
    }

    if (!otherChargesToInsert.isEmpty()) {
        SalesOrderOtherChargesService.getInstance().insertSalesOrderOtherCharges(otherChargesToInsert);
    }
}

    public  void handleNextSteps(Case caseRec){
        ServiceRequestTaskHandler obj = ServiceRequestTaskHandler.getInstance();
        obj.createNewAndCloseCurrentTask(new List<Case>{caseRec});
    } 
    
    public Map<String, Object> checkRequiredFields(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
        CaseInstallmentService caseInstallServiceObj = CaseInstallmentService.getInstance();
        if(caseRecord.Step__c == '1'){
            if (String.isEmpty(caseRecord.PaymentDeferralReason__c) || 
                String.isEmpty(caseRecord.Deferral_Fee_Paid__c) 
               ) {
                   response.put('status', 'error');
                   response.put('message', 'The case is not valid to move to next step, please fill all the necessary details before proceeding.');
                   return response;
               }else if (caseInstallServiceObj.getCaseInstallments(caseRecord.Id).isEmpty()){
                   response.put('status', 'error');
                   response.put('message', 'Please enter new dates for Installment.');
                   return response; 
               }else if(validatePOPDocument(caseRecord).isEmpty()){
                response.put('status', 'error');
                response.put('message', 'Please upload Proof of Payment before proceeding to submit for next review.');
                return response; 
            }
        }else if(caseRecord.Step__c == 'Final') {
            
            Boolean isRequiredDetailMissing =
                String.isBlank(caseRecord.ChequeScanned__c) ||
                String.isBlank(caseRecord.WithdrawlRequestInitiated__c) ||
                String.isBlank(caseRecord.PostponementFeesBooked__c) ||
                String.isBlank(caseRecord.PostponeApproved__c);
            
            if (isRequiredDetailMissing) {
                   response.put('status', 'error');
                   response.put('message', 'The case is not valid to move to next step, please fill all the necessary details before proceeding.');
                   return response;
               }
            
            if (validatePaymentDeferralFeeReceipt(caseRecord).isEmpty()) {
                response.put('status', 'error');
                response.put('message', 'Please upload Payment Deferral Fees Receipt before proceeding.');
                return response;
            }
        }
        if(caseRecord.Step__c == 'Final'){
            response.put('message', 'Case closed successfully.');   
        }
        else{
            response.put('message', 'Case moved to next review successfully.');    
        }
        response.put('status', 'success');
        return response;
    }
    public static List<ContentDocumentLink> validatePOPDocument(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
        DocumentService docServiceObj = DocumentService.getInstance();
        List<Document__c> popDocuments = docServiceObj.getDocumentsByNameAndParentIds(new List<String>{ 'Proof of Payment' }, new Set<Id>{ caseRecord.Id }, Case.SObjectType);
        Document__c popDocument = (popDocuments != null && !popDocuments.isEmpty()) ? popDocuments[0] : null;
        List<ContentDocumentLink> cdl = [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId = :popDocument.id];
        return cdl;
    }
     public static List<ContentDocumentLink> validatePaymentDeferralFeeReceipt(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
        DocumentService docServiceObj = DocumentService.getInstance();
        List<Document__c> deferralFeeReceipts = docServiceObj.getDocumentsByNameAndParentIds(new List<String>{ 'Payment Deferral Fees Receipt' }, new Set<Id>{ caseRecord.Id }, Case.SObjectType);
        Document__c deferralFeeReceipt = (deferralFeeReceipts != null && !deferralFeeReceipts.isEmpty()) ? deferralFeeReceipts[0] : null;
        List<ContentDocumentLink> cdl = [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE LinkedEntityId = :deferralFeeReceipt.id];
        return cdl;
    }
    
    public static Map<String, Object> validateForDeferralApproval(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
        
        if (caseRecord.Deferral_Within_1_Month__c == 'NO') {
            response = handleDeferralApproval(caseRecord);
        } else {
            response.put('status', 'success');
            response.put('message', 'Case moved to next review successfully.');
        }
        return response;
    }
    
    public static Map<String, Object> handleDeferralApproval(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
        
        if (String.isEmpty(caseRecord.DeferralApprovalStatus__c)) {
            response.put('status', 'error');
            response.put('message', 'Please submit for Deferral approval.');
        } else if (caseRecord.DeferralApprovalStatus__c == 'Approved') {
            
            response.put('status', 'success');
            response.put('message', 'Case moved to next review successfully.');
        } else {
            response.put('status', 'error');
            response.put('message', 'Cannot move to next review since the Deferral approval is Rejected/Pending.');
        }
        
        return response;
    }
    
    public static Map<String, Object> validateForDuplicatePostponementInAYear(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
    
        Integer existingPostponements = 0;
        Integer maxAllowedPostponements = 2;
        DateTime oneYearAgo = DateTime.now().addYears(-1);
        
        MetadataService objMetadataService = MetadataService.getInstance();
        String allowPostponementCustomerSubType = objMetadataService.getAppSettingTextValue(ALLOW_POSTPONEMENT_CUSTOMER_SUBTYPE);
    
        // Special allowance for Suqoor Al Watan customers
        if (String.IsNotBlank(allowPostponementCustomerSubType) && caseRecord.AccountId != null) {
            AccountService objAccountService = AccountService.getInstance();
            Account acc = objAccountService.getAccountById(caseRecord.AccountId);
    
            if (acc.CustomerSubType__c == allowPostponementCustomerSubType) {//Suqoor Al Watan
                maxAllowedPostponements = 3;
            }
        }
    
        if (caseRecord.Sales_Order__c != null) {
            Id postSalePaymentDeferralRecordTypeId =
                Utility.getRecordTypeIdByDevName(
                    Case.SObjectType,
                    POST_SALE_PAYMENT_DEFERRAL_RT
                );
    
            CaseService objCaseService = CaseService.getInstance();
    
            List<Case> caseList = objCaseService.getCasesByRecordTypeAndSalesOrder(
                new Set<Id>{ caseRecord.Sales_Order__c },
                postSalePaymentDeferralRecordTypeId
            );
    
            for (Case existingCase : caseList) {
                if (
                    existingCase.Id != caseRecord.Id &&
                    existingCase.ClosedDate >= oneYearAgo &&
                    existingCase.Status == 'Closed'                   
                ) {
                    existingPostponements++;
                }
            }
        }
    
        if (existingPostponements >= maxAllowedPostponements) {
            response.put('status', 'error');
            response.put(
                'message',
                'Two postponement requests have already been created for this Sales Order within the last year. You cannot proceed with another request.'
            );
        } else {
            response.put('status', 'success');
            response.put('message', 'Case moved to next review successfully.');
        }
    
        return response;
    }
    public static Map<String, Object> validateInstallmentPostponement(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
        
        List<CaseInstallment__c> installments =
            CaseInstallmentService.getInstance().getCaseInstallments(caseRecord.Id);
        
        for (CaseInstallment__c installment : installments) {
           if (installment.Installment__r.Type__c == 'Handover') {
                response.put('status', 'error');
                response.put('message', 'Handover cannot be postponed.');
                return response;
            }
        }
        
        response.put('status', 'success');
        response.put('message', 'Case moved to next review successfully.');
        
        return response;
    }
    
    public static Map<String, Object> validateForMoreThan2PHPPInTwoYears(Case caseRecord) {
        Map<String, Object> response = new Map<String, Object>();
    
        Integer existingPHPPCount = 0;
        Integer maxAllowedPHPP = 2;
    
        DateTime twoYearsAgo = DateTime.now().addYears(-2);
    
        if (caseRecord.Sales_Order__c != null) {
    
            Id postSalePaymentDeferralRecordTypeId =
                Utility.getRecordTypeIdByDevName(
                    Case.SObjectType,
                    POST_SALE_PAYMENT_DEFERRAL_RT
                );
    
            CaseService objCaseService = CaseService.getInstance();
    
            List<Case> existingCases =
                objCaseService.getCasesByRecordTypeAndSalesOrder(
                    new Set<Id>{ caseRecord.Sales_Order__c },
                    postSalePaymentDeferralRecordTypeId
                );
    
            Set<Id> eligibleCaseIds = new Set<Id>();
    
            for (Case existingCase : existingCases) {
                if (
                    existingCase.Id != caseRecord.Id &&
                    existingCase.Status == 'Closed' &&
                    existingCase.ClosedDate != null &&
                    existingCase.ClosedDate >= twoYearsAgo
                ) {
                    eligibleCaseIds.add(existingCase.Id);
                }
            }
    
            if (!eligibleCaseIds.isEmpty()) {
                CaseInstallmentService caseInstallServiceObj = CaseInstallmentService.getInstance();
                List<CaseInstallment__c> existingInstallments = caseInstallServiceObj.getPHPPCaseInstallments(eligibleCaseIds);
                existingPHPPCount = existingInstallments.size();
            }
        }
    
        if (existingPHPPCount >= maxAllowedPHPP) {
            response.put('status', 'error');
            response.put(
                'message',
                'Two PHPP postponements already exist within the last two years. Further postponement is not allowed.'
            );
        } else {
            response.put('status', 'success');
            response.put('message', 'Case moved to next review successfully.');
        }
    
        return response;
    }
    
    public Map<String, Object> validateCaseEligibility(String caseId){
        Map<String, Object> response = new Map<String, Object>();
        CaseService serviceObj = CaseService.getInstance();
        Case caseRec = serviceObj.getCaseById(caseId);
        List<CaseInstallment__c> caseInstallmentLines = serviceObj.getCaseInstallmentByRecordId(caseId);
        
        if (caseInstallmentLines.isEmpty()) { 
            response.put('status', 'error');
            response.put('message', 'There are no new dates to populate');
            return response;
        }
        else{
            return copyNewInstallmentDates(caseInstallmentLines,caseRec);
        }
        
    }
    /*
* Purpose: Updates the maturity date on receipt acknowledgements
*          related to postponed installments using the revised installment date.
*
* Updated by: Sonali Sengar 
* Date: 2025-07-30
*/
    public Map<String, Object>  copyNewInstallmentDates(List<CaseInstallment__c> caseInstallmentLines,Case caseRec) {
        Map<String, Object> response = new Map<String, Object>();
        List<InstallmentLines__c>  installmentsToUpdate = new  List<InstallmentLines__c> ();
        Map<Id,ReceiptAcknowledgement__c> acknowledgementsToUpdate = new Map<Id,ReceiptAcknowledgement__c>();
        Set<Id> actualInstallmentIds = new Set<Id>();
        
        InstallmentLineService installServiceObj = InstallmentLineService.getInstance();
        
        for (CaseInstallment__c caseInstallment : caseInstallmentLines) {
            InstallmentLines__c lineToUpdate = new InstallmentLines__c(
                Id = caseInstallment.Installment__c,
                RevisedDate__c = caseInstallment.NewInstallmentDate__c,
                Send_to_SAP__c = true
            );
            actualInstallmentIds.add(caseInstallment.Installment__c);
            installmentsToUpdate.add(lineToUpdate);
        }
        
        
        installServiceObj.updateInstallmentLines(installmentsToUpdate);
        
        
        List<InstallmentLines__c> actualInstallments = new List<InstallmentLines__c>();
        if(!actualInstallmentIds.isEmpty()){
            actualInstallments = installServiceObj.getInstallmentLinesByIds(actualInstallmentIds);
            for(InstallmentLines__c ins : actualInstallments){
                if(!ins.Receipt_Allocations__r.isEmpty()){
                    for(ReceiptAllocation__c reciept : ins.Receipt_Allocations__r){
                        ReceiptAcknowledgement__c ackToUpdate = new ReceiptAcknowledgement__c();
                        ackToUpdate.id =reciept.ReceiptAcknowledgement__c;
                        ackToUpdate.New_Maturity_Date__c = ins.RevisedDate__c;
                        acknowledgementsToUpdate.put(reciept.ReceiptAcknowledgement__c,ackToUpdate);
                    } 
                }
            }
        }
        if (!acknowledgementsToUpdate.isEmpty()) {  
            ReceiptAcknowledgementService servObj = ReceiptAcknowledgementService.getInstance();
            servObj.updateReceiptAcknowledgements(acknowledgementsToUpdate.values());
        }
        response.put('status', 'success');
        response.put('message', 'Installments successfully updated');
        return response;
    }

    public Map<String, Object> postponeApprovalUpdate(Id caseId, String selectedValue) {
        Map<String, Object> response = new Map<String, Object>();
        if (String.isBlank(selectedValue)) {
            response.put('status', 'error');
            response.put('message', 'Please Select an option.');
        }
        if(caseId != null ){
            CaseService caseServiceObj = CaseService.getInstance(); 
            Case caseToUpdate = new Case();
            caseToUpdate.id = caseId;
            caseToUpdate.PostponeApproved__c = selectedValue;
            Case updatedCase = caseServiceObj.updateCase(caseToUpdate);
            response.put('status', 'Success');
            response.put('message', 'The Case is Updated Successfully');
            if(selectedValue =='Yes'){
                response = validateCaseEligibility(caseId);
            }
        }
        else {
            response.put('status', 'error');
            response.put('message', 'Invalid Case ID.');
        }
        return response;
    }  
    
    public void sendTPFormCustomerEmail(Id whatId){
        CaseService csService = CaseService.getInstance();
        Case cs = csService.getCaseById(whatId);
        if(cs.StopEmailsToCustomer__c){
            return;
        }
        AccountService accService = AccountService.getInstance();
        List<String> toAddress = new List<String>{accService.getRelatedContactEmail(cs.AccountId)};
            
        MetadataService objMetadataService = MetadataService.getInstance();
        
        Id noReplyOWDId = objMetadataService.getAppSettingTextValue(MTD_OWE_NO_REPLY_BLOOM_SALES_ID);
        EmailService emlService = EmailService.getInstance();
        Id emailTemplateId;
        String emailtemplate = THIRD_PARTY_FORM_REQUEST_EMAIL_TEMPLATE_ID ;
        emailTemplateId = objMetadataService.getAppSettingTextValue(emailtemplate);
        Messaging.SingleEmailMessage mail = Messaging.renderStoredEmailTemplate(emailTemplateId, null, whatId);
        
        if(toAddress != NULL && !toAddress.isEmpty() ){ mail.setToAddresses(toAddress); }
        
        mail.Subject = mail.Subject.replace('{SR_Name}',cs.Subject);
        mail.htmlBody = mail.htmlBody.contains('{SR_Subject_EN}') && !String.isEmpty(cs.ServiceCatalog__r.SubCategory__c) ? mail.htmlBody.replace('{SR_Subject_EN}',cs.ServiceCatalog__r.SubCategory__c) :mail.htmlBody;
        mail.htmlBody = mail.htmlBody.contains('{Sr_Name_EN}') && !String.isEmpty(cs.Subject) ? mail.htmlBody.replace('{Sr_Name_EN}',cs.Subject) :mail.htmlBody;
        mail.htmlBody = mail.htmlBody.contains('{SR_Subject_AR}') && !String.isEmpty(cs.ServiceCatalog__r.SubCategoryArabic__c) ? mail.htmlBody.replace('{SR_Subject_AR}',cs.ServiceCatalog__r.SubCategoryArabic__c) :mail.htmlBody;
        mail.htmlBody = mail.htmlBody.contains('{Sr_Name_AR}') && !String.isEmpty(cs.Subject) ? mail.htmlBody.replace('{Sr_Name_AR}',cs.Subject) :mail.htmlBody;
        mail.htmlBody = mail.htmlBody.contains('{CustomerName}') && !String.isEmpty(cs.Account_Name__c) ? mail.htmlBody.replace('{CustomerName}',cs.Account_Name__c):mail.htmlBody;
        mail.htmlBody = mail.htmlBody.contains('{CustomerNameAr}') && !String.isEmpty(cs.Account.NameinArabic__c) ? mail.htmlBody.replace('{CustomerNameAr}',cs.Account.NameinArabic__c):mail.htmlBody;
        mail.htmlBody = mail.htmlBody.contains('{Bank_Name}') && !String.isEmpty(cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.BankNameCorporate__c) ? mail.htmlBody.replace('{Bank_Name}',cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.BankNameCorporate__c):mail.htmlBody;
        mail.htmlBody = mail.htmlBody.contains('{Account_Name}') && !String.isEmpty(cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.Name) ? mail.htmlBody.replace('{Account_Name}',cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.Name):mail.htmlBody;           
        mail.htmlBody = mail.htmlBody.contains('{Acc_No}') && !String.isEmpty(cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.AccountNumberCorporate__c) ? mail.htmlBody.replace('{Acc_No}',cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.AccountNumberCorporate__c):mail.htmlBody;
        mail.htmlBody = mail.htmlBody.contains('{IBAN}') && !String.isEmpty(cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.IBANNoCorporate__c) ? mail.htmlBody.replace('{IBAN}',cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.IBANNoCorporate__c):mail.htmlBody;
        mail.htmlBody = mail.htmlBody.contains('{Swift_Code}') && !String.isEmpty(cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.SwiftCodeCorporate__c) ? mail.htmlBody.replace('{Swift_Code}',cs.Unit__r.BuildingSectionName__r.Primary_Account_Installment__r.SwiftCodeCorporate__c):mail.htmlBody;
        
        mail.setSaveAsActivity(true);
        mail.setTreatTargetObjectAsRecipient(false);
        list<Messaging.EmailFileAttachment> atList = new list<Messaging.EmailFileAttachment>();
        StaticResource sr = [SELECT Id, Name, Body FROM StaticResource WHERE Name = 'TP_Frm_Ind' ];
        
        Messaging.EmailFileAttachment efa = new Messaging.EmailFileAttachment();
        efa.setFileName('Third Party Form - Individual' + '.pdf');
        efa.setBody(sr.Body);
        efa.setContentType('application/pdf');
        atList.add(efa);
        
        
        mail.setFileAttachments(atList);
        
        List<Messaging.SingleEmailMessage> emailList = new list<Messaging.SingleEmailMessage>();
        
        if(mail != null) emailList.add(mail);
        if(!test.isRunningTest() && !emailList.isEmpty())emlService.sendEmail(emailList);
      
    }  
}