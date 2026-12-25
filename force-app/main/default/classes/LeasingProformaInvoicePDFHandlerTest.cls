/*****************************************************************************************
Class       : LeasingProformaInvoicePDFHandlerTest
Author      : Rushikesh Jadhav
Description : Test class for LeasingProformaInvoicePDFHandler covering Payment Plan
              Schedule and Other Charge Proforma Invoice generation.
------------------------------------------------------------------------------------------
-- History --
------------------------------------------------------------------------------------------
Sr.No.  Version     Date            Details
1.      V1.0        11/11/2026      Initial Version
*****************************************************************************************/
@IsTest
public class LeasingProformaInvoicePDFHandlerTest {

    @testSetup
    static void setupData() {
        Account acc = new Account(Name = 'Test Proforma Account', UAEVATRegisterNumber__c = '100570428100003');
        insert acc;

        Company__c lc = new Company__c(Name = 'Test Leasing Company', LeasingVAT__c = 5);
        insert lc;

        BankAccount__c bankAcc = new BankAccount__c(
            Name = 'Corporate Bank',
            BankNameCorporate__c = 'First Abu Dhabi Bank',
            BeneficiaryNameCorporate__c = 'Bloom Properties LLC',
            AccountNumberCorporate__c = '1234567890',
            IBANNoCorporate__c = 'AE123456789012345678901',
            SwiftCodeCorporate__c = 'FABUAEAD'
        );
        insert bankAcc;

        Project__c proj = new Project__c(Name = 'Test Project', Leasing_Company__c = lc.Id, LeasingBankAccount__c = bankAcc.Id);
        insert proj;

        Unit__c unitRec = new Unit__c(Name = 'Unit-101', SAP_Unit_Number__c = 'SAP-U-001');
        insert unitRec;

        LeasingOrder__c order = new LeasingOrder__c(
            Name = 'Test Leasing Order',
            Account__c = acc.Id,
            Project__c = proj.Id,
            Unit__c = unitRec.Id,
            PropertyName__c = 'Bloom Central'
        );
        insert order;

        PaymentPlanSchedule__c scheduleWithRef = new PaymentPlanSchedule__c(
            Name = 'Schedule 1',
            LeasingOrder__c = order.Id,
            Amount__c = 15000,
            isVATApplied__c = true,
            PaymentStartDate__c = Date.today(),
            Schedule_End_Date__c = Date.today().addMonths(3),
            RefDocno__c = 'PRO-REF-001',
            Note__c = 'Q1 Base Rent'
        );
        insert scheduleWithRef;

        PaymentPlanSchedule__c scheduleNoRef = new PaymentPlanSchedule__c(
            Name = 'Schedule 2',
            LeasingOrder__c = order.Id,
            Amount__c = 20000,
            PaymentStartDate__c = Date.today(),
            Schedule_End_Date__c = Date.today().addMonths(6)
        );
        insert scheduleNoRef;

        LeasingOrdersOtherCharges__c ocWithRef = new LeasingOrdersOtherCharges__c(
            LeasingOrder__c = order.Id,
            Type__c = 'Admin Fee',
            ChargeAmount__c = 1000,
            isVATApplied__c = true,
            VATAmount__c = 50,
            RefDocno__c = 'OC-PRO-001',
            Note__c = 'Admin Charge Note',
            CalculationFromDate__c = Date.today(),
            CalculationToDate__c = Date.today().addMonths(6)
        );
        insert ocWithRef;

        LeasingOrdersOtherCharges__c ocNoRef = new LeasingOrdersOtherCharges__c(
            LeasingOrder__c = order.Id,
            Type__c = 'Security Deposit',
            ChargeAmount__c = 5000,
            CalculationFromDate__c = Date.today(),
            CalculationToDate__c = Date.today().addMonths(6)
        );
        insert ocNoRef;

        // Only create test DocumentType__c records if 'Proforma Invoice' is an active picklist value in this environment
        Boolean isProformaPicklistActive = false;
        for (Schema.PicklistEntry ple : DocumentType__c.Type__c.getDescribe().getPicklistValues()) {
            if (ple.isActive() && ple.getValue() == 'Proforma Invoice') {
                isProformaPicklistActive = true;
                break;
            }
        }
        if (isProformaPicklistActive) {
            DocumentType__c dtPps = new DocumentType__c(
                Type__c = 'Proforma Invoice',
                ObjectType__c = 'PaymentPlanSchedule__c',
                Active__c = true,
                IsDocgen__c = false,
                IsSystemUpload__c = false
            );
            DocumentType__c dtOc = new DocumentType__c(
                Type__c = 'Proforma Invoice',
                ObjectType__c = 'LeasingOrdersOtherCharges__c',
                Active__c = true,
                IsDocgen__c = false,
                IsSystemUpload__c = false
            );
            insert new List<DocumentType__c>{ dtPps, dtOc };
        }

        Document__c docPps = new Document__c(
            PaymentPlanSchedule__c = scheduleWithRef.Id,
            Document_Name__c = 'Proforma Invoice'
        );
        insert docPps;

        Document__c docOc = new Document__c(
            LeasingOrdersOtherCharges__c = ocWithRef.Id,
            Document_Name__c = 'Proforma Invoice'
        );
        insert docOc;
    }

