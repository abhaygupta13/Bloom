public class PaymentPlanCreditInvoicePDFHandler {
    
    public String invoiceNo { get; set; }
    public String invoiceDate { get; set; }
    public String supplyDate { get; set; }
    public String dueDate { get; set; }
    public String EndDate { get; set; }
    
    public String customerName { get; set; }
    public String customerVat { get; set; }
    public String propertyName { get; set; }
    
    //public Decimal creditAmount { get; set; }
    public Decimal amount { get; set; }
    public Decimal vatAmount { get; set; }
    public Decimal totalAmount { get; set; }
    public String description { get; set; }
    public String amountInWords { get; set; }
    public String customerAccNumber { get; set; }
    public String leasingCompanyName {get; set;}
    public String VATRegNo {get; set;}
    
    //private static final Decimal VAT_PERCENT = 5;
    public Decimal vatRate { get; set; }
    public Boolean showVat { get; set; }
    public String companyName {get; set;}
    public String bankAccName {get; set;}
    public String bankName {get; set;}
    public String accNumber {get; set;}
    public String IBAN {get; set;}
    public String swiftCode {get; set;}
    private static final String DOC_NAME = 'Credit invoice';
    
    
    public PaymentPlanCreditInvoicePDFHandler() {
        
        Id ppsId = ApexPages.currentPage().getParameters().get('id');
        if (ppsId == null) return;
        
        PaymentPlanSchedule__c pps = LeasingPaymentScheduleService.getInstance().getpaymentPlanById(ppsId);
        
        invoiceNo   = pps.RefDocno__c;
        //invoiceDate = formatDate(Date.today());
        invoiceDate = formatDate(pps.PaymentStartDate__c);
        supplyDate  = formatDate(Date.today());
        EndDate = formatDate(pps.Schedule_End_Date__c);
        dueDate     = formatDate(pps.PaymentStartDate__c);
        leasingCompanyName = pps.LeasingOrder__r.Project__r.Leasing_Company__r.Name;
        customerVat = pps.LeasingOrder__r.Account__r.TaxRegistrationNumber__c;
        VATRegNo = pps.LeasingOrder__r.Project__r.Leasing_Company__r.LeasingCompanyVATRegistrationNumber__c;
        customerName = pps.LeasingOrder__r.Account__r.Name;
        customerAccNumber = pps.LeasingOrder__r.SAPBPNumber__c;
        propertyName = pps.LeasingOrder__r.PropertyName__c;

        amount = pps.CreditAmount__c;
        
        vatRate = (pps.isVATApplied__c && pps.LeasingOrder__r.Project__r.Leasing_Company__r.LeasingVAT__c != null)
                   ? pps.LeasingOrder__r.Project__r.Leasing_Company__r.LeasingVAT__c: 0;
        showVat = pps.isVATApplied__c && vatRate > 0;
        vatAmount = showVat ? (amount * vatRate) / 100 : 0;
        totalAmount = amount + vatAmount;
        
        description   = 'Credit Note for rental period (Full installment period) ' + invoiceDate + ' to ' + EndDate;
        amountInWords = AmountToWordsUtil.convert(totalAmount);
        bankAccName = pps.LeasingOrder__r.Project__r.LeasingBankAccount__r.BeneficiaryNameCorporate__c;
        bankName = pps.LeasingOrder__r.Project__r.LeasingBankAccount__r.BankNameCorporate__c;
        accNumber = pps.LeasingOrder__r.Project__r.LeasingBankAccount__r.AccountNumberCorporate__c;
        IBAN = pps.LeasingOrder__r.Project__r.LeasingBankAccount__r.IBANNoCorporate__c;
        swiftCode = pps.LeasingOrder__r.Project__r.LeasingBankAccount__r.SwiftCodeCorporate__c;
    }
    
    @AuraEnabled
    public static String generateAndAttachPdf(Id paymentPlanScheduleId) {
        
        PageReference pdfPage = Page.PaymentPlanCreditInvoicePDF;
        pdfPage.getParameters().put('id', paymentPlanScheduleId);
        
        Blob pdfBlob;
        if (Test.isRunningTest()) {
            pdfBlob = Blob.valueOf('Test PDF');
        } else {
            pdfBlob = pdfPage.getContent();
        }
        
        Id targetDocumentId = getOrCreateDocument(paymentPlanScheduleId);
        
        ContentVersion cv = new ContentVersion();
        cv.Title = 'Credit Invoice';
        cv.PathOnClient = 'Credit_Invoice.pdf';
        cv.VersionData = pdfBlob;
        
        if (!Test.isRunningTest() && targetDocumentId != null) {
            cv.FirstPublishLocationId = targetDocumentId;
        }
        
        insert cv;
        return cv.Id;
    }
    
    private static Id getOrCreateDocument(Id paymentPlanScheduleId) {
        if (paymentPlanScheduleId == null) {
            return null;
        }
        
        DocumentService docService = DocumentService.getInstance();
        List<DocumentType__c> docTypes = docService.getActiveDocumentTypesByTypeAndObjectType('PaymentPlanSchedule__c', new List<String>{ DOC_NAME });
        Id docTypeId = !docTypes.isEmpty() ? docTypes[0].Id : null;
        
        List<Document__c> docs = docService.getDocumentsByNameAndParentIds(
            new List<String>{ DOC_NAME }, 
            new Set<Id>{ paymentPlanScheduleId }, 
            PaymentPlanSchedule__c.SObjectType
        );
        
        if (docs != null && !docs.isEmpty()) {
            Document__c existingDoc = docs[0];
            if (existingDoc.DocumentType__c == null && docTypeId != null) {
                existingDoc.DocumentType__c = docTypeId;
                docService.updateDocument(existingDoc);
            }
            return existingDoc.Id;
        }
        
        Document__c newDoc = new Document__c(
            Document_Name__c = DOC_NAME,
            DocumentType__c = docTypeId,
            PaymentPlanSchedule__c = paymentPlanScheduleId
        );
        docService.insertDocument(newDoc);
        return newDoc.Id;
    }
    
    private static String formatDate(Date d) {
        return d != null ? d.format() : '';
    }
}