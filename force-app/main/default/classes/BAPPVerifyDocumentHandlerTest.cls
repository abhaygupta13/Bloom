@IsTest
public class BAPPVerifyDocumentHandlerTest {

    @TestSetup
    static void setupTestData() {
        // 1. Create Accounts
        Account acc1 = new Account(Name = 'Bloom Broker Agency 1');
        Account acc2 = new Account(Name = 'Bloom Broker Agency 2');
        insert new List<Account>{ acc1, acc2 };

        // 2. Create Contacts
        Contact con1 = new Contact(
            FirstName = 'Akshay',
            LastName = 'Khairnar',
            Email = 'akshay@test.com',
            AccountId = acc1.Id
        );
        Contact con2 = new Contact(
            FirstName = 'Rohan',
            LastName = 'Patil',
            Email = 'rohan@test.com',
            AccountId = acc2.Id
        );
        insert new List<Contact>{ con1, con2 };

        // 3. Create Cases
        Id caseRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Broker_Registration').getRecordTypeId();
        Case cse1 = new Case(
            RecordTypeId = caseRTId,
            Subject = 'Test Broker Case 1',
            AccountId = acc1.Id,
            Status = 'New',
            Origin = 'Web'
        );
        Case cse2 = new Case(
            RecordTypeId = caseRTId,
            Subject = 'Test Broker Case 2',
            AccountId = acc2.Id,
            Status = 'New',
            Origin = 'Web'
        );
        insert new List<Case>{ cse1, cse2 };

        // 4. Create Broker Applications
        BrokerApplication__c bApp1 = new BrokerApplication__c(Name = 'App 001');
        BrokerApplication__c bApp2 = new BrokerApplication__c(Name = 'App 002');
        insert new List<BrokerApplication__c>{ bApp1, bApp2 };

        // 5. Create Broker Applicant
        BrokerApplicant__c bApplicant = new BrokerApplicant__c(
            FirstName__c = 'Test',
            LastName__c = 'Applicant',
            BrokerApplication__c = bApp1.Id
        );
        insert bApplicant;

        // 6. Create Broker Commission
        Project__c proj = new Project__c(Name = 'Test Project');
        insert proj;

        BrokerCommission__c bComm = new BrokerCommission__c(
            BrokerInvoiceNumber__c = 'INV-99901',
            Project__c = proj.Id,
            StartDate__c = Date.today()
        );
        insert bComm;

        // 7. Create Document Type
        DocumentType__c docType = new DocumentType__c(
            //Name = 'Trade License',
            Type__c = 'Trade License',
            ObjectType__c = 'Account'
        );
        insert docType;

        // 8. Create Documents linked to respective parent objects
        Document__c docAccount = new Document__c(
            Document_Name__c = 'Agency Trade License',
            DocumentType__c = docType.Id,
            Account__c = acc1.Id
        );
        Document__c docContact = new Document__c(
            Document_Name__c = 'Agent Passport',
            DocumentType__c = docType.Id,
            Contact__c = con1.Id
        );
        Document__c docCase = new Document__c(
            Document_Name__c = 'Case Verification Doc',
            DocumentType__c = docType.Id,
            Case__c = cse1.Id
        );
        Document__c docCase2 = new Document__c(
            Document_Name__c = 'Case 2 Doc',
            DocumentType__c = docType.Id,
            Case__c = cse2.Id
        );
        Document__c docApp = new Document__c(
            Document_Name__c = 'Broker App Document',
            DocumentType__c = docType.Id,
            BrokerApplication__c = bApp1.Id
        );
        Document__c docApplicant = new Document__c(
            Document_Name__c = 'Applicant National ID',
            DocumentType__c = docType.Id,
            BrokerApplicant__c = bApplicant.Id
        );
        Document__c docCommission = new Document__c(
            Document_Name__c = 'Commission Invoice Copy',
            DocumentType__c = docType.Id,
            BrokerCommission__c = bComm.Id
        );

        insert new List<Document__c>{
            docAccount, docContact, docCase, docCase2, docApp, docApplicant, docCommission
        };
    }