    @IsTest
    static void testPaymentPlanConstructorWithRef() {
        PaymentPlanSchedule__c schedule = [SELECT Id FROM PaymentPlanSchedule__c WHERE RefDocno__c = 'PRO-REF-001' LIMIT 1];

        Test.setCurrentPage(new PageReference('/apex/PaymentPlanProformaInvoicePDF'));
        ApexPages.currentPage().getParameters().put('id', schedule.Id);

        Test.startTest();
        LeasingProformaInvoicePDFHandler handler = new LeasingProformaInvoicePDFHandler();
        Test.stopTest();

        System.assertEquals(false, handler.hasError);
        System.assertEquals('PRO-REF-001', handler.invoiceNo);
        System.assertNotEquals(null, handler.amount);
        System.assertNotEquals(null, handler.totalAmount);
        System.assertEquals(true, handler.isVATApplied);
        System.assertEquals('The above mentioned amount is inclusive of VAT.', handler.vatDisclaimerText);
        System.assertEquals('Test Leasing Company', handler.leasingCompanyName);
        System.assertEquals('Test Proforma Account', handler.customerName);
        System.assertEquals('Bloom Central', handler.propertyName);
        System.assertNotEquals(null, handler.amountInWords);
        System.assertEquals('1234567890', handler.accNumber);
        System.assertEquals('First Abu Dhabi Bank', handler.bankName);
        System.assertEquals('AE123456789012345678901', handler.IBAN);
        System.assertEquals('FABUAEAD', handler.swiftCode);
    }

    @IsTest
    static void testPaymentPlanConstructorFallbackWithoutRef() {
        PaymentPlanSchedule__c schedule = [SELECT Id, Name FROM PaymentPlanSchedule__c WHERE RefDocno__c = null LIMIT 1];

        Test.setCurrentPage(new PageReference('/apex/PaymentPlanProformaInvoicePDF'));
        ApexPages.currentPage().getParameters().put('id', schedule.Id);

        Test.startTest();
        LeasingProformaInvoicePDFHandler handler = new LeasingProformaInvoicePDFHandler();
        Test.stopTest();

        System.assertEquals(false, handler.hasError);
        System.assertEquals(schedule.Name, handler.invoiceNo);
        System.assertEquals(20000, handler.amount);
        System.assertEquals(20000, handler.totalAmount);
        System.assertEquals(false, handler.isVATApplied);
        System.assertEquals('The above mentioned amount is exclusive of VAT.', handler.vatDisclaimerText);
    }

    @IsTest
    static void testOtherChargeConstructorWithRef() {
        LeasingOrdersOtherCharges__c oc = [SELECT Id FROM LeasingOrdersOtherCharges__c WHERE RefDocno__c = 'OC-PRO-001' LIMIT 1];

        Test.setCurrentPage(new PageReference('/apex/LeasingOtherChargeProformaInvoice'));
        ApexPages.currentPage().getParameters().put('id', oc.Id);

        Test.startTest();
        LeasingProformaInvoicePDFHandler handler = new LeasingProformaInvoicePDFHandler();
        Test.stopTest();

        System.assertEquals(false, handler.hasError);
        System.assertEquals('OC-PRO-001', handler.invoiceNo);
        System.assertEquals(1050, handler.amount);
        System.assertEquals(1050, handler.totalAmount);
        System.assertEquals(true, handler.isVATApplied);
        System.assertEquals('The above mentioned amount is inclusive of VAT.', handler.vatDisclaimerText);
        System.assertEquals('Test Leasing Company', handler.leasingCompanyName);
        System.assertEquals('Test Proforma Account', handler.customerName);
        System.assertNotEquals(null, handler.amountInWords);
    }

