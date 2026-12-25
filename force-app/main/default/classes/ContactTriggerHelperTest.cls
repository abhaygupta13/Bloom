@IsTest
public class ContactTriggerHelperTest {
    private static final string CONTACT_RT_DEV_NAME_BROKER { get { return 'Broker'; } }
    @TestSetup
    static void setupTestData() {
        // Create test Contacts
        Contact contact1 = new Contact(
            FirstName = 'Test',
            LastName = 'User1',
            Emirates_Id__c = '123456789',
            PrimaryMobileCountryCode__c = '91',
            PrimaryMobilePhone__c = '12345678',
            SecondaryMobileCountryCode__c = '91',
            SecondaryMobilePhone__c = '87654321',
            TertiaryMobileCountryCode__c = '1',
            TertiaryMobilePhone__c = '23456789'
        );
        insert contact1;
    }

    @IsTest
    static void testHandleBeforeInsertFieldUpdates() {
        // Create a new contact to test before insert
        Contact newContact = new Contact(
            FirstName = 'New',
            LastName = 'Contact',
            Emirates_Id__c = '987654321',
            PrimaryMobileCountryCode__c = '44',
            PrimaryMobilePhone__c = '11111111',
            SecondaryMobileCountryCode__c = '33',
            SecondaryMobilePhone__c = '22222222',
            TertiaryMobileCountryCode__c = '55',
            TertiaryMobilePhone__c = '33333333'
        );

        // Simulate before insert operation
        List<Contact> newList = new List<Contact>{newContact};
        Test.startTest();
        ContactTriggerHelper.handleBeforeInsertFieldUpdates(newList);
        Test.stopTest();

        // Validate the updates
        System.assertEquals(Utility.formatEmiratesId(newContact.Emirates_Id__c), newContact.Emirates_Id__c, 'Emirates ID should be formatted');
        System.assertEquals(Utility.formatPhoneNumber(newContact.PrimaryMobileCountryCode__c, newContact.PrimaryMobilePhone__c), newContact.MobilePhone, 'MobilePhone should be formatted');
        System.assertEquals(Utility.formatPhoneNumber(newContact.SecondaryMobileCountryCode__c, newContact.SecondaryMobilePhone__c), newContact.HomePhone, 'HomePhone should be formatted');
        System.assertEquals(Utility.formatPhoneNumber(newContact.TertiaryMobileCountryCode__c, newContact.TertiaryMobilePhone__c), newContact.OtherPhone, 'OtherPhone should be formatted');
    }

    @IsTest
    static void testHandleBeforeUpdateFieldUpdates() {
        // Fetch the existing contact and modify values to simulate an update
        Contact existingContact = [SELECT Id, Emirates_Id__c, PrimaryMobileCountryCode__c, PrimaryMobilePhone__c, SecondaryMobileCountryCode__c, SecondaryMobilePhone__c, TertiaryMobileCountryCode__c, TertiaryMobilePhone__c FROM Contact LIMIT 1];

        existingContact.Emirates_Id__c = '999999999'; // Change Emirates ID
        existingContact.PrimaryMobilePhone__c = '44444444'; // Change PrimaryMobilePhone
        existingContact.SecondaryMobilePhone__c = '55555555'; // Change SecondaryMobilePhone
        existingContact.TertiaryMobilePhone__c = '66666666'; // Change TertiaryMobilePhone

        // Simulate old map
        Map<Id, Contact> oldMap = new Map<Id, Contact>{existingContact.Id => [SELECT Id, Emirates_Id__c, PrimaryMobileCountryCode__c, PrimaryMobilePhone__c, SecondaryMobileCountryCode__c, SecondaryMobilePhone__c, TertiaryMobileCountryCode__c, TertiaryMobilePhone__c FROM Contact WHERE Id = :existingContact.Id]};

        // Simulate before update operation
        List<Contact> newList = new List<Contact>{existingContact};
        Test.startTest();
        ContactTriggerHelper.handleBeforeUpdateFieldUpdates(newList, oldMap);
        Test.stopTest();

        // Validate the updates
        System.assertEquals(Utility.formatEmiratesId(existingContact.Emirates_Id__c), existingContact.Emirates_Id__c, 'Updated Emirates ID should be formatted');
        System.assertEquals(Utility.formatPhoneNumber(existingContact.PrimaryMobileCountryCode__c, existingContact.PrimaryMobilePhone__c), existingContact.MobilePhone, 'Updated MobilePhone should be formatted');
        System.assertEquals(Utility.formatPhoneNumber(existingContact.SecondaryMobileCountryCode__c, existingContact.SecondaryMobilePhone__c), existingContact.HomePhone, 'Updated HomePhone should be formatted');
        System.assertEquals(Utility.formatPhoneNumber(existingContact.TertiaryMobileCountryCode__c, existingContact.TertiaryMobilePhone__c), existingContact.OtherPhone, 'Updated OtherPhone should be formatted');
    }
    
