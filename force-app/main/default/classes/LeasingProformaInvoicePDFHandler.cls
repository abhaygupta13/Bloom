/*****************************************************************************************
Class       : LeasingProformaInvoicePDFHandler
Author      : Rushikesh Jadhav
Description : Unified controller and on-demand PDF handler for Proforma Invoice
              generation across Payment Plan Schedules and Other Charges.
              Strictly excludes VAT columns/calculations and supports pre-SAP sync.
TestClass   : LeasingProformaInvoicePDFHandlerTest
------------------------------------------------------------------------------------------
-- History --
------------------------------------------------------------------------------------------
Sr.No.  Version     Date            Details
1.      V1.0        11/11/2026      Initial Version
14: --  V1.1        17/11/2026      Added VAT inclusive/exclusive logic & disclaimer text
*****************************************************************************************/
public with sharing class LeasingProformaInvoicePDFHandler {
    
    public String invoiceNo { get; set; }
    public String invoiceDate { get; set; }
    public String supplyDate { get; set; }
    public String dueDate { get; set; }
    public String endDate { get; set; }
    
    public String customerName { get; set; }
    public String customerVat { get; set; }
    public String VATRegNo { get; set; }
    public String propertyName { get; set; }
    public String unit { get; set; }
    public String customerAccNumber { get; set; }
    public String leasingCompanyName { get; set; }
    
    public Decimal amount { get; set; }
    public Decimal totalAmount { get; set; }
    public String description { get; set; }
    public String amountInWords { get; set; }
    public Boolean isVATApplied { get; set; }
    public String vatDisclaimerText { get; set; }
    
    public String bankAccName { get; set; }
    public String bankName { get; set; }
    public String accNumber { get; set; }
    public String IBAN { get; set; }
    public String swiftCode { get; set; }
    
    public Boolean hasError { get; set; }
    public String errorMessage { get; set; }
    
    private static final String DOC_NAME = 'Proforma Invoice';
    
    public LeasingProformaInvoicePDFHandler() {
        hasError = false;
        errorMessage = '';
        Id recordId = ApexPages.currentPage().getParameters().get('id');
        if (recordId == null) {
            return;
        }
        
        String sObjName = recordId.getSObjectType().getDescribe().getName();
        if (sObjName == 'PaymentPlanSchedule__c') {
            loadPaymentPlanSchedule(recordId);
        } else if (sObjName == 'LeasingOrdersOtherCharges__c') {
            loadOtherCharges(recordId);
        } else {
            hasError = true;
            errorMessage = 'Unsupported record type for Proforma Invoice.';
        }
    }
    
    private void loadPaymentPlanSchedule(Id ppsId) {
        PaymentPlanSchedule__c pps = LeasingPaymentScheduleService.getInstance().getpaymentPlanById(ppsId);
        if (pps == null) {
            hasError = true;
            errorMessage = 'Payment Plan Schedule record not found.';
            return;
        }
        
        // Proforma invoice uses RefDocno__c if available, or pps.Name as fallback
        invoiceNo = String.isNotBlank(pps.RefDocno__c) ? pps.RefDocno__c : pps.Name;
        invoiceDate = formatDate(pps.PaymentStartDate__c);
        supplyDate = formatDate(pps.PaymentStartDate__c) + ' - ' + formatDate(pps.Schedule_End_Date__c);
        endDate = formatDate(pps.Schedule_End_Date__c);
        dueDate = formatDate(pps.PaymentStartDate__c);
        
        populateOrderDetails(pps.LeasingOrder__r);
        
        isVATApplied = (pps.isVATApplied__c == true);
        Decimal ppsBase = pps.Amount__c != null ? pps.Amount__c : 0;
        Decimal ppsVat = pps.VATAmount__c != null ? pps.VATAmount__c : 0;
        if (isVATApplied) {
            if (pps.TotalInstallmentAmount__c != null && pps.TotalInstallmentAmount__c > ppsBase) {
                totalAmount = pps.TotalInstallmentAmount__c;
            } else if (ppsVat > 0) {
                totalAmount = ppsBase + ppsVat;
            } else {
                totalAmount = ppsBase;
            }
            amount = totalAmount;
            vatDisclaimerText = 'The above mentioned amount is inclusive of VAT.';
        } else {
            totalAmount = ppsBase;
            amount = totalAmount;
            vatDisclaimerText = 'The above mentioned amount is exclusive of VAT.';
        }
        description = String.isNotBlank(pps.Note__c) ? pps.Note__c : 'Base Rent - ' + supplyDate;
        amountInWords = AmountToWordsUtil.convert(totalAmount);
    }
    
    private void loadOtherCharges(Id ocId) {
        LeasingOrdersOtherCharges__c oc = LeasingOtherChargesService.getInstance().getOtherChargesById(ocId);
        if (oc == null) {
            hasError = true;
            errorMessage = 'Other Charge record not found.';
            return;
        }
        
        invoiceNo = String.isNotBlank(oc.RefDocno__c) ? oc.RefDocno__c : oc.Name;
        invoiceDate = formatDate(oc.DueDate__c);
        supplyDate = formatDate(oc.DueDate__c);
        dueDate = formatDate(oc.DueDate__c);
        
        populateOrderDetails(oc.LeasingOrder__r);
        if (String.isBlank(propertyName) && oc.LeasingOrder__r != null && oc.LeasingOrder__r.Unit__r != null
            && oc.LeasingOrder__r.Unit__r.Project__c != null && String.isNotBlank(oc.LeasingOrder__r.Unit__r.Project__r.Name)) {
            propertyName = oc.LeasingOrder__r.Unit__r.Project__r.Name;
        }
        
        isVATApplied = (oc.isVATApplied__c == true);
        Decimal ocBase = oc.ChargeAmount__c != null ? oc.ChargeAmount__c : 0;
        Decimal ocVat = oc.VATAmount__c != null ? oc.VATAmount__c : 0;
        if (isVATApplied) {
            if (oc.TotalAmount__c != null && oc.TotalAmount__c > ocBase) {
                totalAmount = oc.TotalAmount__c;
            } else if (ocVat > 0) {
                totalAmount = ocBase + ocVat;
            } else {
                totalAmount = ocBase;
            }
            amount = totalAmount;
            vatDisclaimerText = 'The above mentioned amount is inclusive of VAT.';
        } else {
            totalAmount = ocBase;
            amount = totalAmount;
            vatDisclaimerText = 'The above mentioned amount is exclusive of VAT.';
        }
        
        String chargeType = oc.Type__c != null ? oc.Type__c.replace('CheckoutDamage', 'Checkout Damage') : '';
        description = String.isNotBlank(oc.Note__c)
            ? oc.Note__c.replace('CheckoutDamage', 'Checkout Damage')
            : (String.isNotBlank(chargeType) ? chargeType + ' - ' + supplyDate : '');
        amountInWords = AmountToWordsUtil.convert(totalAmount);
    }
    
    private void populateOrderDetails(LeasingOrder__c order) {
        if (order == null) {
            return;
        }
        leasingCompanyName = (order.Project__r != null && order.Project__r.Leasing_Company__r != null)
            ? order.Project__r.Leasing_Company__r.Name : '';
        VATRegNo = (order.Project__r != null && order.Project__r.Leasing_Company__r != null)
            ? order.Project__r.Leasing_Company__r.LeasingCompanyVATRegistrationNumber__c : '';
        customerName = (order.Account__r != null) ? order.Account__r.Name : '';
        customerVat = (order.Account__r != null) ? order.Account__r.TaxRegistrationNumber__c : '';
        customerAccNumber = order.SAPBPNumber__c;
        propertyName = String.isNotBlank(order.PropertyName__c)
            ? order.PropertyName__c
            : (order.Project__c != null && String.isNotBlank(order.Project__r.Name) ? order.Project__r.Name : '');
        unit = (order.Unit__r != null) ? order.Unit__r.LeasingUnitNumber__c : '';
        
        if (order.Project__r != null && order.Project__r.LeasingBankAccount__r != null) {
            bankAccName = order.Project__r.LeasingBankAccount__r.BeneficiaryNameCorporate__c;
            bankName = order.Project__r.LeasingBankAccount__r.BankNameCorporate__c;
            accNumber = order.Project__r.LeasingBankAccount__r.AccountNumberCorporate__c;
            IBAN = order.Project__r.LeasingBankAccount__r.IBANNoCorporate__c;
            swiftCode = order.Project__r.LeasingBankAccount__r.SwiftCodeCorporate__c;
        }
    }
    
    @AuraEnabled
    public static String generateAndAttachPdf(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Invalid record ID provided.');
        }
        
        String sObjName = recordId.getSObjectType().getDescribe().getName();
        PageReference pdfPage;
        Id targetDocumentId;
        
        if (sObjName == 'PaymentPlanSchedule__c') {
            PaymentPlanSchedule__c pps = LeasingPaymentScheduleService.getInstance().getpaymentPlanById(recordId);
            if (pps == null) {
                throw new AuraHandledException('Payment Plan Schedule record not found.');
            }
            pdfPage = Page.PaymentPlanProformaInvoicePDF;
            targetDocumentId = getOrCreateDocument(recordId, null);
        } else if (sObjName == 'LeasingOrdersOtherCharges__c') {
            LeasingOrdersOtherCharges__c oc = LeasingOtherChargesService.getInstance().getOtherChargesById(recordId);
            if (oc == null) {
                throw new AuraHandledException('Other Charge record not found.');
            }
            pdfPage = Page.LeasingOtherChargeProformaInvoice;
            targetDocumentId = getOrCreateDocument(null, recordId);
        } else {
            throw new AuraHandledException('Unsupported record type for Proforma Invoice: ' + sObjName);
        }
        
        pdfPage.getParameters().put('id', recordId);
        
        Blob pdfBlob;
        if (Test.isRunningTest()) {
            pdfBlob = Blob.valueOf('Test Proforma Invoice PDF');
        } else {
            pdfBlob = pdfPage.getContent();
        }
        
        ContentVersion cv = new ContentVersion();
        cv.Title = DOC_NAME;
        cv.PathOnClient = 'Proforma_Invoice.pdf';
        cv.VersionData = pdfBlob;
        
        if (!Test.isRunningTest() && targetDocumentId != null) {
            cv.FirstPublishLocationId = targetDocumentId;
        }
        
        ContentService.getInstance().insertContentVersion(cv);
        return cv.Id;
    }
    
    private static Id getOrCreateDocument(Id ppsId, Id ocId) {
        String objectType = ppsId != null ? 'PaymentPlanSchedule__c' : (ocId != null ? 'LeasingOrdersOtherCharges__c' : null);
        if (objectType == null) {
            return null;
        }
        
        DocumentService docService = DocumentService.getInstance();
        List<DocumentType__c> docTypes = docService.getActiveDocumentTypesByTypeAndObjectType(objectType, new List<String>{ DOC_NAME });
        Id docTypeId = !docTypes.isEmpty() ? docTypes[0].Id : null;
        
        Schema.SObjectType parentSObjectType = ppsId != null ? PaymentPlanSchedule__c.SObjectType : LeasingOrdersOtherCharges__c.SObjectType;
        Set<Id> parentIds = ppsId != null ? new Set<Id>{ ppsId } : new Set<Id>{ ocId };
        List<Document__c> docs = docService.getDocumentsByNameAndParentIds(
            new List<String>{ DOC_NAME }, 
            parentIds, 
            parentSObjectType
        );
        
        if (!docs.isEmpty()) {
            Document__c existingDoc = docs[0];
            if (existingDoc.DocumentType__c == null && docTypeId != null) {
                existingDoc.DocumentType__c = docTypeId;
                docService.updateDocument(existingDoc);
            }
            return existingDoc.Id;
        }
        
        Document__c newDoc = new Document__c(
            Document_Name__c = DOC_NAME,
            DocumentType__c = docTypeId
        );
        if (ppsId != null) {
            newDoc.PaymentPlanSchedule__c = ppsId;
        } else {
            newDoc.LeasingOrdersOtherCharges__c = ocId;
        }
        docService.insertDocument(newDoc);
        return newDoc.Id;
    }
    
    private static String formatDate(Date d) {
        return d != null ? d.format() : '';
    }
}