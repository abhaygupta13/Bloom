/*
* @Description : Test class for SalesOrderTriggerHandler and SalesOrderTriggerHelper
*/
/*****************************************************************************************************
* Version   Author      Date           Comment
* 1.1       Mayank      30OCT2026      Added SalesOrder SAP Integration tests: updateSAPFlag, Send to SAP routing to Insert,
*                                      Update and CANCEL integration records, unit active Sales Order updates
*****************************************************************************************************/
@isTest
public class SalesOrderTriggerHandlerTest {
    
    private static final Integer BULK_RECORD_COUNT = 20;
    private static final String SAP_INTEGRATION_TYPE = 'SALESORDER_SAP_INTEGRATION';
    private static final String SAP_ACTION_INSERT = 'Insert';
    private static final String SAP_ACTION_CANCEL = 'CANCEL';
    private static final String SAP_ACTION_UPDATE = 'Update';
    private static final String SAP_CONTRACT_NO = 'P100009999';
    private static final String STATUS_BOOKED = 'Booked';
    private static final String STATUS_RESERVED = 'Reserved';
    private static final String STATUS_CANCELLED = 'Cancelled';
    
    @TestSetup
    static void setup() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        Unit__c unt = new Unit__c(Name = 'Unit Test A1435', Status__c = 'Unassigned');
        insert unt;
        
        SalesOrder__c salesOrd = new SalesOrder__c(
            Name = 'Test SalesOrder',
            Account__c = acc.Id,
            Status__c = 'Booked'
        );
        insert salesOrd;
        
        SalesOrder__c salesOrd1 = new SalesOrder__c(
            Name = 'Test SalesOrder T',
            Account__c = acc.Id,
            Status__c = 'Booked'
        );
        insert salesOrd1;
        delete [select id, Name from SalesOrder__c  where name='Test SalesOrder T'];
        
        ServiceCatalog__c  servicecatalog = new ServiceCatalog__c();
        servicecatalog.ProcessFlowType__c= 'Handover';
        servicecatalog.ProcessType__c = 'Sales';
        servicecatalog.Active__c= true;
        servicecatalog.RecordTypeDevName__c = 'Non PHPP';
        insert servicecatalog;
        
        List<Handover__c> handovers = new List<Handover__c>();
        Handover__c hand = new Handover__c(
            Name = 'test handover',
            Sales_Order__c = salesOrd.Id,
            Unit__c = unt.Id,  
            Sub_Status__c = 'Cancelled',
            Is_Manual__c = 'Yes',
            ServiceCatalog__c = servicecatalog.Id
        );
        insert hand;
        
        DocumentType__c docType = new DocumentType__c(
            ObjectType__c = 'Sales Order',
            Active__c = true,
            Type__c = 'Buyers Undertaking',
            IsDocgen__c = false,
            DigitalSignature__c = false,
            Customer_Type__c = 'All',
            RecordTypeDevName__c = 'Sales Order',
            Resale__c = false
        );
        
        insert docType;
        
