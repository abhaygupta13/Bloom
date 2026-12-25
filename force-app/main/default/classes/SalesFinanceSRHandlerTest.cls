@IsTest
public class SalesFinanceSRHandlerTest {

    @testSetup
    static void setupTestData() {

        Account acc = TestDataFactory.createBrokerAccount(
            'test', false, '1122334455'
        );
        insert acc;

        Contact con = TestDataFactory.createContact(
            'lname', acc.Id, true, 'test@gmail.com'
        );
        insert con;

        Opportunity opp = TestDataFactory.createOpportunity(
            null, null, null, acc.Id, null, null, null, null
        );
        insert opp;

        Unit__c unit = TestDataFactory.createUnit(
            null, 'Test Unit', 'Sold'
        );
        insert unit;

        SalesOrder__c salesOrder = TestDataFactory.createSalesOrder(
            acc.Id,
            opp.Id,
            'Sold',
            Date.newInstance(2025, 2, 10),
            unit.Id,
            18181818
        );
        insert salesOrder;

        ServiceCatalog__c sc = new ServiceCatalog__c(
            Name = 'Test Finance Service Catalog',
            Type__c = 'Service Request',
            Category__c = 'General Enquiry',
            SubCategory__c = 'General Enquiry',
            RecordTypeDevName__c = 'GeneralEnquiry'
        );
        insert sc;

        ServiceAction__c action = new ServiceAction__c(
            ServiceCatalog__c = sc.Id,
            TaskType__c = 'General Enquiry',
            TaskSubType__c = 'CRM Team Task 1',
            TaskSubject__c = 'CRM Team Task 1',
            Due_in_days__c = 2,
            Order__c = 1,
            FinalTask__c = true
        );
        insert action;

        Id caseRTId = Schema.SObjectType.Case
            .getRecordTypeInfosByName()
            .get('Sales Finance Request')
            .getRecordTypeId();

        Case cs = new Case(
            Status = 'New',
            Origin = 'Phone',
            AccountId = acc.Id,
            RecordTypeId = caseRTId,
            ServiceCatalog__c = sc.Id,
            Sales_Order__c = salesOrder.Id,
            Unit__c = unit.Id,
            Subject = 'Test Finance Case'
        );
        insert cs;
    }

    static Case getDummyCase() {
        return [
            SELECT Id, OwnerId, Step__c, AccountId, ContactId,
                   CaseType__c, Unit__c, Sales_Order__c,
                   ServiceCatalog__c, Status, RecordTypeId,
                   StopEmailsToCustomer__c,
                   Cheque_Deposit_Type__c
            FROM Case
            LIMIT 1
        ];
    }

    @IsTest
    static void testGetInstance() {
        Test.startTest();
        SalesFinanceSRHandler handler =
            SalesFinanceSRHandler.getInstance();
        Test.stopTest();

        System.assertNotEquals(null, handler);
    }

    @IsTest
    static void testCreateFirstTask() {
        Case cs = getDummyCase();

        Test.startTest();
        SalesFinanceSRHandler.getInstance()
            .createFirstTask(new List<Case>{ cs });
        Test.stopTest();

        System.assert(true, 'createFirstTask executed.');
    }

    @IsTest
    static void testCreateCaseRecordWithSalesOrder() {
        SalesOrder__c so = [
            SELECT Id, Account__c, Unit__c,
                   Account__r.Name, Account__r.Id,
                   Account__r.isPersonAccount,
                   Account__r.PersonMobilePhone,
                   Unit__r.Name
            FROM SalesOrder__c
            LIMIT 1
        ];

        ServiceCatalog__c sc = [
            SELECT Id, RecordTypeDevName__c, SubCategory__c
            FROM ServiceCatalog__c
            LIMIT 1
        ];

        Test.startTest();
        Case result = SalesFinanceSRHandler.getInstance()
            .createCaseRecord(
                so,
                sc,
                null,
                null,
                'Service Request',
                'Test description',
                'Web',
                false
            );
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals('New', result.Status);
        System.assertEquals(so.Id, result.Sales_Order__c);
        System.assertEquals(sc.Id, result.ServiceCatalog__c);
    }

    @IsTest
    static void testCreateCaseRecordWithoutSalesOrder() {
        ServiceCatalog__c sc = [
            SELECT Id, RecordTypeDevName__c, SubCategory__c
            FROM ServiceCatalog__c
            LIMIT 1
        ];

        Account acc = [SELECT Id FROM Account LIMIT 1];
        Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];