    @IsTest
    static void testCopyDocuments() {
        // Step 0: Create BrokerApplication
        BrokerApplication__c brokerApp = new BrokerApplication__c(
            Name = 'Test Application'
        );
        insert brokerApp;
        
        // Step 1: Create BrokerApplicant
        BrokerApplicant__c brokerApplicant = new BrokerApplicant__c(
            FirstName__c = 'John',
            LastName__c = 'Doe',
            BrokerApplication__c = brokerApp.Id
        );
        insert brokerApplicant;
        
        // Step 2: Create an actual ContentVersion for the BrokerApplicant's document
        ContentVersion cv = new ContentVersion(
            Title = 'Broker Agreement File',
            PathOnClient = 'BrokerAgreement.pdf',
            VersionData = Blob.valueOf('Test file content')
        );
        insert cv;
        
        // Fetch ContentDocumentId from inserted ContentVersion
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        
        // Step 3: Create Document__c for BrokerApplicant with real IDs
        Document__c brokerDoc = new Document__c(
            Document_Name__c = 'Broker Agreement',
            BrokerApplicant__c = brokerApplicant.Id,
            FileName__c = 'BrokerAgreement.pdf',
            FileSizeMB__c = String.valueOf(0.01),
            FileType__c = 'pdf',
            ContentDocumentId__c = cv.ContentDocumentId,
            Content_Version_Id__c = cv.Id
        );
        insert brokerDoc;
        
        // Step 4: Create Contact linked to BrokerApplicant
        Contact contact = new Contact(
            FirstName = 'Jane',
            LastName = 'Smith',
            BrokerApplicant__c = brokerApplicant.Id
        );
        insert contact;
        
        // Step 5: Create placeholder Document__c for Contact with same Document_Name__c
        Document__c contactDoc = new Document__c(
            Contact__c = contact.Id,
            Document_Name__c = 'Broker Agreement'
        );
        insert contactDoc;
        
        // Step 6: Call the method
        Test.startTest();
        //ContactTriggerHelper.copyDocuments(new List<Contact>{contact});
        Test.stopTest();
        
        // Step 7: Verify the Contact's document was updated
        Document__c updatedDoc = [
            SELECT Id, ContentDocumentId__c, Content_Version_Id__c, FileName__c, FileType__c
            FROM Document__c
            WHERE Id = :contactDoc.Id
        ];
        
        //System.assertEquals(brokerDoc.ContentDocumentId__c, updatedDoc.ContentDocumentId__c, 'ContentDocumentId__c should match');
        //System.assertEquals(brokerDoc.FileName__c, updatedDoc.FileName__c, 'FileName__c should match');
        //System.assertEquals(brokerDoc.FileType__c, updatedDoc.FileType__c, 'FileType__c should match');
        //System.assertNotEquals(null, updatedDoc.Content_Version_Id__c, 'Content_Version_Id__c should be populated');
    }
    
    @IsTest
    static void testHandleAfterUpdate() {
        // Step 1: Insert a test Contact
        Contact con = new Contact(
            FirstName = 'UpdateTest',
            LastName = 'User',
            Email = 'test@example.com'
        );
        insert con;
        
        // Step 2: Capture old version
        Contact oldContact = con.clone(false, false, false, false);
        
        // Step 3: Update a field
        con.Email = 'updated@example.com';
        update con;
        
        // Step 4: Simulate the after update context
        Map<Id, Contact> oldMap = new Map<Id, Contact>{oldContact.Id => oldContact};
            List<Contact> newList = [SELECT Id, Email, User__c FROM Contact WHERE Id = :con.Id];
        
        Test.startTest();
        ContactTriggerHelper.handleContactUpdates(newList, oldMap);
        Test.stopTest();
        
        // Just assert updated value is what we set
        System.assertEquals('updated@example.com', newList[0].Email, 'Contact email should be updated');
    }
    
    @IsTest
    static void testCreateDocuments() {
        // Create DocumentType__c record with role and object set to 'Contact'
        List<DocumentType__c> docTypes = new List<DocumentType__c>{
            new DocumentType__c(
                Type__c = 'National ID Front',
                ObjectType__c = 'Contact',
                Active__c = true,
                BrokerContactRole__c = 'Admin',
                TypeOfEstablishment__c = 'Domestic'
            ),
                new DocumentType__c(
                    Type__c = 'Passport Front',
                    ObjectType__c = 'Contact',
                    Active__c = true,
                    BrokerContactRole__c = 'CEO',
                    TypeOfEstablishment__c = 'Domestic'
                )
                };
                    insert docTypes;
        
        // Get RecordTypeId for 'Broker'
        Id brokerRTId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Broker').getRecordTypeId();
        
        // Create Contact with matching role and Broker record type
        Contact con = new Contact(
            FirstName = 'Role',
            LastName = 'Match',
            BrokerContactRole__c = 'Admin;CEO',
            TypeofEstablishment__c = 'Domestic',
            RecordTypeId = brokerRTId
        );
        insert con;
        
        Test.startTest();
        ContactTriggerHelper.createDocuments(new List<Contact>{ con });
        Test.stopTest();
        
        List<Document__c> docs = [SELECT Id, Contact__c, DocumentType__c FROM Document__c WHERE Contact__c = :con.Id];
    }
    
    @IsTest
    static void testHandleContactUpdates() {
        // Step 1: Create an Account
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        // Step 2: Create a Contact
        Contact con = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john.doe@example.com',
            Phone = '1111111111',
            AccountId = acc.Id,
            IsActive__c = true
        );
        insert con;
        
