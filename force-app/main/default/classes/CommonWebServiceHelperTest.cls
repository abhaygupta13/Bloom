@isTest
public class CommonWebServiceHelperTest {

    @testSetup
    static void setupData() {
        Id paRtId = Schema.SObjectType.Account
            .getRecordTypeInfosByDeveloperName()
            .get('PersonAccount')
            .getRecordTypeId();

        Account acc = new Account(
            RecordTypeId = paRtId,
            FirstName = 'John',
            LastName = 'Doe',
            PersonEmail = 'test@gmail.com',
            Emirates_Id__pc = 'EID123',
            Nationality__pc = 'India',
            PersonBirthdate = Date.newInstance(1990, 1, 1),
            PrimaryMobilePhone__pc = '9999999999',
            PrimaryMobileCountryCode__pc = '91'
        );
        insert acc;

        acc = [SELECT Id, PersonContactId FROM Account WHERE Id = :acc.Id];

        Project__c project = new Project__c(Name = 'Test Project', EnableLatePaymentFee__c = true);
        insert project;

        Unit__c unit = new Unit__c(Name = 'Test Unit', Project__c = project.Id);
        insert unit;

        Opportunity opp = new Opportunity(
            Name = 'Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            AccountId = acc.Id,
            WinReason__c = 'New Project Launch'
        );
        insert opp;

        SalesOrder__c so = new SalesOrder__c(
            Name = 'SO-001',
            Status__c = 'Sold',
            Account__c = acc.Id,
            Unit__c = unit.Id,
            Opportunity__c = opp.Id,
            SoldDate__c = Date.today()
        );
        insert so;

        InstallmentLines__c il1 = new InstallmentLines__c(
            SalesOrder__c = so.Id, InstallmentNumber__c = 1,
            InstallmentAmount__c = 10000, AmountReceived__c = 5000,
            ClearedAmount__c = 5000, InstallmentPercentage__c = 50,
            Type__c = 'Installment', InstallmentDate__c = Date.today(),
            Description__c = 'Installment 1'
        );
        insert il1;

        ServiceCatalog__c kycServiceCatalog = new ServiceCatalog__c(
            Name = 'Test Service Catalog', Type__c = 'Service Request',
            Category__c = 'Customer Service Request', SubCategory__c = 'KYC Update Request',
            RecordTypeDevName__c = 'ThirdPartyForm', AvailableForOwner__c = true,
            IsAvailableForSuperApp__c = true
        );
        insert kycServiceCatalog;

        AppRegistration__c ar = new AppRegistration__c(
            Contact__c = acc.PersonContactId, Status__c = 'Under Review',
            Email__c = 'test@test.com', MobileCountryCode__c = '91',
            MobilePhone__c = '9999999999', DeviceId__c = 'DEVICE-1'
        );
        insert ar;

        List<DocumentType__c> lstDocType = new List<DocumentType__c>{
            new DocumentType__c(Type__c = 'Passport'),
            new DocumentType__c(Type__c = 'Title Deed'),
            new DocumentType__c(Type__c = 'SPA - Signed'),
            new DocumentType__c(Type__c = 'Emirates ID Front'),
            new DocumentType__c(Type__c = 'Emirates ID Back'),
            new DocumentType__c(Type__c = 'Floor Plan')
        };
        insert lstDocType;

        ContentVersion cv = new ContentVersion(
            Title = 'Passport', PathOnClient = 'Passport.pdf',
            VersionData = Blob.valueOf('Test content')
        );
        insert cv;
        cv = [SELECT Id, ContentDocumentId, FileType FROM ContentVersion WHERE Id = :cv.Id];

        Map<String, Id> docTypeMap = new Map<String, Id>();
        for (DocumentType__c dt : lstDocType) { docTypeMap.put(dt.Type__c, dt.Id); }

        List<Document__c> lstDocument = new List<Document__c>{
            new Document__c(SalesOrder__c = so.Id, DocumentType__c = docTypeMap.get('Passport'),
                Document_Name__c = 'Passport Doc', AppRegistration__c = ar.Id,
                ContentDocumentId__c = cv.ContentDocumentId, Content_Version_Id__c = cv.Id),
            new Document__c(SalesOrder__c = so.Id, DocumentType__c = docTypeMap.get('Emirates ID Front'),
                Document_Name__c = 'EID Front', AppRegistration__c = ar.Id,
                ContentDocumentId__c = cv.ContentDocumentId, Content_Version_Id__c = cv.Id),
            new Document__c(SalesOrder__c = so.Id, DocumentType__c = docTypeMap.get('Emirates ID Back'),
                Document_Name__c = 'EID Back', AppRegistration__c = ar.Id,
                ContentDocumentId__c = cv.ContentDocumentId, Content_Version_Id__c = cv.Id),
            new Document__c(SalesOrder__c = so.Id, DocumentType__c = docTypeMap.get('Title Deed'),
                Document_Name__c = 'TITLE_DEED', AppRegistration__c = ar.Id,
                ContentDocumentId__c = cv.ContentDocumentId, Content_Version_Id__c = cv.Id),
            new Document__c(SalesOrder__c = so.Id, DocumentType__c = docTypeMap.get('SPA - Signed'),
                Document_Name__c = 'SPA_SIGNED', AppRegistration__c = ar.Id,
                ContentDocumentId__c = cv.ContentDocumentId, Content_Version_Id__c = cv.Id),
            new Document__c(SalesOrder__c = so.Id, DocumentType__c = docTypeMap.get('Floor Plan'),
                Document_Name__c = 'Floor Plan', AppRegistration__c = ar.Id,
                ContentDocumentId__c = cv.ContentDocumentId, Content_Version_Id__c = cv.Id)
        };
        insert lstDocument;

        AppointmentSlot__c slot = new AppointmentSlot__c(
            StartDateTime__c = System.now().addHours(2),
            EndDateTime__c   = System.now().addHours(3),
            User__c = UserInfo.getUserId()
        );
        insert slot;
    }

