@IsTest
public class BrokerOtherSRHandlerTest {

    // =====================================================
    // Test Setup
    // =====================================================

    @TestSetup
    static void setupData() {
        createServiceCatalogs();

        Account acc = createAccount('Test Broker Agency');

        createContact(acc, 'Agent', true, 'Agent Contact', 'conAgent@invalid.com');
        createContact(acc, 'Admin', true, 'Admin Contact', 'conAdmin@invalid.com');
        createContact(acc, 'Partner', true, 'Partner Contact', 'conPartner@invalid.com');

        Project__c proj = new Project__c(
            Name = 'Test Project'
        );
        insert proj;

        Unit__c unitRec = new Unit__c(
            Name = 'Test Unit',
            Project__c = proj.Id
        );
        insert unitRec;
    }

    // =====================================================
    // Singleton Instance
    // =====================================================

    @IsTest
    static void testGetInstance() {
        Test.startTest();
        BrokerOtherSRHandler obj = BrokerOtherSRHandler.getInstance();
        Test.stopTest();

        System.assertNotEquals(null, obj, 'Handler instance should not be null');
    }

    // =====================================================
    // createCaseRecord() — Success
    // =====================================================

    @IsTest
    static void testCreateCaseRecord_Success() {

        Account acc = [
            SELECT Id
            FROM Account
            WHERE Name = 'Test Broker Agency'
            LIMIT 1
        ];

        Unit__c unitRec = [
            SELECT Id
            FROM Unit__c
            WHERE Name = 'Test Unit'
            LIMIT 1
        ];

        ServiceCatalog__c sc = [
            SELECT Id, RecordTypeDevName__c, SubCategory__c
            FROM ServiceCatalog__c
            WHERE SubCategory__c = 'Other Service Request'
            LIMIT 1
        ];

        Test.startTest();

        Case createdCase =
            BrokerOtherSRHandler.getInstance().createCaseRecord(
                sc,
                acc.Id,
                unitRec.Id,
                'Service Request',
                'Test Description',
                'Portal'
            );

        Test.stopTest();

        System.assertNotEquals(null, createdCase, 'Case should be created');
        System.assertNotEquals(null, createdCase.Id, 'Case Id should be populated');

        Case latestCase = [
            SELECT Id, Status, Subject, Type, Description, Origin,
                   ServiceCatalog__c, CaseType__c, AccountId, Unit__c
            FROM Case
            WHERE Id = :createdCase.Id
        ];

        System.assertEquals('Test Description', latestCase.Description);
        System.assertEquals('Portal', latestCase.Origin);
        System.assertEquals('New', latestCase.Status);
        System.assertEquals(acc.Id, latestCase.AccountId);
        System.assertEquals(unitRec.Id, latestCase.Unit__c);

        System.assertNotEquals(
            null,
            latestCase.ServiceCatalog__c,
            'ServiceCatalog should be linked'
        );

        System.assertEquals(
            'Service Request',
            latestCase.CaseType__c
        );
    }

    // =====================================================
    // validateCaseForNextReview() — Success
    // =====================================================

    @IsTest
    static void testValidateCaseForNextReview_Success() {
        Case c = createValidCase('New', 'Pending', '1');

        Test.startTest();
        Map<String, Object> result =
            BrokerOtherSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertNotEquals(null, result);
    }

    // =====================================================
    // Not Approved → Approved
    // =====================================================

    @IsTest
    static void testValidateCaseForNextReview_NotApproved_BecomesApproved() {
        Case c = createValidCase('New', 'Not Approved', '1');

        Test.startTest();
        Map<String, Object> result =
            BrokerOtherSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertNotEquals(null, result);
    }

    // =====================================================
    // Null Case
    // =====================================================

    @IsTest
    static void testValidateCaseForNextReview_NullCase() {
        Test.startTest();
        Map<String, Object> result =
            BrokerOtherSRHandler.getInstance().validateCaseForNextReview(null);
        Test.stopTest();

        System.assertEquals('error', (String) result.get('status'));
        System.assertNotEquals(null, result.get('message'));
    }

    // =====================================================
    // Closed Case
    // =====================================================

    @IsTest
    static void testValidateCaseForNextReview_ClosedCase() {
        Case c = createValidCase('Closed', 'Approved', '1');

        Test.startTest();
        Map<String, Object> result =
            BrokerOtherSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertEquals('error', (String) result.get('status'));
    }

    // =====================================================
    // Missing Service Catalog
    // =====================================================

    @IsTest
    static void testValidateCaseForNextReview_NoServiceCatalog() {
        Id rtId = Utility.getRecordTypeIdByDevName(
            Case.SObjectType,
            'BrokerGeneralServiceRequest'
        );

        Case c = new Case(
            Status = 'New',
            Step__c = '1',
            Subject = 'Test No SC',
            Type = 'Broker Service Request',
            RecordTypeId = rtId
        );
        insert c;

        Test.startTest();
        Map<String, Object> result =
            BrokerOtherSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertEquals('error', (String) result.get('status'));
    }