    @IsTest
    static void testOtherChargeConstructorFallbackWithoutRef() {
        LeasingOrdersOtherCharges__c oc = [SELECT Id, Name FROM LeasingOrdersOtherCharges__c WHERE RefDocno__c = null LIMIT 1];

        Test.setCurrentPage(new PageReference('/apex/LeasingOtherChargeProformaInvoice'));
        ApexPages.currentPage().getParameters().put('id', oc.Id);

        Test.startTest();
        LeasingProformaInvoicePDFHandler handler = new LeasingProformaInvoicePDFHandler();
        Test.stopTest();

        System.assertEquals(false, handler.hasError);
        System.assertEquals(oc.Name, handler.invoiceNo);
        System.assertEquals(5000, handler.amount);
        System.assertEquals(5000, handler.totalAmount);
        System.assertEquals(false, handler.isVATApplied);
        System.assertEquals('The above mentioned amount is exclusive of VAT.', handler.vatDisclaimerText);
    }

    @IsTest
    static void testGenerateAndAttachPdfForPaymentPlan() {
        PaymentPlanSchedule__c schedule = [SELECT Id FROM PaymentPlanSchedule__c WHERE RefDocno__c = 'PRO-REF-001' LIMIT 1];

        Test.startTest();
        String cvId = LeasingProformaInvoicePDFHandler.generateAndAttachPdf(schedule.Id);
        Test.stopTest();

        System.assertNotEquals(null, cvId, 'ContentVersion ID should not be null');
        ContentVersion cv = [SELECT Id, Title FROM ContentVersion WHERE Id = :cvId];
        System.assertEquals('Proforma Invoice', cv.Title);
    }

    @IsTest
    static void testGenerateAndAttachPdfForOtherChargeAutoCreateDoc() {
        // ocNoRef does NOT have an existing Document__c, tests getOrCreateDocument
        LeasingOrdersOtherCharges__c oc = [SELECT Id FROM LeasingOrdersOtherCharges__c WHERE RefDocno__c = null LIMIT 1];

        Test.startTest();
        String cvId = LeasingProformaInvoicePDFHandler.generateAndAttachPdf(oc.Id);
        Test.stopTest();

        System.assertNotEquals(null, cvId, 'ContentVersion ID should not be null');
        ContentVersion cv = [SELECT Id, Title FROM ContentVersion WHERE Id = :cvId];
        System.assertEquals('Proforma Invoice', cv.Title);

        List<Document__c> createdDocs = [SELECT Id, Document_Name__c, DocumentType__c FROM Document__c WHERE LeasingOrdersOtherCharges__c = :oc.Id AND Document_Name__c = 'Proforma Invoice'];
        System.assertEquals(1, createdDocs.size(), 'Document placeholder should have been created');
        System.assertEquals('Proforma Invoice', createdDocs[0].Document_Name__c);
    }

    @IsTest
    static void testPropertyNameFallbackToProject() {
        LeasingOrder__c order = [SELECT Id FROM LeasingOrder__c LIMIT 1];
        order.PropertyName__c = null;
        update order;

        PaymentPlanSchedule__c schedule = [SELECT Id FROM PaymentPlanSchedule__c WHERE RefDocno__c = 'PRO-REF-001' LIMIT 1];
        Test.setCurrentPage(new PageReference('/apex/PaymentPlanProformaInvoicePDF'));
        ApexPages.currentPage().getParameters().put('id', schedule.Id);

        Test.startTest();
        LeasingProformaInvoicePDFHandler handler = new LeasingProformaInvoicePDFHandler();
        Test.stopTest();

        System.assertEquals('Test Project', handler.propertyName);
    }

    @IsTest
    static void testErrorHandling() {
        // 1. Null ID in page context
        Test.setCurrentPage(new PageReference('/apex/PaymentPlanProformaInvoicePDF'));
        LeasingProformaInvoicePDFHandler nullHandler = new LeasingProformaInvoicePDFHandler();
        System.assertEquals(false, nullHandler.hasError);

        // 2. Unsupported SObject ID (Account Id)
        Account acc = [SELECT Id FROM Account LIMIT 1];
        ApexPages.currentPage().getParameters().put('id', acc.Id);
        LeasingProformaInvoicePDFHandler invalidHandler = new LeasingProformaInvoicePDFHandler();
        System.assertEquals(true, invalidHandler.hasError);

        // 3. generateAndAttachPdf with null
        try {
            LeasingProformaInvoicePDFHandler.generateAndAttachPdf(null);
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e != null);
        }

        // 4. generateAndAttachPdf with unsupported SObject ID
        try {
            LeasingProformaInvoicePDFHandler.generateAndAttachPdf(acc.Id);
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e != null);
        }
    }
}