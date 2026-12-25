@isTest
public class SalesOrderServiceTest {
    
    private static final String SAP_INTEGRATION_TYPE = 'SALESORDER_SAP_INTEGRATION';
    private static final String SAP_ACTION_INSERT = 'Insert';
    private static final String SAP_ACTION_CANCEL = 'CANCEL';
    private static final String SAP_ACTION_UPDATE = 'Update';
    private static final String SAP_CONTRACT_NO = 'P100009999';
    private static final String SAP_CONTRACT_UNIQUE_NO = '1020P100009999';
    private static final String COMPANY_CODE = '1020';
    
    
    @TestSetup
    static void setupTestData(){
        
        // Test data for Project__c and related Units
        Account account = TestDataFactory.createPersonalAccount('Lastname', '01010101', '1234567890', 'test@gmail.com');
        account.CustomerType__c = 'Resident';
        INSERT account;
        
        Account acc = TestDataFactory.createBrokerAccount('test', false, '1122334455');
        insert acc;
        
        //Test data for Project__c and related Units
        Project__c project = TestDataFactory.createProject('ProjectTest', Date.today() - 1);
        insert project;
        
        Unit__c u = TestDataFactory.createUnit(project.Id, 'A1-G01', 'Unassigned');
        u.Project__c = project.Id;
        u.RegistrationDate__c = Date.today();
        insert u;
        
        Opportunity opp = TestDataFactory.createOpportunity(null, null,null, acc.Id, null, null, null, null);
        opp.ADHAApplicationNumber__c = '123456';
        opp.ADHAStatus__c = 'Init';
        insert opp;
        
        SalesOrder__c salesOrder = TestDataFactory.createSalesOrder(account.Id, opp.Id, null, null, u.Id, 100.00);
        //salesOrder.DocumentUploadedDate__c = Date.today();
        salesOrder.UnitRegistrationDate__c = Date.today();
        salesOrder.Status__c='Sold';
        insert salesOrder;
        
        DocumentType__c dc1 = TestDataFactory.createDocumentType('Sales Order', 'Emirates ID');
        INSERT dc1;
        DocumentType__c dc2 = TestDataFactory.createDocumentType('Sales Order' , 'Passport');
        INSERT dc2;
        DocumentType__c dc3 = TestDataFactory.createDocumentType('Sales Order', 'SPA - Signed');
        INSERT dc3;
        
        Document__c testDocument = TestDataFactory.createDoc(dc1.Id, salesOrder.Id, null);
        testDocument.Document_Name__c = 'Emirates ID';
        testDocument.ContentDocumentId__c = '001001';
        insert testDocument;
        // Create test Document__c record
        Document__c testDocument2 = TestDataFactory.createDoc(dc2.Id, salesOrder.Id, null);
        testDocument.Document_Name__c = 'Passport';
        testDocument2.ContentDocumentId__c = '001002';
        insert testDocument2;
        // Create test Document__c record
        Document__c testDocument3 = TestDataFactory.createDoc(dc3.Id, salesOrder.Id, null);
        testDocument.Document_Name__c = 'SPA - Signed';
        testDocument3.ContentDocumentId__c = '001003';
        insert testDocument3;
        
    }
    
    @isTest
    static void Testmethod1(){
        SalesOrderService service = SalesOrderService.getInstance();
        
        List<SalesOrder__c> soList = [SELECT Id, Unit__c FROM SalesOrder__c LIMIT 1];
        List<Opportunity> oppList = [SELECT Id FROM Opportunity LIMIT 1];
        List<Account> acc = [SELECT Id FROM Account];
        List<Project__c> projectList = [SELECT Id FROM Project__c];
        Test.startTest();
        List<SalesOrder__c> soLists = service.updateSalesOrders(soList);
        List<SalesOrder__c> soListTWO = service.getSalesOrdersNOtherChargesByIds(new Set<Id>{acc[0].Id},new Set<Id>{projectList[0].Id}, 10000);
        SalesOrder__c soRec = service.getSalesOrderByUnit(soList[0].Unit__c);
        List<SalesOrder__c> soListTHREE = service.getSalesOrderByUnitIds(new Set<Id>{soList[0].Unit__c});
        List<SalesOrder__c> soListOpp = service.getSalesOrdersByOppIds(new Set<Id>{oppList[0].Id});
        SalesOrder__c so = service.getSalesOrderById(soList[0].Id);
        List<SalesOrder__c> activeSOList = service.getActiveSalesOrdersByAccountId(acc[0].Id);
        Test.stopTest();
        
        System.assertEquals(1, soLists.size(), 'Size should match');
        
    }
    
    
    @isTest
    static void Testmethod2and3(){
        SalesOrderService service = SalesOrderService.getInstance();
        
        List<SalesOrder__c> soList = [SELECT Id FROM SalesOrder__c LIMIT 1];
        Set<Id> soSet = new Set<Id>();
        for(SalesOrder__c soL :soList ){
            soSet.add(soL.Id);
        }
        Test.startTest();
        List<SalesOrder__c> soLists1 = service.getSalesOrdersByIds(soSet); 
        List<SalesOrder__c> soLists2 = service.getUnitRegisteredSalesOrders(soSet); 
        List<SalesOrder__c> soLists3 = service.getNewSalesOrdersByIds(soSet);
        SalesOrder__c soRec = service.getSalesOrdersById(soList[0].Id);
        Test.stopTest();
        
        System.assertEquals(1, soLists1.size(), 'Size should match');
        
    }
    