    // =====================================================
    // Missing Step
    // =====================================================

    @IsTest
    static void testValidateCaseForNextReview_NoStep() {
        ServiceCatalog__c sc = [
            SELECT Id
            FROM ServiceCatalog__c
            WHERE SubCategory__c = 'Other Service Request'
            LIMIT 1
        ];

        Id rtId = Utility.getRecordTypeIdByDevName(
            Case.SObjectType,
            'BrokerGeneralServiceRequest'
        );

        Case c = new Case(
            Status = 'New',
            ServiceCatalog__c = sc.Id,
            Subject = 'Test No Step',
            Type = 'Broker Service Request',
            RecordTypeId = rtId
        );
        insert c;

        Test.startTest();
        Map<String, Object> result =
            BrokerOtherSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertEquals('error', (String) result.get('status'));
    }

    // =====================================================
    // handleNextSteps()
    // =====================================================

    @IsTest
    static void testHandleNextSteps() {
        Case c = createValidCase('New', 'Pending', '1');

        Test.startTest();
        BrokerOtherSRHandler.getInstance().handleNextSteps(c);
        Test.stopTest();

        Case existing = [
            SELECT Id
            FROM Case
            WHERE Id = :c.Id
        ];

        System.assertNotEquals(null, existing);
    }

    // =====================================================
    // createFirstTask()
    // =====================================================

    @IsTest
    static void testCreateFirstTask() {
        Case c = createValidCase('New', 'Pending', '1');

        Test.startTest();
        BrokerOtherSRHandler.getInstance().createFirstTask(new List<Case>{ c });
        Test.stopTest();

        System.assert(true, 'createFirstTask should execute without exception');
    }

    // =====================================================
    // Private Helper Methods
    // =====================================================

    private static Case createValidCase(
        String status,
        String approvalStatus,
        String step
    ) {
        ServiceCatalog__c sc = [
            SELECT Id
            FROM ServiceCatalog__c
            WHERE SubCategory__c = 'Other Service Request'
            LIMIT 1
        ];

        Account acc = [
            SELECT Id
            FROM Account
            WHERE Name = 'Test Broker Agency'
            LIMIT 1
        ];

        Contact con = [
            SELECT Id
            FROM Contact
            WHERE BrokerContactRole__c = 'Admin'
            LIMIT 1
        ];

        Unit__c unitRec = [
            SELECT Id
            FROM Unit__c
            WHERE Name = 'Test Unit'
            LIMIT 1
        ];

        Id rtId = Utility.getRecordTypeIdByDevName(
            Case.SObjectType,
            'BrokerGeneralServiceRequest'
        );

        Case c = new Case(
            AccountId = acc.Id,
            ContactId = con.Id,
            Unit__c = unitRec.Id,
            RecordTypeId = rtId,
            Status = status,
            ApprovalStatus__c = approvalStatus,
            Step__c = step,
            ServiceCatalog__c = sc.Id,
            Subject = 'Broker Service Request',
            Type = 'Broker Service Request',
            CaseType__c = 'Service Request'
        );

        insert c;
        return c;
    }

    private static Account createAccount(String name) {
        Account acc = new Account(
            Name = name
        );
        insert acc;
        return acc;
    }

    private static Contact createContact(
        Account acc,
        String role,
        Boolean isActive,
        String lastName,
        String email
    ) {
        Contact con = new Contact(
            LastName = lastName,
            AccountId = acc.Id,
            BrokerContactRole__c = role,
            IsActive__c = isActive,
            Email = email,
            RecordTypeId = Utility.getRecordTypeIdByDevName(
                Contact.SObjectType,
                'Broker'
            )
        );

        insert con;
        return con;
    }

    private static void createServiceCatalogs() {
        ServiceCatalog__c catalog = new ServiceCatalog__c(
            Name = 'Service-Request-Other-Service-Request',
            RecordTypeDevName__c = 'BrokerGeneralServiceRequest',
            Type__c = 'Service Request',
            Category__c = 'Broker Service Request',
            SubCategory__c = 'Other Service Request'
        );
        insert catalog;

        ServiceAction__c finalAction = new ServiceAction__c(
            Name = 'Broker Management Team Task',
            ServiceCatalog__c = catalog.Id,
            TaskType__c = 'Other',
            TaskSubType__c = 'Broker Management Team Task',
            TaskSubject__c = 'Broker Management Team Task',
            Department__c = 'Broker Management',
            Due_in_days__c = 2,
            Order__c = 1,
            FinalTask__c = true
        );
        insert finalAction;
    }
}