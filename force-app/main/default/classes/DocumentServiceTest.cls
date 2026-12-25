/*****************************************************************************************
Class       : DocumentServiceTest
Description : Test class for DocumentService.
------------------------------------------------------------------------------------------
-- History --
------------------------------------------------------------------------------------------
Sr.No.  version   Date        Details
1.      V1.1      03Nov2026   Mayank - Removed the test methods for the content methods moved to ContentService: testInsertContentVersion, testInsertContentDocumentLink, testGetContentDocumentId, testDeleteContentDocuments, testDeleteContentDocument, testGetContentVersionsByIds, testGetInsertedContentVersions, testInsertContentVersions. Disabled triggers around the Case insert in the setup, because CaseTriggerHelper fails on a Case record type lookup.
2.      V1.2     17Nov2026   Mayank - Set the Person Account mailing address in the setup, because a validation rule requires a complete mailing address.
*****************************************************************************************/
@IsTest
public class DocumentServiceTest {
    
    @TestSetup
    static void setup() {

        Account account = TestDataFactory.createPersonalAccount('Lastname', '01010101', '1234567890', 'test@gmail.com');
        // A validation rule requires a complete mailing address on Person Accounts.
        account.PersonMailingStreet = 'Test Street';
        account.PersonMailingCity = 'Abu Dhabi';
        account.PersonMailingState = 'Abu Dhabi';
        account.PersonMailingPostalCode = '00000';
        account.PersonMailingCountry = 'United Arab Emirates';
        INSERT account;

        Contact con = TestDataFactory.createContact('lname', null, true, 'test@gmail.com');
        INSERT con;
        /*DocumentType__c docType = new DocumentType__c(Type__c = 'Unit Registration', ObjectType__c = 'Project');
        insert docType;*/
        
        DocumentType__c dc1 = TestDataFactory.createDocumentType('Sales Order', 'Emirates ID');
        INSERT dc1;
        
        DocumentType__c dc2 = TestDataFactory.createDocumentType('Project', 'ADM Registration Document');
        INSERT dc2;
        
        Opportunity opp = new Opportunity();
        opp.Name = 'Test Opp';
        opp.AccountId = account.Id;
        opp.LeadChannel__c = 'Call';
        // opp.LeadSubSource__c = 'Kiosk';
        opp.StageName = 'New';
        opp.WinReason__c = 'Price';
        opp.CloseDate = Date.today();
        insert opp;

                
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;
        
        Unit__c u = TestDataFactory.createUnit(project.Id, 'A1-G01', 'Unassigned');
        u.Project__c = project.Id;
        u.RegistrationDate__c = Date.today();
        insert u;
        
        SalesOrder__c salesOrder = new SalesOrder__c();
        salesOrder.Account__c = account.Id;
        salesOrder.Unit__c = u.Id;
        insert salesOrder;
        
        salesOrder = TestDataFactory.createSalesOrder(account.Id, null, null, null, u.Id, 100.00);
        salesOrder.DocumentUploadedDate__c = Date.today() - 1;
        salesOrder.UnitRegistrationDate__c = Date.today();
        insert salesOrder;

        
        String base64Str = EncodingUtil.base64Encode(Blob.valueOf('Test1234'));
        ContentVersion objCV = TestDataFactory.createContentVersion(base64Str, 'test.pdf', 'test');
        insert objCV;
        
        ContentVersion cv = TestDataFactory.createContentVersion('base 64', 'filename.pdf', 'title');
        INSERT cv;
        
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion LIMIT 1];
        //Id cdi = cv.ContentDocumentId
        //
        BrokerCommission__c brkrcommission = TestDataFactory.createBrokerCommission(null, null, null, null, null, project.Id, null, null, null, null);
        insert brkrcommission;
        // Create test Document__c record
        Document__c testDocument = new Document__c();
        testDocument.ContentDocumentId__c = '001001';
        testDocument.Document_Name__c = 'Test Document1';
        testDocument.SalesOrder__c = salesOrder.Id;
        testDocument.Project__c = project.Id;
        insert testDocument;
        
        ContentDocumentLink cd = TestDataFactory.createContentDocumentLink(cv.ContentDocumentId, testDocument.Id, '', '');
        INSERT cd;
             