    // Helper to initialize RestContext
    private static void initRestContext() {
        RestContext.request = new RestRequest();
        RestContext.response = new RestResponse();
    }

    // ----------------------------------------------------
    // 1. Validation & Bad Request Tests
    // ----------------------------------------------------

    @IsTest
    static void testMissingRequestBody() {
        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(null);
        BAPPVerifyDocumentHandler.handleVerifyDocument('');
        BAPPVerifyDocumentHandler.handleVerifyDocument('   ');
        Test.stopTest();
    }

    @IsTest
    static void testInvalidJsonFormat() {
        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument('{ invalid_json: ');
        Test.stopTest();
    }

    @IsTest
    static void testMissingRequiredFields() {
        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument('{}');
        Test.stopTest();
    }

    @IsTest
    static void testMutuallyExclusiveApplicationAndAccount() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
        BrokerApplication__c bApp = [SELECT Id FROM BrokerApplication__c WHERE Name = 'App 001' LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE Account__c = :acc.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = acc.Id;
        req.documentId = doc.Id;
        req.accountId = acc.Id;
        req.contactId = con.Id;
        req.applicationId = bApp.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    @IsTest
    static void testInvalidAccountOrContact() {
        Account acc1 = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Account acc2 = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 2' LIMIT 1];
        Contact con2 = [SELECT Id FROM Contact WHERE AccountId = :acc2.Id LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE Account__c = :acc1.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = acc1.Id;
        req.documentId = doc.Id;
        req.accountId = acc1.Id;
        req.contactId = con2.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    // ----------------------------------------------------
    // 2. Document Not Found
    // ----------------------------------------------------

    @IsTest
    static void testDocumentNotFound() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = acc.Id;
        req.documentId = acc.Id;
        req.accountId = acc.Id;
        req.contactId = con.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    // ----------------------------------------------------
    // 3. Parent Type: Account
    // ----------------------------------------------------

    @IsTest
    static void testParentAccount_Success() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE Account__c = :acc.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = acc.Id;
        req.documentId = doc.Id;
        req.accountId = acc.Id;
        req.contactId = con.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    @IsTest
    static void testParentAccount_NotLinked() {
        Account acc1 = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Account acc2 = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 2' LIMIT 1];
        Contact con2 = [SELECT Id FROM Contact WHERE AccountId = :acc2.Id LIMIT 1];
        Document__c docAcc1 = [SELECT Id FROM Document__c WHERE Account__c = :acc1.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = acc2.Id;
        req.documentId = docAcc1.Id;
        req.accountId = acc2.Id;
        req.contactId = con2.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    // ----------------------------------------------------
    // 4. Parent Type: Contact
    // ----------------------------------------------------

    @IsTest
    static void testParentContact_Success() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE Contact__c = :con.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = con.Id;
        req.documentId = doc.Id;
        req.accountId = acc.Id;
        req.contactId = con.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    // ----------------------------------------------------
    // 5. Parent Type: Case
    // ----------------------------------------------------

    @IsTest
    static void testParentCase_Success() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
        Case cse = [SELECT Id FROM Case WHERE AccountId = :acc.Id LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE Case__c = :cse.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = cse.Id;
        req.documentId = doc.Id;
        req.accountId = acc.Id;
        req.contactId = con.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    @IsTest
    static void testParentCase_AccountMismatch() {
        Account acc1 = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Contact con1 = [SELECT Id FROM Contact WHERE AccountId = :acc1.Id LIMIT 1];
        Account acc2 = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 2' LIMIT 1];
        Case cse2 = [SELECT Id FROM Case WHERE AccountId = :acc2.Id LIMIT 1];
        Document__c docCase2 = [SELECT Id FROM Document__c WHERE Case__c = :cse2.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = cse2.Id;
        req.documentId = docCase2.Id;
        req.accountId = acc1.Id;
        req.contactId = con1.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    // ----------------------------------------------------
    // 6. Parent Type: BrokerApplication__c
    // ----------------------------------------------------

    @IsTest
    static void testParentBrokerApplication_Success() {
        BrokerApplication__c bApp1 = [SELECT Id FROM BrokerApplication__c WHERE Name = 'App 001' LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE BrokerApplication__c = :bApp1.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = bApp1.Id;
        req.documentId = doc.Id;
        req.applicationId = bApp1.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    @IsTest
    static void testParentBrokerApplication_Mismatch() {
        BrokerApplication__c bApp1 = [SELECT Id FROM BrokerApplication__c WHERE Name = 'App 001' LIMIT 1];
        BrokerApplication__c bApp2 = [SELECT Id FROM BrokerApplication__c WHERE Name = 'App 002' LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE BrokerApplication__c = :bApp1.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = bApp1.Id;
        req.documentId = doc.Id;
        req.applicationId = bApp2.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    // ----------------------------------------------------
    // 7. Parent Type: BrokerApplicant__c
    // ----------------------------------------------------

    @IsTest
    static void testParentBrokerApplicant_Success() {
        BrokerApplication__c bApp1 = [SELECT Id FROM BrokerApplication__c WHERE Name = 'App 001' LIMIT 1];
        BrokerApplicant__c bApplicant = [SELECT Id FROM BrokerApplicant__c WHERE BrokerApplication__c = :bApp1.Id LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE BrokerApplicant__c = :bApplicant.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = bApplicant.Id;
        req.documentId = doc.Id;
        req.applicationId = bApp1.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    @IsTest
    static void testParentBrokerApplicant_Mismatch() {
        BrokerApplication__c bApp1 = [SELECT Id FROM BrokerApplication__c WHERE Name = 'App 001' LIMIT 1];
        BrokerApplication__c bApp2 = [SELECT Id FROM BrokerApplication__c WHERE Name = 'App 002' LIMIT 1];
        BrokerApplicant__c bApplicant = [SELECT Id FROM BrokerApplicant__c WHERE BrokerApplication__c = :bApp1.Id LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE BrokerApplicant__c = :bApplicant.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = bApplicant.Id;
        req.documentId = doc.Id;
        req.applicationId = bApp2.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    // ----------------------------------------------------
    // 8. Parent Type: BrokerCommission__c
    // ----------------------------------------------------

    @IsTest
    static void testParentBrokerCommission() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
        BrokerCommission__c bComm = [SELECT Id FROM BrokerCommission__c LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE BrokerCommission__c = :bComm.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = bComm.Id;
        req.documentId = doc.Id;
        req.accountId = acc.Id;
        req.contactId = con.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    // ----------------------------------------------------
    // 9. Unsupported Parent Type
    // ----------------------------------------------------

    @IsTest
    static void testUnsupportedParentType() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE Account__c = :acc.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = UserInfo.getUserId();
        req.documentId = doc.Id;
        req.accountId = acc.Id;
        req.contactId = con.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }

    // ----------------------------------------------------
    // 10. Exception Catch Block
    // ----------------------------------------------------

    @IsTest
    static void testExceptionHandling() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Bloom Broker Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE AccountId = :acc.Id LIMIT 1];
        Document__c doc = [SELECT Id FROM Document__c WHERE Account__c = :acc.Id LIMIT 1];

        BAPPVerifyDocumentHandler.VerifyDocumentRequest req = new BAPPVerifyDocumentHandler.VerifyDocumentRequest();
        req.documentParentId = 'INVALID_ID_FORMAT';
        req.documentId = doc.Id;
        req.accountId = acc.Id;
        req.contactId = con.Id;

        initRestContext();
        Test.startTest();
        BAPPVerifyDocumentHandler.handleVerifyDocument(JSON.serialize(req));
        Test.stopTest();
    }
}