    @isTest
    static void Testmethod4(){
        SalesOrderService service = SalesOrderService.getInstance();
        
        List<SalesOrder__c> soList = [SELECT Id FROM SalesOrder__c LIMIT 1];
        Test.startTest();
        List<SalesOrder__c> soLists = service.getSalesOrdersWithDocuments(new List<String>{soList[0].id}); 
        Test.stopTest();
        
        System.assertEquals(1, soLists.size(), 'Size should match');
        
    }
    
    @isTest
    static void testGetSalesOrder(){
        SalesOrderService service = SalesOrderService.getInstance();
        
        List<SalesOrder__c> soList = [SELECT Id, DocumentUploadedDate__c FROM SalesOrder__c LIMIT 1];
        System.debug('soList ---------->:' + soList);
        Test.startTest();
        List<SalesOrder__c> soLists = service.getSalesOrders(new List<String>{soList[0].id}, soList[0].DocumentUploadedDate__c); 
        Test.stopTest();
        
        System.assertEquals(1, soLists.size(), 'Size should match');
        
    }
    
    @isTest
    static void testGetSalesOrdersWithDocuments(){
        SalesOrderService service = SalesOrderService.getInstance();
        
        List<SalesOrder__c> soList = [SELECT Id, DocumentUploadedDate__c FROM SalesOrder__c LIMIT 1];
        System.debug('soList ---------->:' + soList);
        Test.startTest();
        List<SalesOrder__c> soLists = service.getSalesOrdersWithDocuments(new List<String>{soList[0].id}); 
        Test.stopTest();
        
        System.assertEquals(1, soLists.size(), 'Size should match');
        
    }
    
    @isTest
    static void testUpdateDocumentUploadDate() {
        List<SalesOrder__c> soLists = [SELECT Id, DocumentUploadedDate__c, Account__r.CustomerType__c, 
                                       (SELECT Id, DocumentType__r.Type__c FROM Documents__r)
                                       FROM SalesOrder__c LIMIT 1];
        System.debug('soLists -------> ' +soLists);
        
        Test.startTest();
        SalesOrderService service = SalesOrderService.getInstance();
        service.updateDocumentUploadDate(new Set<String>{soLists[0].id});
        //Test.stopTest();
        
        
        //Account acc = [SELECT Id, CustomerType__c,(SELECT Id,DocumentType__r.Type__c FROM Document__c WHERE DocumentType__r.Type__c = 'Passport') FROM Account WHERE DocumentType__c = 'Passport' LIMIT 1];
        Account acc = [select id from Account limit 1];
        acc.CustomerType__c = 'GCC';
        update acc;
        
        //List<SalesOrder__c> soLists2 = [SELECT Id, DocumentUploadedDate__c, Account__r.CustomerType__c, 
        //(SELECT Id, DocumentType__r.Type__c FROM Documents__r)
        //FROM SalesOrder__c LIMIT 1];
        List<Document__c> soLists2 = [SELECT Id, Account__r.CustomerType__c,DocumentType__r.Type__c, SalesOrder__c,SalesOrder__r.Account__r.CustomerType__c FROM Document__c where SalesOrder__c!=null];
        
        System.debug('soLists2'+soLists2[1].SalesOrder__r.Account__r.CustomerType__c);
        //Test.startTest();
        service.updateDocumentUploadDate(new Set<String>{soLists2[1].SalesOrder__c});
        Test.stopTest();
        
    }
    /*@isTest
static void testGetSoldSalesOrdersByAccountIds(){
SalesOrderService service = SalesOrderService.getInstance();

Account acc = [select id,Status__c from Account limit 1];

Test.startTest();
List<SalesOrder__c> soLists = service.getSoldSalesOrdersByAccountIds(new Set<Id>{acc.id}); 
Test.stopTest();

System.assertEquals(1, soLists.size(), 'Size should match');

}*/
    @isTest
    static void testGetSalesOrdersMap(){
        SalesOrderService service = SalesOrderService.getInstance();
        
        List<SalesOrder__c> soList = [SELECT Id, DocumentUploadedDate__c FROM SalesOrder__c LIMIT 1];
        
        Test.startTest();
        Map<ID, SalesOrder__c> soMap = service.getSalesOrdersMap(new Set<Id>{soList[0].id}); 
        Test.stopTest();
        
        System.assertEquals(1, soMap.size(), 'Size should match');
        
    }
    