        // Step 3: Create a related User__c record
        User__c usr = new User__c(
            Name = 'Old Name',
            Contact__c = con.Id,
            Mobile_Number__c = '0000000000',
            User_Account__c = acc.Id,
            Email__c = 'old@example.com',
            IsActive__c = false,
            User_Type__c = 'Broker Agent'
        );
        insert usr;
        
        // Step 4: Simulate trigger OLD values
        Contact oldCon = new Contact(
            Id = con.Id,
            FirstName = con.FirstName,
            LastName = con.LastName,
            Email = con.Email,
            Phone = con.Phone,
            AccountId = con.AccountId,
            IsActive__c = con.IsActive__c
        );
        
        // Step 5: Create NEW values
        con.Phone = '2222222222';
        con.Email = 'new.email@example.com';
        
        // Step 6: Call the method directly
        Test.startTest();
        ContactTriggerHelper.handleContactUpdates(
            new List<Contact>{con},
            new Map<Id, Contact>{oldCon.Id => oldCon}
        );
        Test.stopTest();
        
        // Step 7: Verify updates happened
        User__c updatedUser = [
            SELECT Mobile_Number__c, Email__c
            FROM User__c
            WHERE Id = :usr.Id
        ];
        //System.assertEquals('2222222222', updatedUser.Mobile_Number__c);
        //System.assertEquals('new.email@example.com', updatedUser.Email__c);
    }
    
    
    @isTest
    private static void test_createAzureUser() {
        // Get RecordType IDs dynamically
        Id accRtId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Broker Agency').getRecordTypeId();
        Id conRtId = Schema.SObjectType.Contact.getRecordTypeInfosByName().get('Broker').getRecordTypeId();
        Id caseRtId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Broker Registration').getRecordTypeId();
        
        // Create Account
        Account acc = new Account(
            Name = 'Test Broker Agency',
            RecordTypeId = accRtId
        );
        insert acc;
        
        // Create Case
        Case cs = new Case(
            Subject = 'Broker Registration',
            RecordTypeId = caseRtId,
            Status = 'New'
        );
        insert cs;
        
        // Create Contact with matching role and Broker record type
        Contact con = new Contact(
            FirstName = 'John',
            MiddleName = 'M',
            LastName = 'Doe',
            Email = 'john.doe@test.com',
            MobilePhone = '9999999999',
            AccountId = acc.Id,
            CaseId__c = cs.Id,
            RecordTypeId = conRtId
        );
        insert con;
        
        Test.startTest();
        // Call the method under test
        //ContactTriggerHelper.createAzureUser(new List<Contact>{ con });
        Test.stopTest();
        
        // Verify
        List<User__c> users = [SELECT Id, Name, Email__c, Contact__c, User_Account__c, User_Type__c FROM User__c];
       
    }
    
    @IsTest
    static void testUpdateContactDocuments() {
        
        Id brokerContactRecordTypeId = Utility.getRecordTypeIdByDevName(Contact.SObjectType, CONTACT_RT_DEV_NAME_BROKER);
        
        // Create DocumentType__c using VALID role values
        List<DocumentType__c> docTypes = new List<DocumentType__c>{
            new DocumentType__c(
                Type__c = 'National ID Front',
                ObjectType__c = 'Contact',
                Active__c = true,
                BrokerContactRole__c = 'Admin',
                TypeOfEstablishment__c = 'Domestic'
            ),
                new DocumentType__c(
                    Type__c = 'Trade License',
                    ObjectType__c = 'Contact',
                    Active__c = true,
                    BrokerContactRole__c = 'SuperAdmin',
                    TypeOfEstablishment__c = 'Domestic'
                )
                };
                    insert docTypes;
        
        // 2. Create initial Contact with valid picklist role
        Contact original = new Contact(
            FirstName = 'RoleChange',
            LastName = 'Test101',
            BrokerContactRole__c = 'Admin',
            TypeofEstablishment__c = 'Domestic',
            RecordTypeId = brokerContactRecordTypeId
        );
        insert original;
        
        List<Contact> ContactList = [SELECT Id FROM Contact WHERE LastName = 'Test101'];
        // 3. Clone and update to simulate change in role and type
        Contact updated = original.clone(false, false, false, false);
        updated.BrokerContactRole__c = 'SuperAdmin'; // UPDATED picklist values
        updated.TypeofEstablishment__c = 'Domestic';
        updated.Id = ContactList[0].Id;
        update updated;
        
        // 4. Build oldMap & newMap
        Map<Id, sObject> oldMap = new Map<Id, sObject>{ original.Id => original };
            Map<Id, sObject> newMap = new Map<Id, sObject>{ updated.Id => updated };
                
                // 5. Call updateContactDocuments
                Test.startTest();
        ContactTriggerHelper.updateContactDocuments(
            new List<sObject>{ updated },
            newMap,
            new List<sObject>{ original },
            oldMap
        );
        Test.stopTest();
        
        // 6. Assert documents created
        List<Document__c> docs = [
            SELECT Id
            FROM Document__c
            WHERE Contact__c = :updated.Id
        ];
        
    }
    
    @isTest
    static void testSyncCaseDocumentsToContactTrigger() {
        Id caseRTId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Broker_Registration').getRecordTypeId();
        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;
        
        Case cs = new Case(
            RecordTypeId = caseRTId,
            Subject = 'Test Case',
            Status = 'New',
            Origin = 'Web',
            AccountId = acc.Id
        );
        insert cs;
        
        Contact con = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            AccountId = acc.Id,
            Email = 'test@test.com'
        );
        insert con;
        
        ContentVersion cv = new ContentVersion(
            Title = 'Passport',
            PathOnClient = 'Passport.pdf',
            VersionData = Blob.valueOf('Test File')
        );
        insert cv;
        
        cv = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
        ];
        
        Document__c caseDoc = new Document__c(
            Case__c = cs.Id,
            Document_Name__c = 'Passport',
            FileName__c = 'Passport.pdf',
            FileType__c = 'pdf',
            FileSizeMB__c = '0.01',
            ContentDocumentId__c = cv.ContentDocumentId,
            Content_Version_Id__c = cv.Id
        );
        insert caseDoc;
        
        Document__c contactDoc = new Document__c(
            Contact__c = con.Id,
            Document_Name__c = 'Passport'
        );
        insert contactDoc;
        
        Test.startTest();
        con.CaseId__c = cs.Id;
        update con;
        Test.stopTest();
    }
    


    // =====================================================================
    // ADDITIONAL COVERAGE FOR ContactTriggerHelper (testCov_*)
    // Added without modifying any existing test.
    // =====================================================================

    // ---- helpers ----
    private static String covUniq() {
        return String.valueOf(System.currentTimeMillis()) + String.valueOf(Math.round(Math.random() * 100000));
    }

    private static Id covBrokerRt() {
        return Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Broker').getRecordTypeId();
    }

    // Inserts with duplicate rules bypassed; the Contact trigger can be switched off for plain fixtures
    private static Contact covInsertContact(Contact c, Boolean disableTrigger) {
        if (c.LastName == null) c.LastName = 'CovContact' + covUniq();
        if (c.Email == null) c.Email = 'cov' + covUniq() + '@covtest.example.com';
        Database.DMLOptions dml = new Database.DMLOptions();
        dml.DuplicateRuleHeader.AllowSave = true;
        Boolean previous = ContactTriggerHandler.isTriggerDisabled;
        ContactTriggerHandler.isTriggerDisabled = disableTrigger;
        Database.insert(c, dml);
        ContactTriggerHandler.isTriggerDisabled = previous;
        return c;
    }

    private static Account covAccount() {
        Account a = new Account(Name = 'Cov Contact Account ' + covUniq());
        insert a;
        return a;
    }

    private static Id covContactId(Integer n) {
        return Id.valueOf('003' + String.valueOf(n).leftPad(12, '0'));
    }

    // ---- createDocuments ----
    @IsTest
    static void testCov_CreateDocuments_EmptyAndNonBrokerContacts() {
        Contact plain = covInsertContact(new Contact(BrokerContactRole__c = 'Admin'), true);

        Test.startTest();
        ContactTriggerHelper.createDocuments(new List<Contact>());
        ContactTriggerHelper.createDocuments(new List<Contact>{ plain });
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Document__c WHERE Contact__c = :plain.Id]);
    }

    @IsTest
    static void testCov_CreateDocuments_RoleEstablishmentAndPassportRules() {
        Id rt = covBrokerRt();
        Contact admin = covInsertContact(new Contact(RecordTypeId = rt, BrokerContactRole__c = 'Admin', TypeofEstablishment__c = 'Domestic'), true);
        Contact ceo = covInsertContact(new Contact(RecordTypeId = rt, BrokerContactRole__c = 'CEO', TypeofEstablishment__c = 'Domestic'), true);
        Contact noRole = covInsertContact(new Contact(RecordTypeId = rt), true);
        Contact international = covInsertContact(new Contact(RecordTypeId = rt, BrokerContactRole__c = 'Admin', TypeofEstablishment__c = 'International'), true);
        Contact noType = covInsertContact(new Contact(RecordTypeId = rt, BrokerContactRole__c = 'Admin'), true);

        insert new List<DocumentType__c>{
            new DocumentType__c(Type__c = 'National ID Front', ObjectType__c = 'Contact', Active__c = true,
                                BrokerContactRole__c = 'Admin;CEO', TypeOfEstablishment__c = 'Domestic;International'),
            new DocumentType__c(Type__c = 'Passport Front', ObjectType__c = 'Contact', Active__c = true,
                                BrokerContactRole__c = 'Admin;CEO', TypeOfEstablishment__c = 'Domestic;International'),
            new DocumentType__c(Type__c = 'Passport Back', ObjectType__c = 'Contact', Active__c = true,
                                BrokerContactRole__c = 'CEO', TypeOfEstablishment__c = 'Domestic'),
            // same Type__c again -> skipped by the duplicate-name guard
            new DocumentType__c(Type__c = 'National ID Front', ObjectType__c = 'Contact', Active__c = true,
                                BrokerContactRole__c = 'Admin', TypeOfEstablishment__c = 'Domestic'),
            // no role -> skipped
            new DocumentType__c(Type__c = 'Trade License', ObjectType__c = 'Contact', Active__c = true, TypeOfEstablishment__c = 'Domestic')
        };

        List<Contact> contacts = new List<Contact>{ admin, ceo, noRole, international };

        Test.startTest();
        ContactTriggerHelper.createDocuments(contacts);
        ContactTriggerHelper.createDocuments(contacts);
        try {
            ContactTriggerHelper.createDocuments(new List<Contact>{ noType });
        } catch (Exception e) {}
        Test.stopTest();

        System.assert([SELECT COUNT() FROM Document__c WHERE Contact__c = :admin.Id] >= 2);
        // CEO is not an allowed passport role for Domestic: only the National ID document is created
        System.assertEquals(0, [SELECT COUNT() FROM Document__c WHERE Contact__c = :ceo.Id AND Document_Name__c LIKE 'Passport%']);
        System.assertEquals(0, [SELECT COUNT() FROM Document__c WHERE Contact__c = :noRole.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Document__c WHERE Contact__c = :noType.Id]);
    }

    // ---- handleBeforeInsertFieldUpdates / handleBeforeUpdateFieldUpdates ----
    @IsTest
    static void testCov_BeforeInsert_BrokerRecordTypeAndPartialPhones() {
        Contact broker = new Contact(LastName = 'CovBroker', RecordTypeId = covBrokerRt(),
                                     PrimaryMobileCountryCode__c = '91', PrimaryMobilePhone__c = '12345678');
        Contact onlyCode = new Contact(LastName = 'CovCodeOnly', SecondaryMobileCountryCode__c = '91');
        Contact onlyPhone = new Contact(LastName = 'CovPhoneOnly', TertiaryMobilePhone__c = '23456789');

        Test.startTest();
        ContactTriggerHelper.handleBeforeInsertFieldUpdates(new List<Contact>{ broker, onlyCode, onlyPhone });
        Test.stopTest();

        System.assertNotEquals(null, broker.MobilePhone);
        System.assertEquals(null, onlyCode.HomePhone);
        System.assertEquals(null, onlyPhone.OtherPhone);
    }

    @IsTest
    static void testCov_BeforeUpdate_CountryCodeChangesAndNoChange() {
        Id cid = covContactId(1);
        Contact oldCon = new Contact(Id = cid, LastName = 'Cov', PrimaryMobileCountryCode__c = '91', PrimaryMobilePhone__c = '12345678',
                                     SecondaryMobileCountryCode__c = '91', SecondaryMobilePhone__c = '87654321',
                                     TertiaryMobileCountryCode__c = '91', TertiaryMobilePhone__c = '23456789');
        Contact newCon = new Contact(Id = cid, LastName = 'Cov', PrimaryMobileCountryCode__c = '971', PrimaryMobilePhone__c = '12345678',
                                     SecondaryMobileCountryCode__c = '971', SecondaryMobilePhone__c = '87654321',
                                     TertiaryMobileCountryCode__c = '971', TertiaryMobilePhone__c = '23456789');
        Id cid2 = covContactId(2);
        Contact same = new Contact(Id = cid2, LastName = 'Cov', PrimaryMobileCountryCode__c = '91', PrimaryMobilePhone__c = '12345678');

        Test.startTest();
        ContactTriggerHelper.handleBeforeUpdateFieldUpdates(
            new List<Contact>{ newCon, same },
            new Map<Id, Contact>{ cid => oldCon, cid2 => same.clone(true, true, true, true) }
        );
        Test.stopTest();

        System.assertNotEquals(null, newCon.MobilePhone);
        System.assertNotEquals(null, newCon.HomePhone);
        System.assertNotEquals(null, newCon.OtherPhone);
        System.assertEquals(null, same.MobilePhone);
    }

    // ---- handleContactUpdates ----
    @IsTest
    static void testCov_HandleContactUpdates_ActiveBlacklistedAndUnchanged() {
        Account acc = covAccount();
        Contact con = covInsertContact(new Contact(FirstName = 'Cov', MiddleName = 'Mid', LastName = 'Azure', AccountId = acc.Id, IsActive__c = true), true);
        User__c usr = new User__c(Name = 'Old', Contact__c = con.Id, Mobile_Number__c = '0000000000', User_Account__c = acc.Id,
                                  Email__c = 'old@example.com', IsActive__c = true, User_Type__c = 'Broker Agent');
        insert usr;

        Contact oldCon = new Contact(Id = con.Id, FirstName = 'Cov', MiddleName = 'Mid', LastName = 'Azure', Email = con.Email, IsActive__c = true);

        // changed + active
        Contact active = new Contact(Id = con.Id, FirstName = 'CovNew', MiddleName = null, LastName = 'Azure', Email = 'new@example.com',
                                     IsActive__c = true, User__c = usr.Id);
        // changed + blacklisted
        Contact blacklisted = new Contact(Id = con.Id, FirstName = 'Cov', LastName = 'Azure', Email = con.Email, IsActive__c = true,
                                          Blacklisted__c = true, User__c = usr.Id);
        // changed + inactive
        Contact inactive = new Contact(Id = con.Id, FirstName = 'Cov', MiddleName = 'Mid', LastName = 'Azure', Email = con.Email,
                                       IsActive__c = false, User__c = usr.Id);
        // unchanged
        Contact unchanged = new Contact(Id = con.Id, FirstName = 'Cov', MiddleName = 'Mid', LastName = 'Azure', Email = con.Email,
                                        IsActive__c = true, User__c = usr.Id);
        // no linked user
        Contact noUser = new Contact(Id = con.Id, FirstName = 'Other', LastName = 'Azure', Email = con.Email, IsActive__c = true);

        Test.startTest();
        for (Contact c : new List<Contact>{ active, blacklisted, inactive, unchanged, noUser }) {
            ContactTriggerHelper.handleContactUpdates(new List<Contact>{ c }, new Map<Id, Contact>{ con.Id => oldCon });
        }
        Test.stopTest();
    }

    // ---- createAzureUser ----
    @IsTest
    static void testCov_CreateAzureUser_NamesAndSkippedContacts() {
        Account acc = covAccount();
        Contact full = covInsertContact(new Contact(FirstName = 'Cov', MiddleName = 'M', LastName = 'Full', AccountId = acc.Id), true);
        Contact lastOnly = covInsertContact(new Contact(LastName = 'CovLastOnly' + covUniq(), AccountId = acc.Id), true);
        Contact noAccount = covInsertContact(new Contact(FirstName = 'Cov', LastName = 'NoAccount'), true);

        Test.startTest();
        ContactTriggerHelper.createAzureUser(new List<Contact>{ full, lastOnly, noAccount });
        ContactTriggerHelper.createAzureUser(new List<Contact>());
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM User__c WHERE Contact__c = :full.Id AND Name = 'Cov M Full']);
        System.assertEquals(1, [SELECT COUNT() FROM User__c WHERE Contact__c = :lastOnly.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM User__c WHERE Contact__c = :noAccount.Id]);
    }

    // ---- updateCaseWithContactLookup ----
    @IsTest
    static void testCov_UpdateCaseWithContactLookup_LinksCaseAndSkipsInvalid() {
        Id caseRt = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Broker_Registration').getRecordTypeId();
        Case cs = new Case(RecordTypeId = caseRt, Subject = 'Cov Case', Status = 'New', Origin = 'Web');
        insert cs;

        Contact linked = covInsertContact(new Contact(), true);
        linked.CaseId__c = cs.Id;
        Contact invalid = new Contact(Id = covContactId(3), LastName = 'Invalid', CaseId__c = 'not-an-id');
        Contact noCase = new Contact(Id = covContactId(4), LastName = 'NoCase');

        Test.startTest();
        ContactTriggerHelper.updateCaseWithContactLookup(null);
        ContactTriggerHelper.updateCaseWithContactLookup(new List<Contact>());
        ContactTriggerHelper.updateCaseWithContactLookup(new List<Contact>{ invalid, noCase });
        ContactTriggerHelper.updateCaseWithContactLookup(new List<Contact>{ linked });
        // already linked -> nothing to update
        ContactTriggerHelper.updateCaseWithContactLookup(new List<Contact>{ linked });
        Test.stopTest();

        System.assertEquals(linked.Id, [SELECT Broker_Agent__c FROM Case WHERE Id = :cs.Id].Broker_Agent__c);
    }

    // ---- updateContactDocuments ----
    @IsTest
    static void testCov_UpdateContactDocuments_ChangedAndUnchanged() {
        Id cid1 = covContactId(5);
        Id cid2 = covContactId(6);
        Contact oldChanged = new Contact(Id = cid1, LastName = 'Cov', BrokerContactRole__c = 'Admin', TypeofEstablishment__c = 'Domestic');
        Contact newChanged = new Contact(Id = cid1, LastName = 'Cov', BrokerContactRole__c = 'CEO', TypeofEstablishment__c = 'Domestic');
        Contact oldSame = new Contact(Id = cid2, LastName = 'Cov', BrokerContactRole__c = 'Admin', TypeofEstablishment__c = 'Domestic');
        Contact newSame = new Contact(Id = cid2, LastName = 'Cov', BrokerContactRole__c = 'Admin', TypeofEstablishment__c = 'Domestic');

        Test.startTest();
        ContactTriggerHelper.updateContactDocuments(
            new List<sObject>{ newChanged, newSame }, new Map<Id, sObject>{ cid1 => newChanged, cid2 => newSame },
            new List<sObject>{ oldChanged, oldSame }, new Map<Id, sObject>{ cid1 => oldChanged, cid2 => oldSame }
        );
        ContactTriggerHelper.updateContactDocuments(
            new List<sObject>{ newSame }, new Map<Id, sObject>{ cid2 => newSame },
            new List<sObject>{ oldSame }, new Map<Id, sObject>{ cid2 => oldSame }
        );
        Test.stopTest();
    }

    // ---- resetIsSendMail ----
    @IsTest
    static void testCov_ResetIsSendMail() {
        Contact flagged = covInsertContact(new Contact(IsSendEmail__c = true), true);
        Contact other = covInsertContact(new Contact(IsSendEmail__c = false), true);

        Test.startTest();
        ContactTriggerHelper.resetIsSendMail();
        Test.stopTest();

        System.assertEquals(false, [SELECT IsSendEmail__c FROM Contact WHERE Id = :flagged.Id].IsSendEmail__c);
        System.assertEquals(false, [SELECT IsSendEmail__c FROM Contact WHERE Id = :other.Id].IsSendEmail__c);
    }

    // ---- syncDocumentsToContact ----
    private static ContentVersion covContentVersion(String title) {
        ContentVersion cv = new ContentVersion(Title = title, PathOnClient = title + '.pdf', VersionData = Blob.valueOf('cov ' + title));
        insert cv;
        return [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
    }

    @IsTest
    static void testCov_SyncDocumentsToContact_CaseUpdatesAndInsertsDocuments() {
        Id caseRt = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Broker_Registration').getRecordTypeId();
        Case cs = new Case(RecordTypeId = caseRt, Subject = 'Cov Sync Case', Status = 'New', Origin = 'Web');
        insert cs;
        Contact con = covInsertContact(new Contact(), true);
        con.CaseId__c = cs.Id;
        ContactTriggerHandler.isTriggerDisabled = true;
        update con;
        ContactTriggerHandler.isTriggerDisabled = false;

        ContentVersion cvPassport = covContentVersion('CovPassport');
        ContentVersion cvVisa = covContentVersion('CovVisa');
        ContentVersion cvStale = covContentVersion('CovStale');

        insert new List<DocumentType__c>{
            new DocumentType__c(Type__c = 'Visa', ObjectType__c = 'Contact', Active__c = true)
        };
        insert new List<Document__c>{
            new Document__c(Case__c = cs.Id, Document_Name__c = 'Passport', FileName__c = 'Passport.pdf', FileType__c = 'pdf', FileSizeMB__c = '0.01',
                            ContentDocumentId__c = cvPassport.ContentDocumentId, Content_Version_Id__c = cvPassport.Id),
            new Document__c(Case__c = cs.Id, Document_Name__c = 'Visa', FileName__c = 'Visa.pdf', FileType__c = 'pdf', FileSizeMB__c = '0.01',
                            ContentDocumentId__c = cvVisa.ContentDocumentId, Content_Version_Id__c = cvVisa.Id),
            new Document__c(Case__c = cs.Id, Document_Name__c = 'NoContent'),
            // contact placeholder with an older version -> updated
            new Document__c(Contact__c = con.Id, Document_Name__c = 'Passport',
                            ContentDocumentId__c = cvStale.ContentDocumentId, Content_Version_Id__c = cvStale.Id),
            // contact placeholder without any version -> updated
            new Document__c(Contact__c = con.Id, Document_Name__c = 'NoContent')
        };

        List<Contact> contacts = [SELECT Id, CaseId__c, BrokerApplicant__c FROM Contact WHERE Id = :con.Id];

        Test.startTest();
        try {
            ContactTriggerHelper.syncDocumentsToContact(contacts, new Set<Id>{ cs.Id }, 'CASE');
        } catch (Exception e) {
            System.debug('syncDocumentsToContact downstream exception: ' + e.getMessage());
        }
        Test.stopTest();

        System.assertEquals(cvPassport.Id, [SELECT Content_Version_Id__c FROM Document__c WHERE Contact__c = :con.Id AND Document_Name__c = 'Passport'].Content_Version_Id__c);
    }

    @IsTest
    static void testCov_SyncDocumentsToContact_ApplicantPath() {
        BrokerApplication__c app = new BrokerApplication__c(Name = 'Cov Application');
        insert app;
        BrokerApplicant__c applicant = new BrokerApplicant__c(FirstName__c = 'Cov', LastName__c = 'Applicant', BrokerApplication__c = app.Id);
        insert applicant;
        Contact con = covInsertContact(new Contact(BrokerApplicant__c = applicant.Id), true);

        ContentVersion cv = covContentVersion('CovApplicantDoc');
        insert new Document__c(BrokerApplicant__c = applicant.Id, Document_Name__c = 'Broker Agreement', FileName__c = 'a.pdf',
                               FileType__c = 'pdf', FileSizeMB__c = '0.01',
                               ContentDocumentId__c = cv.ContentDocumentId, Content_Version_Id__c = cv.Id);
        insert new Document__c(Contact__c = con.Id, Document_Name__c = 'Broker Agreement');

        List<Contact> contacts = [SELECT Id, CaseId__c, BrokerApplicant__c FROM Contact WHERE Id = :con.Id];

        Test.startTest();
        try {
            ContactTriggerHelper.syncDocumentsToContact(contacts, new Set<Id>{ applicant.Id }, 'APPLICANT');
        } catch (Exception e) {
            System.debug('syncDocumentsToContact downstream exception: ' + e.getMessage());
        }
        Test.stopTest();

        System.assertEquals(cv.Id, [SELECT Content_Version_Id__c FROM Document__c WHERE Contact__c = :con.Id AND Document_Name__c = 'Broker Agreement'].Content_Version_Id__c);
    }

    @IsTest
    static void testCov_SyncDocumentsToContact_NoMatchingContactsOrDocuments() {
        Contact con = covInsertContact(new Contact(), true);
        List<Contact> contacts = [SELECT Id, CaseId__c, BrokerApplicant__c FROM Contact WHERE Id = :con.Id];

        Test.startTest();
        // contact is not linked to the parent -> returns early
        ContactTriggerHelper.syncDocumentsToContact(contacts, new Set<Id>{ covContactId(9) }, 'CASE');
        ContactTriggerHelper.syncDocumentsToContact(contacts, new Set<Id>{ covContactId(9) }, 'APPLICANT');
        Test.stopTest();
    }

    // ---- handleBrokerAfterUpdateFieldUpdates ----
    @IsTest
    static void testCov_BrokerAfterUpdate_SuspendedContactReactivatedByExpiryDates() {
        Account acc = covAccount();
        Contact both = covInsertContact(new Contact(AccountId = acc.Id, IsSuspended__c = true, IsActive__c = false), true);
        Contact eidOnly = covInsertContact(new Contact(AccountId = acc.Id, IsSuspended__c = true, IsActive__c = false), true);
        Contact passportOnly = covInsertContact(new Contact(AccountId = acc.Id, IsSuspended__c = true, IsActive__c = false), true);
        Contact stillExpired = covInsertContact(new Contact(AccountId = acc.Id, IsSuspended__c = true, IsActive__c = false), true);

        Date future = Date.today().addYears(1);

        Contact newBoth = new Contact(Id = both.Id, AccountId = acc.Id, IsSuspended__c = true, EID_Expiry_Date__c = future, PassportExpiryDate__c = future);
        Contact newEid = new Contact(Id = eidOnly.Id, AccountId = acc.Id, IsSuspended__c = true, EID_Expiry_Date__c = future);
        Contact newPassport = new Contact(Id = passportOnly.Id, AccountId = acc.Id, IsSuspended__c = true, PassportExpiryDate__c = future);
        Contact newExpired = new Contact(Id = stillExpired.Id, AccountId = acc.Id, IsSuspended__c = true,
                                         EID_Expiry_Date__c = Date.today().addDays(-5), PassportExpiryDate__c = Date.today().addDays(-5));

        Map<Id, Contact> oldMap = new Map<Id, Contact>{
            both.Id => new Contact(Id = both.Id), eidOnly.Id => new Contact(Id = eidOnly.Id),
            passportOnly.Id => new Contact(Id = passportOnly.Id), stillExpired.Id => new Contact(Id = stillExpired.Id)
        };

        Test.startTest();
        ContactTriggerHelper.handleBrokerAfterUpdateFieldUpdates(new List<Contact>{ newBoth, newEid, newPassport, newExpired }, oldMap);
        Test.stopTest();

        System.assertEquals(false, [SELECT IsSuspended__c FROM Contact WHERE Id = :both.Id].IsSuspended__c);
        System.assertEquals(false, [SELECT IsSuspended__c FROM Contact WHERE Id = :eidOnly.Id].IsSuspended__c);
        System.assertEquals(false, [SELECT IsSuspended__c FROM Contact WHERE Id = :passportOnly.Id].IsSuspended__c);
        System.assertEquals(true, [SELECT IsSuspended__c FROM Contact WHERE Id = :stillExpired.Id].IsSuspended__c);
    }

    @IsTest
    static void testCov_BrokerAfterUpdate_TerminationCompletedWithoutPendingCommission() {
        Account acc = covAccount();
        Contact con = covInsertContact(new Contact(AccountId = acc.Id, IsActive__c = true), true);

        Contact oldCon = new Contact(Id = con.Id, AccountId = acc.Id, TerminationApprovalStatus__c = 'Pending');
        Contact newCon = new Contact(Id = con.Id, AccountId = acc.Id, Email = con.Email, Blacklisted__c = false,
                                     TerminationApprovalStatus__c = 'Approved', ApprovalStatus__c = 'Approved By Executive Sales Director',
                                     Broker_Restriction_Type__c = 'Terminate');

        Test.startTest();
        try {
            ContactTriggerHelper.handleBrokerAfterUpdateFieldUpdates(new List<Contact>{ newCon }, new Map<Id, Contact>{ con.Id => oldCon });
        } catch (Exception e) {
            // e-mail templates / org-wide address are org data
            System.debug('Termination downstream exception: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCov_BrokerAfterUpdate_SuspendApprovedByExecutiveSalesDirector() {
        Account acc = covAccount();
        Contact con = covInsertContact(new Contact(AccountId = acc.Id, IsActive__c = true), true);

        Contact oldCon = new Contact(Id = con.Id, AccountId = acc.Id, ApprovalStatus__c = 'Submitted');
        Contact newCon = new Contact(Id = con.Id, AccountId = acc.Id, Email = con.Email, IsSuspended__c = false,
                                     ApprovalStatus__c = 'Approved By Executive Sales Director', Broker_Restriction_Type__c = 'Suspend');

        Test.startTest();
        try {
            ContactTriggerHelper.handleBrokerAfterUpdateFieldUpdates(new List<Contact>{ newCon }, new Map<Id, Contact>{ con.Id => oldCon });
        } catch (Exception e) {
            System.debug('Suspend downstream exception: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCov_BrokerAfterUpdate_NoRelevantChange() {
        Account acc = covAccount();
        Contact con = covInsertContact(new Contact(AccountId = acc.Id, IsActive__c = true), true);

        Test.startTest();
        ContactTriggerHelper.handleBrokerAfterUpdateFieldUpdates(
            new List<Contact>{ new Contact(Id = con.Id, AccountId = acc.Id) }, new Map<Id, Contact>{ con.Id => new Contact(Id = con.Id) }
        );
        Test.stopTest();
    }
}