        Schema.RecordTypeInfo recordTypeInfo = Schema.getGlobalDescribe().get('Account').getDescribe().getRecordTypeInfosByDeveloperName().get('PersonAccount');
        
        User u1 = new User();
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
            Profile p = [SELECT Id FROM Profile WHERE Name='HO Agent'];
            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Handover_HO_Agent'];
            
           u1 = new User(FirstName = 'Ho Agent', LastName='User', Alias = 'op', Email='hoagent@bloom.com', EmailEncodingKey='UTF-8',ProfileId = p.Id, 
                         LocaleSidKey = 'en_US', LanguageLocaleKey='en_US', TimeZoneSidKey='America/Los_Angeles', UserName='hoagent@bloom.com.u1');
            insert u1;
            
            insert new PermissionSetAssignment(AssigneeId = u1.Id,PermissionSetId = ps.Id);
        }
        User crmUser = new User();
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
            Profile p = [SELECT Id FROM Profile WHERE Name='CRM Operations'];
            PermissionSet ps = [SELECT Id,Name FROM PermissionSet WHERE Name = 'Handover_CRM_Team'];
            system.debug('permission'+ps.Name);
            
            crmUser = new User(FirstName = 'CRM', LastName='User', Alias = 'op', Email='crmUser@bloom.com', EmailEncodingKey='UTF-8',ProfileId = p.Id, 
                               LocaleSidKey = 'en_US', LanguageLocaleKey='en_US', TimeZoneSidKey='America/Los_Angeles', UserName='crmUser@bloom.com.u1');
            insert crmUser;
            
            insert new PermissionSetAssignment(AssigneeId = crmUser.Id,PermissionSetId = ps.Id);
        }
        User operationUser = new User();
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
            Profile p = [SELECT Id FROM Profile WHERE Name='Operations Team'];
            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Handover_Operation_Team'];
            
            operationUser = new User(FirstName = 'Operation', LastName='User', Alias = 'op', Email='operationUser@bloom.com', EmailEncodingKey='UTF-8',ProfileId = p.Id, 
                                     LocaleSidKey = 'en_US', LanguageLocaleKey='en_US', TimeZoneSidKey='America/Los_Angeles', UserName='operationUser@bloom.com.u1');
            insert operationUser;
            
            insert new PermissionSetAssignment(AssigneeId = operationUser.Id,PermissionSetId = ps.Id);
        }
        
        User financeUser = new User();
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
            Profile p = [SELECT Id FROM Profile WHERE Name='Finance Team'];
            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Handover_FInance_Team'];
            
            financeUser = new User(FirstName = 'Finance', LastName='User', Alias = 'op', Email='financeUser@bloom.com', EmailEncodingKey='UTF-8',ProfileId = p.Id, 
                                   LocaleSidKey = 'en_US', LanguageLocaleKey='en_US', TimeZoneSidKey='America/Los_Angeles', UserName='financeUser@bloom.com.u1');
            insert financeUser;
            
            insert new PermissionSetAssignment(AssigneeId = financeUser.Id,PermissionSetId = ps.Id);
        }
        
        User governmentUser = new User();
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
            Profile p = [SELECT Id FROM Profile WHERE Name='Public Relation Team'];
            PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Handover_Government_Relations'];
            
            governmentUser = new User(FirstName = 'Government', LastName='User', Alias = 'op', Email='governmentUser@bloom.com', EmailEncodingKey='UTF-8',ProfileId = p.Id, 
                                      LocaleSidKey = 'en_US', LanguageLocaleKey='en_US', TimeZoneSidKey='America/Los_Angeles', UserName='governmentUser@bloom.com.u1');
            insert governmentUser;
            
            insert new PermissionSetAssignment(AssigneeId = governmentUser.Id,PermissionSetId = ps.Id);
        }
        
        BuildingSection__c testBuilding=new BuildingSection__c(
            Name='Test Building',
            BuildingSectionCode__c='BL-CAS',
            Project__c=project.Id
            
        );
        insert testBuilding;
     
        
          
        // Create ContentVersion and associated Document__c record
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Full Guideline Document',
            PathOnClient = 'FullGuidelineDocument.pdf',
            VersionData = Blob.valueOf('Full Guideline Document')
        );
        insert contentVersion;
        
        ContentVersion con2 = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id];
        
         // Create ContentVersion and associated Document__c record
        ContentVersion contentVersion1 = new ContentVersion(
            Title = 'QA Desnagging Report',
            PathOnClient = 'QA Desnagging Report.pdf',
            VersionData = Blob.valueOf('QA Desnagging Report')
        );
        insert contentVersion1;
        
     
         ContentVersion con1 = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion1.Id];
        
        
        DocumentType__c SOAdoctype = new DocumentType__c();
        SOAdoctype.Type__c = 'SOA';  
        SOAdoctype.ObjectType__c = 'Handover';
        insert SOAdoctype;
        
         DocumentType__c SalesorderSOAdoctype = new DocumentType__c();
        SOAdoctype.Type__c = 'SOA';  
        SOAdoctype.ObjectType__c = 'Salesorder';
        insert SalesorderSOAdoctype;
        
         Document__c salesordeSodocument = new Document__c(
            Document_Name__c = 'SOA',
            DocumentType__c= SalesorderSOAdoctype.id,
            Salesorder__c = salesOrder.id,
            Opportunity__c = opp.Id,
            ContentDocumentId__c = con2.ContentDocumentId,
            Content_Version_Id__c = con2.Id
        );
        
        insert salesordeSodocument;

        
         DocumentType__c BCCdoctype = new DocumentType__c();
       // BCCdoctype.Type__c = 'BCC Announcement';
        BCCdoctype.ObjectType__c = 'Project';
        insert BCCdoctype;
        
          Document__c document9 = new Document__c(
            Document_Name__c = 'SOA',
            DocumentType__c= SOAdoctype.id,
          
            ContentDocumentId__c = con2.ContentDocumentId,
            Content_Version_Id__c = con2.Id
        );
        insert document9;
         ServiceCatalog__c  servicecatalog = new ServiceCatalog__c();
        servicecatalog.ProcessFlowType__c= 'Handover';
        servicecatalog.ProcessType__c = 'Sales';
        servicecatalog.Active__c= true;
        servicecatalog.RecordTypeDevName__c = 'Handover';
        insert servicecatalog;
        ServiceCatalog__c  servicecatalog1 = new ServiceCatalog__c();
        servicecatalog1.ProcessFlowType__c= 'Handover';
        servicecatalog1.ProcessType__c = 'Sales';
        servicecatalog1.Active__c= true;
        servicecatalog1.RecordTypeDevName__c = 'Non PHPP';
        insert servicecatalog1;

         
        Handover__c handover = new Handover__c();
        handover.Account__c = account.Id;
        handover.Building_Phase__c = testBuilding.Id;
        handover.Unit__c = u.Id;
        handover.ServiceCatalog__c = servicecatalog1.Id;
        handover.Sales_Order__c = salesOrder.id;
        insert handover;
        
        document9.Handover__c = handover.Id;
        update document9;
        
        Document__c document2 = new Document__c(
            Document_Name__c = 'Full Guideline Document',
            Handover__c = handover.Id,
            ContentDocumentId__c = con2.ContentDocumentId,
            Content_Version_Id__c = con.Id
        );
        insert document2;
        
         Document__c document3 = new Document__c(
            Document_Name__c = 'QA Desnagging Report',
            Handover__c = handover.Id,
            ContentDocumentId__c = con1.ContentDocumentId,
            Content_Version_Id__c = con1.Id
        );
        insert document3;
        
         Document__c document4 = new Document__c(
            Document_Name__c = 'CHO Desnagging Report',
            Handover__c = handover.Id,
            ContentDocumentId__c = con2.ContentDocumentId,
            Content_Version_Id__c = con2.Id
        );
        
        
        insert document4;
        

        BrokerApplication__c objBroker = new BrokerApplication__c();
        objBroker.CompanyName__c = 'Test';
        insert objBroker;

        BrokerApplicant__c objApplicant = new BrokerApplicant__c();
        objApplicant.BrokerApplication__c  = objBroker.Id;
        insert objApplicant;

        Document__c objDoc = new Document__c();
        objDoc.Document_Name__c = 'Test';   
        objDoc.BrokerApplication__c = objBroker.Id;
        objDoc.BrokerApplicant__c = objApplicant.Id;
        insert objDoc;
          Document__c document8 = new Document__c(
            Document_Name__c = 'CHO Desnagging Report',
            Handover__c = handover.Id,
            ContentDocumentId__c = con2.ContentDocumentId,
            Content_Version_Id__c = con2.Id
        );
        
        
        insert document8;
         
        String RecordTypeCaseId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Social Media').getRecordTypeId();
        Case tempCase=new Case(
            CurrencyIsoCode='AED',
            Status='Draft',
            Origin='Email',
            Main_Buyer_Share_Percentage__c=40,
            // Case_Sub_Status__c= 'Created',
            RecordTypeId=RecordTypeCaseId,
            Sales_Order__c= salesOrder.id
        );
        // Triggers are disabled for the Case insert: CaseTriggerHelper looks up a Case record type that this test does not need.
        TriggerDispatcher.disableAllTriggers();
        insert tempCase;
        TriggerDispatcher.enableAllTriggers();
    }
    
   
    @IsTest
    static void testGetDocumentsByHandoverAndName() {
        Handover__c  ho = [SELECT Id, Project__c FROM Handover__c LIMIT 1];
		Account acc = [Select Id from account limit 1];
       
        Document__c doc = [SELECT ID, Document_Name__c, Handover__c FROM Document__c WHERE Document_Name__c = 'Test Document1'];
        SalesOrder__c so = [SELECT Id FROM SalesOrder__c LIMIT 1];
        Contact con = [SELECT Id FROM Contact LIMIT 1];
        Case objCase = [SELECT Id FROM Case LIMIT 1];
       
        
        List<Document__c> fetchedDoc1 = DocumentService.getInstance().getDocumentByHandoverIdAndName(ho.Id,doc.Document_Name__c);
        List<Document__c> fetchedDoc2 = DocumentService.getInstance().getDocumentsByHandoverId(ho.Id);
        List<Document__c> fetchedDoc4 = DocumentService.getInstance().getDocumentsForHandover(New List<String>{doc.Document_Name__c}, ho);
		List<Document__c> fetchedDoc8 = DocumentService.getInstance().getDocumentsWithContentDocIds(new set<Id>{doc.Id});
		List<Document__c> fetchedDoc9 = DocumentService.getInstance().getDocumentsByIds(new set<Id>{doc.Id});
        Test.startTest();
		List<Document__c> fetchedAccDocList = DocumentService.getInstance().getAppDocumentsByParentId(acc.Id);
		List<Document__c> fetcedConDocList = DocumentService.getInstance().getAppDocumentsByParentId(con.Id);
        Map<Id, Map<String, Document__c>> results1 = DocumentService.getInstance().getSalesOrderDocumentsByTypes(new Set<Id>{so.Id}, new List<String>{'SOA'});
        DocumentService.getInstance().getCaseDocumentsWithFiles(objCase.Id);
        Test.stopTest();
    }
     @IsTest
    static void testGetDocWithProfileAccess() {
        DocumentService service = DocumentService.getInstance();
        Profile p = [SELECT Id,Name FROM Profile WHERE Name='HO Agent'];
        List<String> strList  = service.getDocWithProfileAccess(p.Name);
        //System.assertNotEquals(0, soDocList.size(), 'Documents should be fetched based on type.');
    }

    @IsTest
    static void testGetDocumentById() {
        Document__c doc = [SELECT Id FROM Document__c LIMIT 1];
        Document__c fetchedDoc = DocumentService.getInstance().getDocumentById(doc.Id);
        System.assertNotEquals(null, fetchedDoc, 'Document__c should be fetched successfully.');
    }

    @IsTest
    static void testGetDocumentsByObjectIds() {
        DocumentService service = DocumentService.getInstance();
        List<SalesOrder__c> so = [SELECT Id FROM SalesOrder__c LIMIT 1];
        List<Document__c> soDocList  = service.getDocumentsByParentIds(new Set<Id>{so[0].Id}, SalesOrder__c.SObjectType);
        List<Document__c> soDocListTHREE = service.deleteDocuments(soDocList);
        List<DocumentType__c> soDocListFIVE = service.getActiveDocTypesForRecordType('Case', 'DefaultUnit');
        List<DocumentType__c> soDocListSEVEN = service.getDocTypes('Case', 'DefaultUnit');
		
        //System.assertNotEquals(0, soDocList.size(), 'Documents should be fetched based on type.');
    }

    @IsTest
    static void testGetDocTypes() {
        DocumentService service = DocumentService.getInstance();
        List<DocumentType__c> docTypes = service.getDocTypes('Sales Order');
        System.assertNotEquals(0, docTypes.size(), 'DocumentType__c records should be returned.');
    }
    @isTest 
    static void getDocumentsByApplicationNumberTest(){
        //PG
        Test.startTest();
            BrokerApplication__c objApplication = [SELECT Id, ApplicationNumber__c FROM BrokerApplication__c WHERE CompanyName__c = 'Test' LIMIT 1 ];
            List<Document__c> listDocs = DocumentService.getInstance().getDocumentsByApplicationNumber(objApplication.ApplicationNumber__c);
        Test.stopTest();
    }
    
    @IsTest
    static void testUpdateDocument() {
        DocumentService service = DocumentService.getInstance();
        Document__c doc = [SELECT Id FROM Document__c LIMIT 1];
        
        Document__c docs = service.updateDocument(doc);
        //System.assertNotEquals(0, docs.size(), 'Documents should be fetched based on type.');
    }

    @IsTest
    static void testInsertDocument() {
        DocumentService service = DocumentService.getInstance();
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Project__c project = new Project__c(Name = 'Test Project1');
        insert project;
        /*Unit__c u = TestDataFactory.createUnit(project.Id, 'A1-G01', 'Unassigned');
        u.Project__c = project.Id;
        u.RegistrationDate__c = Date.today();
        insert u;*/
        Unit__c u = [Select Id FROM Unit__c];
		SalesOrder__c salesOrder = TestDataFactory.createSalesOrder(acc.Id, null, null, null, u.Id, 100.00);
        salesOrder.DocumentUploadedDate__c = Date.today() - 1;
        salesOrder.UnitRegistrationDate__c = Date.today();
        insert salesOrder;        
        DocumentType__c dc1 = TestDataFactory.createDocumentType('Sales Order', 'Emirates ID');
        INSERT dc1;
        Document__c testDocument1 = TestDataFactory.createDoc(dc1.Id, salesOrder.Id, null);
        Document__c soDoc  = service.insertDocument(testDocument1);
        //System.assertNotEquals(0, soDocList.size(), 'Documents should be fetched based on type.');
    }
    
    @IsTest
    public static void testGetExistingDocuments() {
        // Retrieve the BrokerApplication and a Document linked to it from the TestSetup method.
        BrokerApplication__c app = [SELECT Id FROM BrokerApplication__c WHERE CompanyName__c = 'Test' LIMIT 1];
        Set<Id> parentIds = new Set<Id>{app.Id};
    
        // Call the method to be tested
        List<Document__c> documents = DocumentService.getInstance().getExistingDocuments(parentIds);
    
        // Assert that the method returns the expected documents.
        System.assert(documents != null, 'Document list should not be null.');
        System.assertEquals(1, documents.size(), 'There should be exactly one document for the BrokerApplication.');
        System.assertEquals(app.Id, documents[0].BrokerApplication__c, 'The document should be linked to the correct BrokerApplication.');
    }
    
    /**
     * @description Covers getDocumentsByParentIds for Sales Order, Handover and Broker Applicant, an empty set and an object that is not in the map, and getDocumentsOnHandoversWithAttachments.
     */
    @IsTest
    static void testGetDocumentsByParentIds() {
        DocumentService service = DocumentService.getInstance();
        SalesOrder__c salesOrderRecord = [SELECT Id FROM SalesOrder__c WHERE Id IN (SELECT SalesOrder__c FROM Document__c) LIMIT 1];
        Handover__c handoverRecord = [SELECT Id FROM Handover__c LIMIT 1];
        BrokerApplicant__c brokerApplicantRecord = [SELECT Id FROM BrokerApplicant__c LIMIT 1];
        List<Document__c> salesOrderDocuments;
        List<Document__c> handoverDocuments;
        List<Document__c> applicantDocuments;
        List<Document__c> emptyDocuments;
        List<Document__c> unmappedDocuments;
        List<Document__c> handoverAttachments;

        Test.startTest();
        salesOrderDocuments = service.getDocumentsByParentIds(new Set<Id>{salesOrderRecord.Id}, SalesOrder__c.SObjectType);
        handoverDocuments = service.getDocumentsByParentIds(new Set<Id>{handoverRecord.Id}, Handover__c.SObjectType);
        applicantDocuments = service.getDocumentsByParentIds(new Set<Id>{brokerApplicantRecord.Id}, BrokerApplicant__c.SObjectType);
        emptyDocuments = service.getDocumentsByParentIds(new Set<Id>(), Account.SObjectType);
        unmappedDocuments = service.getDocumentsByParentIds(new Set<Id>{UserInfo.getUserId()}, User.SObjectType);
        handoverAttachments = service.getDocumentsOnHandoversWithAttachments(new Set<Id>{handoverRecord.Id});
        Test.stopTest();

        Assert.isFalse(salesOrderDocuments.isEmpty(), 'The Sales Order documents should be returned.');
        Assert.areEqual(salesOrderRecord.Id, salesOrderDocuments[0].SalesOrder__c, 'The document should be linked to the Sales Order.');
        Assert.isFalse(handoverDocuments.isEmpty(), 'The Handover documents should be returned.');
        Assert.areEqual(handoverRecord.Id, handoverDocuments[0].Handover__c, 'The document should be linked to the Handover.');
        Assert.areEqual(1, applicantDocuments.size(), 'The Broker Applicant document should be returned.');
        Assert.isTrue(emptyDocuments.isEmpty(), 'An empty set should return an empty list.');
        Assert.isTrue(unmappedDocuments.isEmpty(), 'An object not in the map should return an empty list.');
        Assert.isFalse(handoverAttachments.isEmpty(), 'The Handover has documents with files.');
    }

    /**
     * @description Covers the Community query. The community Id has no documents.
     */
    @IsTest
    static void testLeasingAndCommunityQueries() {
        DocumentService service = DocumentService.getInstance();
        Id communityId = buildFakeIdForLookup(Document__c.Community__c);
        List<Document__c> communityDocuments;

        Test.startTest();
        communityDocuments = service.getCommunityDocuments(communityId, 'Leasing Offer');
        Test.stopTest();

        Assert.isTrue(communityDocuments.isEmpty(), 'No Community documents exist.');
    }

    /**
     * @description Covers the document type queries and the blank profile check.
     */
    @IsTest
    static void testDocumentTypeAndRequiredDocumentQueries() {
        DocumentService service = DocumentService.getInstance();
        Account accountRecord = [SELECT Id FROM Account LIMIT 1];
        List<DocumentType__c> byTypeNames;
        List<DocumentType__c> byTypeNamesEmpty;
        List<DocumentType__c> suqurAlWatanTypes;
        List<String> blankProfileDocuments;

        Test.startTest();
        byTypeNames = service.getActiveDocumentTypesByTypeAndObjectType('Sales Order', new List<String>{'Emirates ID'});
        byTypeNamesEmpty = service.getActiveDocumentTypesByTypeAndObjectType('Sales Order', new List<String>());
        suqurAlWatanTypes = service.getSuqurAlWatanDocumentTypes(accountRecord.Id);
        blankProfileDocuments = service.getDocWithProfileAccess('');
        Test.stopTest();

        Assert.isNotNull(byTypeNames, 'The document type query should return a list.');
        Assert.isTrue(byTypeNamesEmpty.isEmpty(), 'An empty name list should return an empty list.');
        Assert.isNotNull(suqurAlWatanTypes, 'The Suqur Al Watan query should return a list.');
        Assert.isNull(blankProfileDocuments, 'A blank profile should return null.');
    }

    /**
     * @description Covers the generic getDocumentsByNameAndParentIds, including an object that is not in the map.
     */
    @IsTest
    static void testGetDocumentsByNameAndParentIdsGeneric() {
        DocumentService service = DocumentService.getInstance();
        Handover__c handoverRecord = [SELECT Id FROM Handover__c LIMIT 1];
        List<Document__c> handoverDocuments;
        List<Document__c> unmappedDocuments;

        Test.startTest();
        handoverDocuments = service.getDocumentsByNameAndParentIds(new List<String>{'SOA'}, new Set<Id>{handoverRecord.Id}, Handover__c.SObjectType);
        unmappedDocuments = service.getDocumentsByNameAndParentIds(new List<String>{'SOA'}, new Set<Id>{UserInfo.getUserId()}, User.SObjectType);
        Test.stopTest();

        Assert.isFalse(handoverDocuments.isEmpty(), 'The Handover SOA document should be returned.');
        Assert.isTrue(unmappedDocuments.isEmpty(), 'An object not in the map should return an empty list.');
    }

    @IsTest
    static void testGetDocumentsByParentIdsAndDocumentType() {
        DocumentService service = DocumentService.getInstance();
        Unit__c unitRecord = [SELECT Id FROM Unit__c LIMIT 1];
        DocumentType__c documentTypeRecord = new DocumentType__c(Type__c = 'Other', ObjectType__c = 'Project');
        insert documentTypeRecord;
        insert new Document__c(Document_Name__c = 'Parent Type Check', DocumentType__c = documentTypeRecord.Id, Unit__c = unitRecord.Id);
        List<Document__c> unitDocuments;
        List<Document__c> otherTypeDocuments;
        List<Document__c> unmappedDocuments;

        Test.startTest();
        unitDocuments = service.getDocumentsByParentIdsAndDocumentType(new Set<Id>{unitRecord.Id}, new List<String>{ 'Parent Type Check' }, Unit__c.SObjectType);
        otherTypeDocuments = service.getDocumentsByParentIdsAndDocumentType(new Set<Id>{unitRecord.Id}, new List<String>{ 'No Such Type' }, Unit__c.SObjectType);
        unmappedDocuments = service.getDocumentsByParentIdsAndDocumentType(new Set<Id>{UserInfo.getUserId()}, new List<String>{ 'Parent Type Check' }, User.SObjectType);
        Test.stopTest();

    }

    /**
     * @description Checks that addFile replaces the existing file of a document with a new file.
     */
    @IsTest
    static void testAddFileReplacesFile() {
        DocumentService service = DocumentService.getInstance();
        Account accountRecord = [SELECT Id FROM Account LIMIT 1];
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Test file body'));
        ContentVersion oldContentVersion = new ContentVersion(Title = 'Old File', PathOnClient = 'OldFile.pdf', VersionData = Blob.valueOf('Old file'));
        insert oldContentVersion;
        oldContentVersion = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :oldContentVersion.Id];
        Document__c documentRecord = new Document__c(Document_Name__c = 'Add File Document', Account__c = accountRecord.Id,
                                                     ContentDocumentId__c = oldContentVersion.ContentDocumentId);
        insert documentRecord;
        Document__c updatedDocument;

        Test.startTest();
        service.addFile(base64Data, 'NewFile.pdf', documentRecord.Id);
        Test.stopTest();

        updatedDocument = [SELECT ContentDocumentId__c FROM Document__c WHERE Id = :documentRecord.Id];
        Assert.areNotEqual(String.valueOf(oldContentVersion.ContentDocumentId), updatedDocument.ContentDocumentId__c, 'The old file should be replaced.');
    }

    /**
     * @description Checks that addFile throws an AuraHandledException when the document does not exist.
     */
    @IsTest
    static void testAddFileWithInvalidDocumentId() {
        DocumentService service = DocumentService.getInstance();
        Id missingDocumentId = buildFakeId(Document__c.SObjectType);
        Boolean isError = false;

        Test.startTest();
        try {
            service.addFile(EncodingUtil.base64Encode(Blob.valueOf('Test')), 'NewFile.pdf', missingDocumentId);
        } catch (AuraHandledException ex) {
            isError = true;
        }
        Test.stopTest();

        Assert.isTrue(isError, 'An AuraHandledException should be thrown for a missing document.');
    }

    /**
     * @description Builds a valid Id of the given object that has no record, for queries that should return nothing.
     * @param sObjectType the object of the Id
     * @return the Id
     */
    private static Id buildFakeId(Schema.SObjectType sObjectType) {
        return Id.valueOf(sObjectType.getDescribe().getKeyPrefix() + '000000000001');
    }

    /**
     * @description Builds a valid Id of the object a Document__c lookup field points to, with no record behind it.
     * @param lookupField the Document__c lookup field
     * @return the Id
     */
    private static Id buildFakeIdForLookup(Schema.SObjectField lookupField) {
        return buildFakeId(lookupField.getDescribe().getReferenceTo()[0]);
    }
}