    @isTest
    static void testGetSalesOrdersWithInstallment(){
        SalesOrderService service = SalesOrderService.getInstance();
        
        List<SalesOrder__c> soList = [SELECT Id, DocumentUploadedDate__c FROM SalesOrder__c LIMIT 1];
        
        Test.startTest();
        List<SalesOrder__c> soLists = service.getSalesOrdersWithInstallment(new Set<Id>{soList[0].id}); 
        Test.stopTest();
        
        System.assertEquals(1, soLists.size(), 'Size should match');
        
    }
    @isTest
    static void testPrepareIntegrationRecord(){
        SalesOrderService service = SalesOrderService.getInstance();
        SalesOrder__c salesOrder = [SELECT Id, DocumentUploadedDate__c FROM SalesOrder__c LIMIT 1];
        List<SalesOrder__c> soList = service.getADHASalesOrders(new Set<Id>{salesOrder.Id});
        
        Test.startTest();
        SalesOrder__c so = soList[0];
        
        // ============================================================
        // Scenario 1:
        // Status = Booked
        // SubStatus = Pending with Sales Manager
        // ============================================================
        so.Status__c = 'Booked';
        so.SubStatus__c = 'Pending with Sales Manager';
        
        IntegrationRecord__c integrationRec1 =
            service.prepareIntegrationRecord(so);
        
        System.assertNotEquals(
            null,
            integrationRec1,
            'Integration record should be created for Pending with Sales Manager'
        );
        
        
        // ============================================================
        // Scenario 2:
        // Status = Booked
        // SubStatus = Booking Forms Signed
        // ============================================================
        so.Status__c = 'Booked';
        so.SubStatus__c = 'Booking Forms Signed';
        
        IntegrationRecord__c integrationRec2 =
            service.prepareIntegrationRecord(so);
        
        System.assertNotEquals(
            null,
            integrationRec2,
            'Integration record should be created for Booking Forms Signed'
        );
        
        
        // ============================================================
        // Scenario 3:
        // Status = Sold
        // SubStatus != SPA Counter Signed
        // ============================================================
        so.Status__c = 'Sold';
        so.SubStatus__c = 'Some Other Sub Status';
        
        IntegrationRecord__c integrationRec3 =
            service.prepareIntegrationRecord(so);
        
        System.assertNotEquals(
            null,
            integrationRec3,
            'Integration record should be created for Reservation Agreement Signed'
        );
        
        
        // ============================================================
        // Scenario 4:
        // Status = Sold
        // SubStatus = SPA Counter Signed
        // ============================================================
        so.Status__c = 'Sold';
        so.SubStatus__c = 'SPA Counter Signed';
        
        IntegrationRecord__c integrationRec4 =
            service.prepareIntegrationRecord(so);
        
        System.assertNotEquals(
            null,
            integrationRec4,
            'Integration record should be created for SPA Signed'
        );
        
        
        // Existing assertion
        System.assertEquals(
            '123456',
            integrationRec4.Param1__c,
            'Param1 should be 123456'
        );
        IntegrationRecord__c integrationRec = service.prepareIntegrationRecord(soList[0]); 
        Test.stopTest();
        Assert.areEqual('123456',integrationRec.Param1__c,'param1 should be 123456');
        
    }
    