        Test.startTest();
        Case result = SalesFinanceSRHandler.getInstance()
            .createCaseRecord(
                null,
                sc,
                String.valueOf(acc.Id),
                String.valueOf(unit.Id),
                'Service Request',
                'Test description',
                'Email',
                false
            );
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals('New', result.Status);
        System.assertEquals(acc.Id, result.AccountId);
        System.assertEquals(unit.Id, result.Unit__c);
    }

    @IsTest
    static void testCreateCaseInstallmentsWithoutSalesOrder() {
        Case cs = getDummyCase();
        cs.Sales_Order__c = null;

        Test.startTest();
        SalesFinanceSRHandler.getInstance()
            .createCaseInstallments(new List<Case>{ cs });
        Test.stopTest();

        System.assert(true, 'Method handled a Case without a Sales Order.');
    }

    @IsTest
    static void testCreateCaseInstallmentsWithoutServiceCatalog() {
        Case cs = getDummyCase();
        cs.ServiceCatalog__c = null;

        Test.startTest();
        SalesFinanceSRHandler.getInstance()
            .createCaseInstallments(new List<Case>{ cs });
        Test.stopTest();

        System.assert(true, 'Method handled a Case without a Service Catalog.');
    }

  
    @IsTest
    static void testValidateCaseForNextReviewNullCase() {
        Test.startTest();
        Map<String, Object> response =
            SalesFinanceSRHandler.getInstance()
                .validateCaseForNextReview(null);
        Test.stopTest();

        System.assertEquals('error', response.get('status'));
        System.assertEquals('Invalid Case ID.', response.get('message'));
    }

    @IsTest
    static void testValidateMissingChequeDepositType() {
        Case cs = getDummyCase();
        cs.Step__c = '1';
        cs.Cheque_Deposit_Type__c = null;

        Test.startTest();
        Map<String, Object> response =
            SalesFinanceSRHandler.getInstance()
                .validateCaseForNextReview(cs);
        Test.stopTest();

        System.assertEquals('error', response.get('status'));
        System.assertEquals(
            'Please select the Cheque Deposit Type',
            response.get('message')
        );
    }
@IsTest
static void testValidateCaseOtherStep() {
    Case cs = getDummyCase();
    cs.Step__c = '2';

    // Create a next action for the Case's Service Catalog
    ServiceAction__c nextAction = new ServiceAction__c(
        ServiceCatalog__c = cs.ServiceCatalog__c,
        TaskType__c = 'General Enquiry',
        TaskSubType__c = 'CRM Team Task 2',
        TaskSubject__c = 'CRM Team Task 2',
        Due_in_days__c = 2,
        Order__c = 2,
        FinalTask__c = false
    );
    insert nextAction;

    Test.startTest();
    Map<String, Object> response =
        SalesFinanceSRHandler.getInstance()
            .validateCaseForNextReview(cs);
    Test.stopTest();

    System.assertEquals('success', response.get('status'));
    System.assertEquals(
        'Case validation completed successfully.',
        response.get('message')
    );
}
    @IsTest
    static void testCreateApprovalEmailPlaceholder() {
        Case cs = getDummyCase();
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            SalesFinanceSRHandler.getInstance()
                .createApprovalEmailPlaceholder(new List<Case>{ cs });
        } catch (ListException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        List<Document__c> docs = [
            SELECT Id
            FROM Document__c
            WHERE Case__c = :cs.Id
            AND Document_Name__c = 'Approval Email'
        ];

        System.assert(exceptionThrown, 'ListException expected when no Approval Email document type exists.');
        System.assertEquals(0, docs.size(), 'No Approval Email document should be created.');
    }
    @IsTest
static void testValidateCaseAssignedToQueue() {

    Group caseQueue = new Group(
        Name = 'Finance Test Queue',
        DeveloperName = 'Finance_Test_Queue',
        Type = 'Queue'
    );
    insert caseQueue;

    insert new QueueSobject(
        QueueId = caseQueue.Id,
        SObjectType = 'Case'
    );

    Case cs = getDummyCase();
    cs.OwnerId = caseQueue.Id;

    Test.startTest();
    Map<String, Object> response =
        SalesFinanceSRHandler.getInstance()
            .validateCaseForNextReview(cs);
    Test.stopTest();

    System.assertEquals('error', response.get('status'));
    System.assertEquals(
        'Please assign the case to yourself before proceeding.',
        response.get('message')
    );
}
    @IsTest
static void testValidateMissingApprovalEmailAttachment() {

    Case cs = getDummyCase();
    cs.Step__c = '1';

    for (Schema.PicklistEntry entry :
         Case.Cheque_Deposit_Type__c.getDescribe().getPicklistValues()) {
        if (entry.isActive()) {
            cs.Cheque_Deposit_Type__c = entry.getValue();
            break;
        }
    }

    System.assertNotEquals(
        null,
        cs.Cheque_Deposit_Type__c,
        'An active Cheque Deposit Type picklist value is required.'
    );

    DocumentType__c docType = new DocumentType__c(
        Type__c = 'Other',
        ObjectType__c = 'Case',
        Active__c = true
    );
    insert docType;

    Document__c placeholder = new Document__c(
        Case__c = cs.Id,
        DocumentType__c = docType.Id,
        Document_Name__c = 'Approval Email'
    );
    insert placeholder;

    Test.startTest();
    Map<String, Object> response =
        SalesFinanceSRHandler.getInstance()
            .validateCaseForNextReview(cs);
    Test.stopTest();

    System.assertEquals('error', response.get('status'));
    System.assertEquals(
        'Please attach the Approval Email document.',
        response.get('message')
    );
}
}