    @IsTest
    static void test_getInstance_singleton() {
        Test.startTest();
        CommonWebServiceHelper h1 = CommonWebServiceHelper.getInstance();
        CommonWebServiceHelper h2 = CommonWebServiceHelper.getInstance();
        Test.stopTest();
        System.assertEquals(h1, h2, 'getInstance should always return the same instance');
    }

    @IsTest
    static void test_downloadDocument_allTypes() {
        Account acc = [SELECT Id, PersonContactId FROM Account LIMIT 1];
        AppRegistration__c ar = [SELECT Id FROM AppRegistration__c WHERE DeviceId__c = 'DEVICE-1' LIMIT 1];
        SalesOrder__c so = [SELECT Id FROM SalesOrder__c LIMIT 1];
        InstallmentLines__c objIL = [SELECT Id FROM InstallmentLines__c LIMIT 1];
        Test.startTest();
        CommonWebServiceHelper.getInstance().downloadDocument('PASSPORT', so.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('SALES_SOA', so.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('SALES_RECEIPT', so.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('TITLE_DEED', so.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('SPA', so.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('EID_FRONT', so.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('EID_BACK', so.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('SALES_INVOICE', objIL.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('SALES_PORFORMA_INVOICE', objIL.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('FLOOR_PLAN', so.Id, acc.PersonContactId, false);
        CommonWebServiceHelper.getInstance().downloadDocument('COMMUNITY_SOA', so.Id, acc.PersonContactId, false);
        Map<String, Object> res = CommonWebServiceHelper.getInstance().downloadDocument('COMMUNITY_RECEIPT', so.Id, acc.PersonContactId, false);
        Test.stopTest();
        System.assert(res.containsKey('doc_id'));
    }

    @IsTest
    static void test_uploadDocument_PASSPORT() {
        Account acc = [SELECT Id,PersonContactId FROM Account LIMIT 1];
        SalesOrder__c so = [SELECT Id FROM SalesOrder__c LIMIT 1];
        Test.startTest();
        Map<String,Object> res = CommonWebServiceHelper.getInstance().uploadDocument('PASSPORT', so.Id, acc.PersonContactId);
        Test.stopTest();
        System.assert(res.containsKey('doc_id'));
    }

    @IsTest
    static void test_uploadDocument_EID_FRONT() {
        Account acc = [SELECT Id,PersonContactId FROM Account LIMIT 1];
        SalesOrder__c so = [SELECT Id FROM SalesOrder__c LIMIT 1];
        Test.startTest();
        Map<String,Object> res = CommonWebServiceHelper.getInstance().uploadDocument('EID_FRONT', so.Id, acc.PersonContactId);
        Test.stopTest();
        System.assert(res.containsKey('doc_id'));
    }

    @IsTest
    static void test_uploadDocument_EID_BACK() {
        Account acc = [SELECT Id,PersonContactId FROM Account LIMIT 1];
        SalesOrder__c so = [SELECT Id FROM SalesOrder__c LIMIT 1];
        Test.startTest();
        Map<String,Object> res = CommonWebServiceHelper.getInstance().uploadDocument('EID_BACK', so.Id, acc.PersonContactId);
        Test.stopTest();
        System.assert(res.containsKey('doc_id'));
    }

    @IsTest
    static void test_uploadDocument_unknownType() {
        Account acc = [SELECT Id,PersonContactId FROM Account LIMIT 1];
        Test.startTest();
        Map<String,Object> res = CommonWebServiceHelper.getInstance().uploadDocument('UNKNOWN_TYPE', acc.Id, acc.PersonContactId);
        Test.stopTest();
        System.assert(res.containsKey('doc_id'));
        System.assertEquals(null, res.get('doc_id'), 'Unknown type -> doc_id should be null');
    }

    @IsTest
    static void test_send_and_verify_otp() {
        Account acc = [SELECT Id,PersonContactId FROM Account LIMIT 1];
        Test.startTest();
        Map<String,Object> otpRes = CommonWebServiceHelper.getInstance()
            .sendOTP('LOGIN', 'test@test.com', '9999999999', 'EMAIL', acc.PersonContactId);
        String txnId = (String) otpRes.get('transactionId');
        Map<String,Object> verifyRes = CommonWebServiceHelper.getInstance().verifyOTP(acc.PersonContactId, '123456', txnId);
        Test.stopTest();
        System.assert(verifyRes.containsKey('isValid'));
    }

    @IsTest
    static void test_manageAppointment_Scheduled() {
        Account acc = [SELECT Id, PersonContactId FROM Account LIMIT 1];
        AppointmentSlot__c slot = [SELECT Id FROM AppointmentSlot__c LIMIT 1];
        Test.startTest();
        Map<String, Object> res = CommonWebServiceHelper.getInstance()
            .manageAppointment(acc.PersonContactId, slot.Id, 'Scheduled', null, null, 'Offline');
        Test.stopTest();
        System.assert(res.containsKey('event_id'), 'Scheduled -> event_id expected');
    }

    @IsTest
    static void test_manageAppointment_Cancelled() {
        Account acc = [SELECT Id, PersonContactId FROM Account LIMIT 1];
        AppointmentSlot__c slot = [SELECT Id FROM AppointmentSlot__c LIMIT 1];
        Map<String, Object> scheduledRes = CommonWebServiceHelper.getInstance()
            .manageAppointment(acc.PersonContactId, slot.Id, 'Scheduled', null, null, 'Offline');
        Id eventId = (Id) scheduledRes.get('event_id');
        Test.startTest();
        Map<String, Object> res = CommonWebServiceHelper.getInstance()
            .manageAppointment(acc.PersonContactId, null, 'Cancelled', 'No longer needed', eventId, null);
        Test.stopTest();
        System.assert(res.containsKey('event_id'));
    }

    @IsTest
    static void test_manageAppointment_Rescheduled() {
        Account acc = [SELECT Id, PersonContactId FROM Account LIMIT 1];
        AppointmentSlot__c slot = [SELECT Id FROM AppointmentSlot__c LIMIT 1];
        AppointmentSlot__c newSlot = new AppointmentSlot__c(
            StartDateTime__c = System.now().addHours(5), EndDateTime__c = System.now().addHours(6), User__c = UserInfo.getUserId());
        insert newSlot;
        Map<String, Object> scheduledRes = CommonWebServiceHelper.getInstance()
            .manageAppointment(acc.PersonContactId, slot.Id, 'Scheduled', null, null, 'Offline');
        Id oldEventId = (Id) scheduledRes.get('event_id');
        Test.startTest();
        Map<String, Object> res = CommonWebServiceHelper.getInstance()
            .manageAppointment(acc.PersonContactId, newSlot.Id, 'Rescheduled', 'Changed time', oldEventId, 'Offline');
        Test.stopTest();
        System.assert(res.containsKey('event_id'));
        System.assertNotEquals(oldEventId, res.get('event_id'), 'Rescheduled -> new event expected');
    }


    @IsTest
    static void test_manageAppointment_unknownAction() {
        Account acc = [SELECT Id, PersonContactId FROM Account LIMIT 1];
        Test.startTest();
        Map<String, Object> res = CommonWebServiceHelper.getInstance()
            .manageAppointment(acc.PersonContactId, null, 'UNKNOWN_ACTION', null, null, null);
        Test.stopTest();
        System.assert(res.isEmpty(), 'Unknown action -> empty map expected');
    }
}