    @isTest
    static void testUpdateSalesOrdersWithoutTrigger(){
        SalesOrderService service = SalesOrderService.getInstance(); 
        Test.startTest();
        List<SalesOrder__c> soList = [SELECT Id, Status__c FROM SalesOrder__c LIMIT 1];
        soList[0].Status__c = 'Cancelled';
        List<SalesOrder__c> soLists = service.updateSalesOrdersWithoutTrigger(soList); 
        Test.stopTest();
        System.assertEquals('Cancelled', soLists[0].Status__c, 'Status should match');   
    }
    
    @isTest
    static void testGetSalesOrderMultiple(){
        SalesOrderService service = SalesOrderService.getInstance(); 
        Test.startTest();
        List<SalesOrder__c> soList = [SELECT Id, Status__c FROM SalesOrder__c LIMIT 1];
        Set<Id> salesOrderIdSet = new Set<Id>{soList[0].Id};
            service.getSalesOrderWithInstallmentAndReceiptAllocation(String.valueOf(soList[0].Id));
        service.getSalesOrderWithInstallmentLinesReceiptAllocation(String.valueOf(soList[0].Id));
        service.getSalesOrdersWithJointOwner(salesOrderIdSet);
        service.getSalesOrdersWithOpportunityAndAgency(salesOrderIdSet);
        Test.stopTest();  
    }
    @isTest
    static void testAdditionalSalesOrderMethods() {
        
        SalesOrderService service = SalesOrderService.getInstance();
        
        // Get existing test data
        SalesOrder__c salesOrder = [SELECT Id, Account__c, Status__c FROM SalesOrder__c LIMIT 1];
        Account account = [SELECT Id FROM Account WHERE Id = :salesOrder.Account__c LIMIT 1];
        
        Test.startTest();
        SalesOrder__c salesOrderByCase = service.getSalesOrderByCaseId(salesOrder.Id);
        System.assertNotEquals(null,salesOrderByCase,'Sales Order should be returned by getSalesOrderByCaseId');
        System.assertEquals(salesOrder.Id,salesOrderByCase.Id,'Returned Sales Order Id should match');
        
        List<SalesOrder__c> salesOrdersByAccount = service.getSalesOrdersByAccountIds(account.Id);
        System.assertEquals(1,salesOrdersByAccount.size(),'One Sales Order should be returned for the Account');
        System.assertEquals(account.Id,salesOrdersByAccount[0].Account__c,'Sales Order Account should match');
        
        Set<Id> accountIds = new Set<Id>{ account.Id };
        Set<String> invalidStatuses = new Set<String>{'Cancelled'};
        List<SalesOrder__c> segmentSalesOrders = service.getSalesOrdersByAccountIdsForSegment(accountIds,invalidStatuses);
        System.assertEquals(1,segmentSalesOrders.size(),'Sales Order should be returned because its status is not invalid');
        
        JointOwner__c joinOwner = new JointOwner__c(SalesOrder__c = salesOrder.Id,Email__c = 'jointowner@test.com');
        insert joinOwner;
        List<String> emailList = service.getJointOwnerEmails(salesOrder.Id);
        System.assertEquals(1,emailList.size(),'One Joint Owner email should be returned');
        System.assertEquals('jointowner@test.com',emailList[0],'Joint Owner email should match');
        Test.stopTest();
    }

    /******************************* SalesOrder SAP Integration - getIntegrationRecord *******************************/
    
    private static SalesOrder__c getSalesOrderForSAP() {
        SalesOrder__c objSalesOrder = [SELECT Id FROM SalesOrder__c LIMIT 1];
        return SalesOrderService.getInstance().getSalesOrdersByIds(new Set<Id>{objSalesOrder.Id})[0];
    }
    