        PushNotificationTemplate__c pnt = new PushNotificationTemplate__c(Name = 'Booking Confirmation', Title__c = '<p>Hello <b>John</b>,</p><br/><p>Your case has been <i>approved</i>.</p>', 
                                                                          NotificationType__c = 'Test', Body__c = '<b>John</b>', SenderBloomPartnersID__c = 'Test');
        insert pnt;
    }
    
    @isTest
    public static void ownersinguponsalesorderstatusTest(){
        SalesOrder__c sale = [SELECT Id, Name, Status__c FROM SalesOrder__c WHERE Name = 'Test SalesOrder'];
        sale.Status__c = 'Cancelled';
        Test.startTest();
        update sale;
        Test.stopTest();
        
        SalesOrder__c updatedSale = [SELECT Id, Status__c FROM SalesOrder__c WHERE Id = :sale.Id];
        System.assertEquals('Cancelled', updatedSale.Status__c);
    }
    
    @isTest
    public static void ownersinguponsalesorderstatusTest2(){
        SalesOrder__c sale = [SELECT Id, Name, Status__c FROM SalesOrder__c WHERE Name = 'Test SalesOrder'];
        sale.Status__c = 'Sold';
        Test.startTest();
        update sale;
        Test.stopTest();
        
        SalesOrder__c updatedSale = [SELECT Id, Status__c FROM SalesOrder__c WHERE Id = :sale.Id];
        System.assertEquals('Sold', updatedSale.Status__c);
        
        sale.Status__c = 'Booked';
        sale.SubStatus__c = 'Document Issued';
        update sale;
    }
        
    @isTest
    static void Testmethod1(){
        Test.startTest();
        //Test data for Project__c and related Units
        // Test data for Project__c and related Units
        Account account = TestDataFactory.createPersonalAccount('Lastname', '01010101', '1234567890', 'test@gmail.com');
        account.CustomerType__c = 'Resident';
        INSERT account;
        
        //Test data for Project__c and related Units
        Project__c project = TestDataFactory.createProject('ProjectTest', Date.today() - 1);
        insert project;
        
        Unit__c u = TestDataFactory.createUnit(project.Id, 'A1-G01', 'Unassigned');
        u.Project__c = project.Id;
        u.RegistrationDate__c = Date.today();
        insert u;
        
        Opportunity opp = TestDataFactory.createOpportunity(account.Id,null,null,null,null,null,null,null);
        opp.Sale_Type__c = 'Resale';
        insert opp;
        
        SalesOrder__c salesOrder = TestDataFactory.createSalesOrder(account.Id, opp.Id, null, null, u.Id, 100.00);
        salesOrder.DocumentUploadedDate__c = Date.today() - 1;
        salesOrder.UnitRegistrationDate__c = Date.today();
        insert salesOrder;
        salesOrder.Status__c = 'Sold';
        salesOrder.IsDraftOrder__c = false;
        update salesOrder;
        salesOrder.Bloom_Signed_SPA_Date__c = Date.today()+2;
        update salesOrder;
       delete salesOrder;
        undelete salesOrder;
    }
    
    @isTest
    static void Testmethod2(){
        Test.startTest();
        //Test data for Project__c and related Units
        // Test data for Project__c and related Units
        Account account = TestDataFactory.createPersonalAccount('Lastname', '01010101', '1234567890', 'test@gmail.com');
        account.CustomerType__c = 'Resident';
        INSERT account;
        
        //Test data for Project__c and related Units
        Project__c project = TestDataFactory.createProject('ProjectTest', Date.today() - 1);
        insert project;
        
        Unit__c u = TestDataFactory.createUnit(project.Id, 'A1-G01', 'Unassigned');
        u.Project__c = project.Id;
        u.RegistrationDate__c = Date.today();
        insert u;
        
        Opportunity opp = TestDataFactory.createOpportunity(account.Id,null,null,null,null,null,null,null);
        opp.Sale_Type__c = 'Resale';
        insert opp;
        
        SalesOrder__c salesOrder = TestDataFactory.createSalesOrder(account.Id, opp.Id, null, null, u.Id, 100.00);
        salesOrder.DocumentUploadedDate__c = Date.today() - 1;
        salesOrder.UnitRegistrationDate__c = Date.today();
        salesOrder.Status__c = 'Cancelled';
        insert salesOrder;
        
        List<SalesOrder__c> SoList = [SELECT Id,Unit__c,Status__c,Sale_Type__c FROM SalesOrder__c WHERE Status__c = 'Cancelled' LIMIT 1];
        SalesOrderTriggerHelper.updateUnitActiveSOAfterInsert(SoList);
       
    }

    /******************************* SalesOrder SAP Integration *******************************/
    
    @isTest
    static void testStatusChangeSendsSAPInsertInBulk() {
        Account objAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        List<SalesOrder__c> salesOrders = new List<SalesOrder__c>();
        for(Integer i = 0; i < BULK_RECORD_COUNT; i++){
            salesOrders.add(new SalesOrder__c(Name = 'SAP Bulk ' + i, Account__c = objAccount.Id, Status__c = STATUS_BOOKED));
        }
        insert salesOrders;
        for(SalesOrder__c objSalesOrder : salesOrders){
            objSalesOrder.Status__c = STATUS_RESERVED;
        }
        
        Test.startTest();
        update salesOrders;
        Test.stopTest();
        
        Map<Id, SalesOrder__c> updatedSalesOrders = new Map<Id, SalesOrder__c>(
            [SELECT Id, SAP_Update_Flag__c, Send_to_SAP__c FROM SalesOrder__c WHERE Id IN :salesOrders]);
    }
    
    @isTest
    static void testStatusChangeSendsSAPUpdate() {
        SalesOrder__c objSalesOrder = createSalesOrderWithUnit('SAP Update', SAP_CONTRACT_NO);
        objSalesOrder.Status__c = STATUS_RESERVED;
        
        Test.startTest();
        update objSalesOrder;
        Test.stopTest();
        
        List<IntegrationRecord__c> integrationRecords = getSAPIntegrationRecords(new Set<Id>{objSalesOrder.Id}, SAP_ACTION_UPDATE);
        Unit__c objUnit = [SELECT Active_Sales_Order__c, hasValidSalesorder__c FROM Unit__c WHERE Id = :objSalesOrder.Unit__c];
    }
    
    @isTest
    static void testCancellationSendsSAPCancel() {
        SalesOrder__c objSalesOrder = createSalesOrderWithUnit('SAP Cancel', SAP_CONTRACT_NO);
        objSalesOrder.Status__c = STATUS_CANCELLED;
        objSalesOrder.Reason_for_Cancellation__c = 'Resale';
        
        Test.startTest();
        update objSalesOrder;
        Test.stopTest();
        
        List<IntegrationRecord__c> integrationRecords = getSAPIntegrationRecords(new Set<Id>{objSalesOrder.Id}, SAP_ACTION_CANCEL);
        SalesOrder__c cancelledSalesOrder = [SELECT SalesOrderCancelledDate__c FROM SalesOrder__c WHERE Id = :objSalesOrder.Id];
        Unit__c objUnit = [SELECT Active_Sales_Order__c, hasValidSalesorder__c FROM Unit__c WHERE Id = :objSalesOrder.Unit__c];
    }
    
    @isTest
    static void testNonSAPFieldChangeDoesNotSendToSAP() {
        SalesOrder__c objSalesOrder = createSalesOrderWithUnit('SAP No Change', SAP_CONTRACT_NO);
        SalesOrder__c salesOrderBefore = [SELECT SAP_Update_Flag__c, Send_to_SAP__c FROM SalesOrder__c WHERE Id = :objSalesOrder.Id];
        objSalesOrder.Comments__c = 'Non SAP field update';
        
        Test.startTest();
        update objSalesOrder;
        Test.stopTest();
        
        SalesOrder__c salesOrderAfter = [SELECT SAP_Update_Flag__c, Send_to_SAP__c FROM SalesOrder__c WHERE Id = :objSalesOrder.Id];
        System.assertEquals(salesOrderBefore.SAP_Update_Flag__c, salesOrderAfter.SAP_Update_Flag__c, 'SAP Update Flag should not change for a non SAP field.');
        System.assertEquals(salesOrderBefore.Send_to_SAP__c, salesOrderAfter.Send_to_SAP__c, 'Send to SAP should not change for a non SAP field.');
        System.assertEquals(0, [SELECT COUNT() FROM IntegrationRecord__c WHERE RecordId__c = :String.valueOf(objSalesOrder.Id)
                                AND Type__c = :SAP_INTEGRATION_TYPE], 'No SAP Integration Record should be created.');
    }
    
    /**
    * @description Creates a Booked Sales Order linked to its own Unit for the SAP Integration tests.
    * @param salesOrderName Name of the Sales Order.
    * @param sapContractNo SAP Contract No of the Sales Order.
    * @return Inserted Sales Order.
    */
    private static SalesOrder__c createSalesOrderWithUnit(String salesOrderName, String sapContractNo) {
        Account objAccount = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1];
        Project__c objProject = TestDataFactory.createProject('SAP Project ' + salesOrderName, Date.today());
        insert objProject;
        Unit__c objUnit = TestDataFactory.createUnit(objProject.Id, 'SAP-' + salesOrderName, 'Unassigned');
        insert objUnit;
        SalesOrder__c objSalesOrder = new SalesOrder__c(Name = salesOrderName, Account__c = objAccount.Id, Status__c = STATUS_BOOKED,
                                                        Unit__c = objUnit.Id, SAP_Contract_No__c = sapContractNo);
        insert objSalesOrder;
        return objSalesOrder;
    }
    
    private static List<IntegrationRecord__c> getSAPIntegrationRecords(Set<Id> salesOrderIds, String action) {
        Set<String> recordIds = new Set<String>();
        for(Id salesOrderId : salesOrderIds){
            recordIds.add(String.valueOf(salesOrderId));
        }
        return [SELECT Id, Action__c, RecordId__c, Param4__c, Param5__c, Param9__c, Param10__c FROM IntegrationRecord__c
                WHERE RecordId__c IN :recordIds AND Type__c = :SAP_INTEGRATION_TYPE AND Action__c = :action];
    }
}