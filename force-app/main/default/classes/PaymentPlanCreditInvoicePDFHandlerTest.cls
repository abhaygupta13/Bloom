@IsTest
public class PaymentPlanCreditInvoicePDFHandlerTest {
    
    @testSetup
    static void setupData() {
        
        Account acc = new Account(Name = 'Test Account', UAEVATRegisterNumber__c = '100570428100003');
        insert acc;
        
        Company__c lc = new Company__c(Name = 'Test Leasing Company');
        insert lc;
        
        Project__c proj = new Project__c(Name = 'Test Project',Leasing_Company__c = lc.Id);
        insert proj;
        
        Unit__c unitRec = new Unit__c( Name = 'Unit-101');
        insert unitRec;
        
        LeasingOrder__c order = new LeasingOrder__c(Name = 'Test Leasing Order',Account__c = acc.Id,Project__c = proj.Id,
                                                    Unit__c = unitRec.Id,PropertyName__c = 'Bloom Marina');
        insert order;
        
        PaymentPlanSchedule__c schedule = new PaymentPlanSchedule__c(Name = 'Schedule 1',LeasingOrder__c = order.Id,Amount__c = 1000,
                                                           CreditAmount__c=542, PaymentStartDate__c = Date.today(), RefDocno__c = 'INV-001');
        insert schedule;
        
        Document__c doc = new Document__c(PaymentPlanSchedule__c = schedule.Id,Document_Name__c = 'Credit Invoice');
        insert doc;
    }
    
    @IsTest
    static void testConstructorExecution() {
        
        PaymentPlanSchedule__c schedule = [SELECT Id FROM PaymentPlanSchedule__c LIMIT 1];
        
        // Set VF page context
        Test.setCurrentPage(Page.PaymentPlanTaxInvoicePDF);
        ApexPages.currentPage().getParameters().put('id', schedule.Id);
        
        Test.startTest();
        PaymentPlanCreditInvoicePDFHandler handler = new PaymentPlanCreditInvoicePDFHandler();
        Test.stopTest();
        
        // Assertions – constructor populated values
        System.assertEquals('INV-001', handler.invoiceNo);
        System.assertNotEquals(null, handler.invoiceDate);
        //System.assertEquals(1000, handler.amount);
        //System.assertEquals(50, handler.vatAmount);
        //System.assertEquals(1050, handler.totalAmount);
        //System.assertNotEquals(null, handler.amountInWords);
        //System.assertEquals('Test Leasing Company', handler.leasingCompanyName);
    }
    
    @IsTest
    static void testGenerateAndAttachPdfWithExistingDoc() {
        PaymentPlanSchedule__c schedule = [SELECT Id FROM PaymentPlanSchedule__c LIMIT 1];

        Test.startTest();
        String contentVersionId = PaymentPlanCreditInvoicePDFHandler.generateAndAttachPdf(schedule.Id);
        Test.stopTest();

        System.assertNotEquals(null, contentVersionId, 'ContentVersion should be created');
        ContentVersion cv = [SELECT Id, Title FROM ContentVersion WHERE Id = :contentVersionId];
        System.assertEquals('Credit Invoice', cv.Title);
    }

    @IsTest
    static void testGenerateAndAttachPdfAutoCreateDoc() {
        PaymentPlanSchedule__c schedule = [SELECT Id FROM PaymentPlanSchedule__c LIMIT 1];
        delete [SELECT Id FROM Document__c WHERE PaymentPlanSchedule__c = :schedule.Id];

        Test.startTest();
        String contentVersionId = PaymentPlanCreditInvoicePDFHandler.generateAndAttachPdf(schedule.Id);
        Test.stopTest();

        System.assertNotEquals(null, contentVersionId, 'ContentVersion should be created');
        List<Document__c> docs = [SELECT Id, Document_Name__c FROM Document__c WHERE PaymentPlanSchedule__c = :schedule.Id AND Document_Name__c = 'Credit invoice'];
        System.assertEquals(1, docs.size(), 'Document placeholder should be auto-created');
    }
}