    @isTest
    static void testGetIntegrationRecordForSAPCreate() {
        SalesOrder__c objSalesOrder = getSalesOrderForSAP();
        objSalesOrder.SAP_Contract_No__c = null;
        objSalesOrder.Company_Code__c = COMPANY_CODE;
        objSalesOrder.BookingDate__c = Date.newInstance(2026, 10, 28);
        objSalesOrder.Reserved_Date__c = Date.newInstance(2026, 10, 16);
        objSalesOrder.SellingPrice__c = 1500000;
        
        Test.startTest();
        IntegrationRecord__c integrationRecord = SalesOrderService.getInstance().getIntegrationRecord(objSalesOrder);
        Test.stopTest();
        
        System.assertEquals(SAP_INTEGRATION_TYPE, integrationRecord.Type__c, 'Type should be SALESORDER_SAP_INTEGRATION.');
        System.assertEquals(SAP_ACTION_INSERT, integrationRecord.Action__c, 'A Sales Order without SAP Contract No should be sent as Insert.');
        System.assertEquals(String.valueOf(objSalesOrder.Id), integrationRecord.RecordId__c, 'Record Id should be the Sales Order Id.');
        System.assertEquals(objSalesOrder.Name, integrationRecord.Param1__c, 'Param1 should be the Sales Order Name.');
        System.assertEquals(COMPANY_CODE, integrationRecord.Param2__c, 'Param2 should be the Company Code.');
        System.assertEquals('1500000', integrationRecord.Param27__c, 'Param27 should be the Selling Price.');
    }
    
    @isTest
    static void testGetIntegrationRecordForSAPCancel() {
        SalesOrder__c objSalesOrder = getSalesOrderForSAP();
        objSalesOrder.SAP_Contract_No__c = SAP_CONTRACT_NO;
        objSalesOrder.Company_Code__c = COMPANY_CODE;
        objSalesOrder.Status__c = 'Cancelled';
        objSalesOrder.SalesOrderCancelledDate__c = Date.newInstance(2026, 10, 20);
        
        Test.startTest();
        IntegrationRecord__c integrationRecord = SalesOrderService.getInstance().getIntegrationRecord(objSalesOrder);
        Test.stopTest();
        
        System.assertEquals(SAP_ACTION_CANCEL, integrationRecord.Action__c, 'A cancelled Sales Order with SAP Contract No should be sent as CANCEL.');
        System.assertEquals(COMPANY_CODE, integrationRecord.Param1__c, 'Param1 should be the Company Code.');
        System.assertEquals(objSalesOrder.Unit__r.Name, integrationRecord.Param2__c, 'Param2 should be the Unit Name.');
        System.assertEquals(SAP_CONTRACT_NO, integrationRecord.Param4__c, 'Param4 should be the SAP Contract No.');
        System.assertEquals(Utility.formatDateToYYYYMMDD(objSalesOrder.SalesOrderCancelledDate__c), integrationRecord.Param5__c, 'Param5 should be the Cancelled Date in YYYYMMDD format.');
        System.assertEquals(null, integrationRecord.Param6__c, 'CANCEL should send only Param1 - Param5.');
    }
    
    @isTest
    static void testGetIntegrationRecordForSAPUpdate() {
        SalesOrder__c objSalesOrder = getSalesOrderForSAP();
        objSalesOrder.SAP_Contract_No__c = SAP_CONTRACT_NO;
        objSalesOrder.SAP_Contract_Unique_No__c = SAP_CONTRACT_UNIQUE_NO;
        objSalesOrder.Status__c = 'Sold';
        objSalesOrder.Reserved_Date__c = Date.newInstance(2026, 10, 16);
        
        Test.startTest();
        IntegrationRecord__c integrationRecord = SalesOrderService.getInstance().getIntegrationRecord(objSalesOrder);
        Test.stopTest();
        
        System.assertEquals(SAP_ACTION_UPDATE, integrationRecord.Action__c, 'A Sales Order with SAP Contract No that is not cancelled should be sent as Update.');
        System.assertEquals(objSalesOrder.Name, integrationRecord.Param1__c, 'Param1 should be the Sales Order Name.');
        System.assertEquals('20261016', integrationRecord.Param3__c, 'Param3 should be the Reserved Date in YYYYMMDD format.');
        System.assertEquals(SAP_CONTRACT_UNIQUE_NO, integrationRecord.Param8__c, 'Param8 should be the SAP Contract Unique No.');
        System.assertEquals(SAP_CONTRACT_NO, integrationRecord.Param9__c, 'Param9 should be the SAP Contract No.');
        System.assertEquals('Sold', integrationRecord.Param10__c, 'Param10 should be the Status.');
        System.assertEquals(null, integrationRecord.Param12__c, 'Update should send only Param1 - Param11.');
    }
    
    /******************************* ADHA - prepareIntegrationRecord status scenarios *******************************/
    
    @isTest
    static void testPrepareIntegrationRecordADHAStatuses() {
        SalesOrderService service = SalesOrderService.getInstance();
        SalesOrder__c salesOrder = [SELECT Id FROM SalesOrder__c LIMIT 1];
        SalesOrder__c objSalesOrder = service.getADHASalesOrders(new Set<Id>{salesOrder.Id})[0];
        Map<String, String> expectedStatusBySubStatus = new Map<String, String>{
            'Booked|Reservation Form Under Customer Signature' => 'DEV_SALES_OFFER_GENERATED',
            'Reserved|Bloom Signed Reservation Form' => 'DEV_RESERVATION_AGREEMENT_SIGNED',
            'Sold|Bloom Signed SPA' => 'DEV_SPA_SIGNED',
            'Book Cancelled|Cancellation Completed' => 'DEV_INITIAL_CANCEL'
        };
        Map<String, String> actualStatusBySubStatus = new Map<String, String>();
        
        Test.startTest();
        for(String statusKey : expectedStatusBySubStatus.keySet()){
            objSalesOrder.Status__c = statusKey.substringBefore('|');
            objSalesOrder.SubStatus__c = statusKey.substringAfter('|');
            actualStatusBySubStatus.put(statusKey, service.prepareIntegrationRecord(objSalesOrder).Param2__c);
        }
        Test.stopTest();
        
        for(String statusKey : expectedStatusBySubStatus.keySet()){
            System.assertEquals(expectedStatusBySubStatus.get(statusKey), actualStatusBySubStatus.get(statusKey), 'ADHA status should match for ' + statusKey);
        }
    }
    
    /******************************* Remaining query methods *******************************/
    
    @isTest
    static void testRemainingQueryMethods() {
        SalesOrderService service = SalesOrderService.getInstance();
        SalesOrder__c salesOrder = [SELECT Id, Account__c FROM SalesOrder__c LIMIT 1];
        Account brokerAccount = [SELECT Id FROM Account WHERE Id != :salesOrder.Account__c LIMIT 1];
        List<String> invalidStatuses = new List<String>{'Cancelled'};
        
        Test.startTest();
        List<SalesOrder__c> jointOwnerSalesOrders = service.getAccountWithJointOwners(salesOrder.Id);
        List<SalesOrder__c> mobileAppSalesOrders = service.getMobileAppActiveSalesOrdersByAccountId(salesOrder.Account__c);
        Integer activeSalesOrderCount = service.getActiveSalesOrdersByPaymentPlanIds(null, invalidStatuses);
        List<SalesOrder__c> salesManagerSalesOrders = service.getSalesOrdersBySalesManager('Sold', new Set<Id>{UserInfo.getUserId()},
                                                                                           Date.today().year(), 1);
        Map<Id, Integer> countsWithDates = SalesOrderService.getSalesOrderCounts(brokerAccount.Id, new Set<Id>(), Date.today().addDays(-1), Date.today());
        Map<Id, Integer> countsWithoutDates = SalesOrderService.getSalesOrderCounts(brokerAccount.Id, new Set<Id>(), null, null);
        List<SalesOrder__c> filteredSalesOrders = SalesOrderService.runFilteredSalesOrderQuery('SELECT Id FROM SalesOrder__c');
        List<SalesOrder__c> agencySalesOrders = service.getSalesOrdersWithOpportunityAndAgency(new Set<Id>());
        Test.stopTest();
        
        System.assertEquals(1, jointOwnerSalesOrders.size(), 'Sales Order should be returned with its Joint Owners.');
        System.assertEquals(1, mobileAppSalesOrders.size(), 'Sold Sales Order should be returned for the mobile app.');
        System.assertEquals(1, activeSalesOrderCount, 'Sales Order without Payment Plan and not Cancelled should be counted.');
        System.assertEquals(0, salesManagerSalesOrders.size(), 'No Sales Order is sold for the running user in this quarter.');
        System.assertEquals(0, countsWithDates.size(), 'No broker agent Sales Orders exist for the date range.');
        System.assertEquals(0, countsWithoutDates.size(), 'No broker agent Sales Orders exist.');
        System.assertEquals(1, filteredSalesOrders.size(), 'Dynamic query should return the Sales Order.');
        System.assertEquals(0, agencySalesOrders.size(), 'Empty Id set should return an empty list.');
    }
}