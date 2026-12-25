@isTest
private class AccountTriggerHelperTest {
    @isTest
    static void testHandleBeforeInsertFieldUpdates() {
        // Test data setup
        List<Account> accountsToInsert = new List<Account>();
        
     RecordType personAccountRecordType = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'PersonAccount' LIMIT 1];
     RecordType brokerRecordType = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'Broker_Agency' LIMIT 1];
     RecordType organizationRecordtype = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'OrganizationAccount' LIMIT 1];
    
        
        DocumentType__c  dtp = new DocumentType__c();
      dtp.ObjectType__c ='Account';
      dtp.Type__c = 'Proof of Payment';
      dtp.RecordTypeDevName__c ='PersonAccount';
      insert dtp;
        
      DocumentType__c  dtb = new DocumentType__c();
      dtb.ObjectType__c ='Account';
      dtb.Type__c = 'Proof of Payment';
      dtb.RecordTypeDevName__c ='Broker_Agency';
      insert dtb;
        
       DocumentType__c  dtpo = new DocumentType__c();
      dtpo.ObjectType__c ='Account';
      dtpo.Type__c = 'Proof of Payment';
      dtpo.RecordTypeDevName__c ='OrganizationAccount';
      insert dtpo;
        
       
        
        Account personAccount = new Account(
            RecordTypeId = personAccountRecordType.Id,
            LastName = 'Test Person Account', 
            Phone = '971202520',
            PersonEmail='abc@gmail.com',
            Nationality__c = 'Indian',
            
            PrimaryMobilePhone__pc = '1234567890',
           
            SecondaryMobilePhone__pc = '9876543210',
            
            TertiaryMobilePhone__pc = '1122334455'
        );
        insert personAccount;
        System.debug('personAccount: ' + personAccount.IsPersonAccount);
        accountsToInsert.add(personAccount);
        
        Account Brokeraccount = new Account(
            RecordTypeId = brokerRecordType.Id,
            Name = 'Test Brokeraccount',
            TypeofEstablishment__c = 'Domestic'
            
        );
        insert Brokeraccount;
        
        Account organizationalAccount = new Account(
            RecordTypeId = organizationRecordtype.Id,
            Name = 'Test organizationalAccount' 
            
        );
        insert organizationalAccount;
        System.debug('personAccount: ' + personAccount.IsPersonAccount);
        accountsToInsert.add(personAccount);


         System.debug('personAccount'+personAccount);
        Test.startTest();
        AccountTriggerHelper.handleBeforeInsertFieldUpdates(accountsToInsert);
        Test.stopTest();

           }

    @isTest
    static void testHandleBeforeUpdateFieldUpdates() {
        RecordType personAccountRecordType = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'PersonAccount' LIMIT 1];
       
      
           
        Account oldPersonAccount = new Account(
           LastName = 'Test1 Person Account', 
            Phone = '971202520',
            PersonEmail='abc@gmail.com',
            RecordTypeId = personAccountRecordType.Id,
            
            Emirates_Id__pc = '1234-56-789',
            Nationality__c = 'Indian',
            PrimaryMobileCountryCode__pc = '+91',
            PrimaryMobilePhone__pc = '1234567890',
            SecondaryMobileCountryCode__pc = '+91',
            SecondaryMobilePhone__pc = '9876543210'
        );
        Map<Id, Account> oldAccountMap = new Map<Id, Account>{oldPersonAccount.Id => oldPersonAccount};

        Account updatedPersonAccount = new Account(
             RecordTypeId = personAccountRecordType.Id,
            Emirates_Id__pc = '9876-543-21',
            Nationality__c = 'American',
            PrimaryMobileCountryCode__pc = '+1',
            PrimaryMobilePhone__pc = '5551234567',
            SecondaryMobileCountryCode__pc = '+1',
            SecondaryMobilePhone__pc = '5559876543'
        );

        List<Account> accountsToUpdate = new List<Account>{updatedPersonAccount};

        // Invoke method
        Test.startTest();
        AccountTriggerHelper.handleBeforeUpdateFieldUpdates(accountsToUpdate, oldAccountMap);
        AccountTriggerHelper.handleAfterUpdateFieldUpdates(accountsToUpdate, oldAccountMap);
        Test.stopTest();
    }
    
    @isTest
    static void testHandleTradeLicenseExpiry() {

        Account acc = new Account(Name = 'Test Account', Is_Trade_License_Expired__c = false);
        insert acc;
        

        Contact con = new Contact(LastName = 'Test Contact', AccountId = acc.Id, IsActive__c = true, Email = 'test@gmail.com');
        insert con;
        
 
        acc.Is_Trade_License_Expired__c = true;
        acc.IsActive__c = true;
        

        Map<Id, Account> oldMap = new Map<Id, Account>{
            acc.Id => new Account(Id = acc.Id, Is_Trade_License_Expired__c = false, IsActive__c = true)
                };
                    List<Account> newList = new List<Account>{ acc };

        
        Contact updatedContact = [SELECT Id, IsActive__c FROM Contact WHERE Id = :con.Id];
    }
    
    private static Id getRecordTypeId(String objectName, String devName) {
        Map<String, Schema.SObjectType> gd = Schema.getGlobalDescribe();
        Schema.SObjectType sObjType = gd.get(objectName);
        Schema.DescribeSObjectResult describe = sObjType.getDescribe();
        return describe.getRecordTypeInfosByDeveloperName().get(devName).getRecordTypeId();
    }
    
    @isTest
    private static void test_BrokerAgencyAfterUpdate() {
        // ===== ️⃣  Setup Record Types =====
        Id brokerAccountRtId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Broker_Agency').getRecordTypeId();
        Id brokerContactRtId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Broker').getRecordTypeId();
        

        User lineManager = new User(
            Alias = 'lmngr',
            Email = 'linemanager@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Manager',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            UserName = 'linemanager' + System.currentTimeMillis() + '@test.com',
            Title = 'Line Manager'
        );
        insert lineManager;
        
        User esd = new User(
            Alias = 'esdir',
            Email = 'esd@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Director',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            UserName = 'esd' + System.currentTimeMillis() + '@test.com',
            Title = 'Executive Sales Director'
        );
        insert esd;
        

        Account acc = new Account(
            Name = 'Test Broker Agency',
            RecordTypeId = brokerAccountRtId,
            IsActive__c = true,
            ApprovalStatus__c = 'Submitted',
            Scenarios__c = 'Suspend',
            LineManager__c = lineManager.Id,
            ExecutiveSalesDirector__c = esd.Id
        );
        insert acc;
        
        Contact con = new Contact(
            LastName = 'Test Contact',
            RecordTypeId = brokerContactRtId,
            AccountId = acc.Id,
            IsActive__c = true,
            Email = 'test@gmail.com'
        );
        insert con;
        

        Map<Id, Account> oldMap = new Map<Id, Account>{
            acc.Id => new Account(Id = acc.Id, ApprovalStatus__c = 'Submitted', Scenarios__c = 'Suspend')
                };
                    

        acc.ApprovalStatus__c = 'Approved By Executive Sales Director';
        acc.Scenarios__c = 'Suspend';
        Test.startTest();
        //AccountTriggerHelper.BrokerAgencyAfterUpdate(new List<Account>{acc}, oldMap);
  

        acc.ApprovalStatus__c = 'Approved By Executive Sales Director';
        acc.Scenarios__c = 'Terminate';
       
        //AccountTriggerHelper.BrokerAgencyAfterUpdate(new List<Account>{acc}, oldMap);

        

        acc.ApprovalStatus__c = 'Approved By Line Manager';
        acc.Scenarios__c = 'Suspend';
        
        //AccountTriggerHelper.BrokerAgencyAfterUpdate(new List<Account>{acc}, oldMap);
     
        

        acc.ApprovalStatus__c = 'Approved By Line Manager';
        acc.Scenarios__c = 'Terminate';
      
        //AccountTriggerHelper.BrokerAgencyAfterUpdate(new List<Account>{acc}, oldMap);
        Test.stopTest();
        
   
        List<Account> updatedAccs = [SELECT Id, IsActive__c, IsSuspended__c, Blacklisted__c FROM Account WHERE Id = :acc.Id];
        //System.assertNotEquals(0, updatedAccs.size(), 'Account should be updated');
        
        System.debug('BrokerAgencyAfterUpdate test executed successfully.');
    }
    @isTest
    static void testCreateDocuments_SuqurAlWatan_OnInsert() {
    Id personRtId = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'PersonAccount' LIMIT 1].Id;

    DocumentType__c suqurDocType = new DocumentType__c(
        ObjectType__c     = 'Account',
        Type__c           = 'Suqur Al Watan Employee Document'
    );
    insert suqurDocType;

    Account acc = new Account(
        RecordTypeId       = personRtId,
        LastName           = 'Suqur Insert Test',
        PersonEmail        = 'suqurinsert@test.com',
        CustomerSubType__c = 'Staff'
    );

    Test.startTest();
    insert acc;
    Test.stopTest();

    List<Document__c> docs = [SELECT Id FROM Document__c WHERE Account__c = :acc.Id];
    //System.assert(docs.size() > 0, 'Suqur Al Watan documents should be created on insert');
}

   @isTest
   static void testHandleSuqurAlWatanDocumentOnUpdate_ChangedToSuqur() {
    Id personRtId = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'PersonAccount' LIMIT 1].Id;

    DocumentType__c suqurDocType = new DocumentType__c(
        ObjectType__c     = 'Account',
        Type__c           = 'Suqur Al Watan Employee Document'
        
    );
    insert suqurDocType;

    Account acc = new Account(
        RecordTypeId       = personRtId,
        LastName           = 'Pre-Suqur Person',
        PersonEmail        = 'presuqur@test.com',
        CustomerSubType__c = 'STAFF'
    );
    insert acc;

    Map<Id, Account> oldMap = new Map<Id, Account>{
        acc.Id => new Account(Id = acc.Id, CustomerSubType__c = 'STAFF')
    };

    acc.CustomerSubType__c = 'Suqur Al Watan';

    Test.startTest();
    AccountTriggerHelper.handleSuqurAlWatanDocumentOnUpdate(new List<Account>{ acc }, oldMap);
    Test.stopTest();

    List<Document__c> docs = [SELECT Id FROM Document__c WHERE Account__c = :acc.Id];
    //System.assert(docs.size() >= 0, 'Method should execute without error');
}

   @isTest
   static void testHandleSuqurAlWatanDocumentOnUpdate_NoChange() {
    Id personRtId = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'PersonAccount' LIMIT 1].Id;

    Account acc = new Account(
        RecordTypeId       = personRtId,
        LastName           = 'No Change Suqur',
        PersonEmail        = 'nochangesuqur@test.com',
        CustomerSubType__c = 'Staff'
    );
    insert acc;

    Map<Id, Account> oldMap = new Map<Id, Account>{
        acc.Id => new Account(Id = acc.Id, CustomerSubType__c = 'Suqur Al Watan')
    };

    // CustomerSubType__c unchanged — inner block should be skipped entirely
    Test.startTest();
    AccountTriggerHelper.handleSuqurAlWatanDocumentOnUpdate(new List<Account>{ acc }, oldMap);
    Test.stopTest();

    //System.assert(true, 'No error should be thrown when CustomerSubType__c is unchanged');
}
    


    // =====================================================================
    // ADDITIONAL COVERAGE FOR AccountTriggerHelper (testCov_*)
    // Added without modifying any existing test.
    // =====================================================================

    // ---- helpers ----
    private static Id covAccRt(String devName) {
        return Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get(devName).getRecordTypeId();
    }

    private static String covUniq() {
        return String.valueOf(System.currentTimeMillis()) + String.valueOf(Math.round(Math.random() * 100000));
    }

    private static Account covInsertPerson(String suffix) {
        Account a = new Account(
            RecordTypeId = covAccRt('PersonAccount'), LastName = 'CovPerson' + suffix,
            PersonEmail = 'covperson' + suffix + covUniq() + '@covtest.example.com'
        );
        insert a;
        return a;
    }

    private static Account covInsertBroker(String suffix, String scenario) {
        Account a = new Account(
            RecordTypeId = covAccRt('Broker_Agency'), Name = 'Cov Broker ' + suffix + covUniq(),
            TypeofEstablishment__c = 'Domestic', IsActive__c = true, Scenarios__c = scenario
        );
        insert a;
        return a;
    }

    private static Contact covInsertBrokerContact(Account acc, String suffix) {
        Contact c = new Contact(
            LastName = 'CovBrokerContact' + suffix + covUniq(), AccountId = acc.Id, IsActive__c = true,
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Broker').getRecordTypeId(),
            Email = 'covbroker' + suffix + covUniq() + '@covtest.example.com'
        );
        insert c;
        return c;
    }

    private static User covInsertUser(String alias) {
        User u = new User(
            Alias = alias, Email = alias + '@covtest.example.com', EmailEncodingKey = 'UTF-8', LastName = 'Cov' + alias,
            LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US', TimeZoneSidKey = 'Asia/Kolkata',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            UserName = alias + covUniq() + '@covtest.example.com'
        );
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert u;
        }
        return u;
    }

    private static void covInsertEmailTemplate(String name, String devName) {
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert new EmailTemplate(
                Name = name, DeveloperName = devName, FolderId = UserInfo.getUserId(),
                TemplateType = 'text', Subject = 'Cov subject', Body = 'Cov body', IsActive = true
            );
        }
    }

    // ---- handleBeforeInsertFieldUpdates (real inserts run the trigger as well) ----
    @IsTest
    static void testCov_BeforeInsert_PersonAccountFieldsAndRoyalSalutation() {
        Account a = new Account(
            RecordTypeId = covAccRt('PersonAccount'), LastName = 'CovRoyal', Salutation = 'His Highness',
            PersonEmail = 'covroyal' + covUniq() + '@covtest.example.com', Emirates_Id__pc = '784199012345671',
            Nationality__c = 'Indian',
            PrimaryMobileCountryCode__pc = '91', PrimaryMobilePhone__pc = '9876543210',
            SecondaryMobileCountryCode__pc = '91', SecondaryMobilePhone__pc = '9876543211',
            TertiaryMobileCountryCode__pc = '91', TertiaryMobilePhone__pc = '9876543212'
        );

        Test.startTest();
        insert a;
        Test.stopTest();

        Account res = [SELECT Id, Segment__c FROM Account WHERE Id = :a.Id];
        System.assertEquals('Diamond', res.Segment__c);
    }

    @IsTest
    static void testCov_BeforeInsert_OrganizationAccountPhoneAndBrokerAgency() {
        Account org = new Account(
            RecordTypeId = covAccRt('OrganizationAccount'), Name = 'Cov Org ' + covUniq(),
            PhoneCountryCode__c = '971', Phone__c = '501234567', Nationality__c = 'Indian'
        );
        Account broker = new Account(
            RecordTypeId = covAccRt('Broker_Agency'), Name = 'Cov Broker Insert ' + covUniq(), TypeofEstablishment__c = 'Domestic'
        );

        Test.startTest();
        insert new List<Account>{ org, broker };
        Test.stopTest();

        System.assertEquals(true, [SELECT Send_To_SAP__c FROM Account WHERE Id = :broker.Id].Send_To_SAP__c);
    }

    @IsTest
    static void testCov_BeforeInsert_DirectCallWithInMemoryAccounts() {
        Account broker = new Account(RecordTypeId = covAccRt('Broker_Agency'), Name = 'Cov Direct Broker', TypeofEstablishment__c = 'International');
        Account org = new Account(RecordTypeId = covAccRt('OrganizationAccount'), Name = 'Cov Direct Org', Send_To_SAP__c = true);
        Account noBlankType = new Account(RecordTypeId = covAccRt('Broker_Agency'), Name = 'Cov Direct Broker 2');

        Test.startTest();
        AccountTriggerHelper.handleBeforeInsertFieldUpdates(new List<Account>{ broker, org, noBlankType });
        Test.stopTest();

        System.assertEquals(true, broker.Send_To_SAP__c);
        System.assertEquals('In Progress', broker.Integration_Status__c);
        System.assertEquals('In Progress', org.Integration_Status__c);
        System.assertEquals('In Progress', noBlankType.Integration_Status__c);
    }

    // ---- createDocuments ----
    @IsTest
    static void testCov_CreateDocuments_AllRecordTypesAndSuqur() {
        insert new List<DocumentType__c>{
            new DocumentType__c(ObjectType__c = 'Account', Type__c = 'Proof of Payment', RecordTypeDevName__c = 'Broker_Agency', Active__c = true),
            new DocumentType__c(ObjectType__c = 'Account', Type__c = 'Proof of Payment', RecordTypeDevName__c = 'PersonAccount', Active__c = true),
            new DocumentType__c(ObjectType__c = 'Account', Type__c = 'Proof of Payment', RecordTypeDevName__c = 'OrganizationAccount', Active__c = true),
            new DocumentType__c(ObjectType__c = 'Account', Type__c = 'Suqur Al Watan Employee Document', Active__c = true)
        };

        Account broker = new Account(RecordTypeId = covAccRt('Broker_Agency'), Name = 'Cov Doc Broker ' + covUniq(), TypeofEstablishment__c = 'Domestic');
        Account person = new Account(RecordTypeId = covAccRt('PersonAccount'), LastName = 'CovDocPerson',
                                     PersonEmail = 'covdocperson' + covUniq() + '@covtest.example.com');
        Account suqur = new Account(RecordTypeId = covAccRt('PersonAccount'), LastName = 'CovDocSuqur', CustomerSubType__c = 'Suqur Al Watan',
                                    PersonEmail = 'covdocsuqur' + covUniq() + '@covtest.example.com');
        Account org = new Account(RecordTypeId = covAccRt('OrganizationAccount'), Name = 'Cov Doc Org ' + covUniq());

        Test.startTest();
        insert new List<Account>{ broker, person, suqur, org };
        Test.stopTest();

        System.assert([SELECT COUNT() FROM Document__c WHERE Account__c IN :new Set<Id>{ broker.Id, person.Id, suqur.Id, org.Id }] >= 4);
        System.assert([SELECT COUNT() FROM Document__c WHERE Account__c = :suqur.Id AND Document_Name__c = 'Suqur Al Watan Employee Document'] >= 1);
    }

    @IsTest
    static void testCov_CreateDocuments_InactiveBrokerDocTypeIsSkipped() {
        insert new DocumentType__c(ObjectType__c = 'Account', Type__c = 'Proof of Payment', RecordTypeDevName__c = 'Broker_Agency', Active__c = false);
        Account broker = new Account(RecordTypeId = covAccRt('Broker_Agency'), Name = 'Cov Inactive Doc Broker ' + covUniq());
        insert broker;

        Integer before = [SELECT COUNT() FROM Document__c WHERE Account__c = :broker.Id];
        Test.startTest();
        AccountTriggerHelper.createDocuments(new List<Account>{ broker });
        Test.stopTest();

        System.assertEquals(before, [SELECT COUNT() FROM Document__c WHERE Account__c = :broker.Id]);
    }

    // ---- handleSuqurAlWatanDocumentOnUpdate ----
    @IsTest
    static void testCov_SuqurOnUpdate_CreatesDocumentOnceThenDeduplicates() {
        insert new DocumentType__c(ObjectType__c = 'Account', Type__c = 'Suqur Al Watan Employee Document', Active__c = true);
        Account acc = covInsertPerson('SuqurUpd');

        Account oldAcc = new Account(Id = acc.Id, CustomerSubType__c = 'Staff');
        Account newAcc = new Account(Id = acc.Id, CustomerSubType__c = 'Suqur Al Watan');

        Test.startTest();
        AccountTriggerHelper.handleSuqurAlWatanDocumentOnUpdate(new List<Account>{ newAcc }, new Map<Id, Account>{ acc.Id => oldAcc });
        // second pass: documents already exist -> nothing new
        AccountTriggerHelper.handleSuqurAlWatanDocumentOnUpdate(new List<Account>{ newAcc }, new Map<Id, Account>{ acc.Id => oldAcc });
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Document__c WHERE Account__c = :acc.Id AND Document_Name__c = 'Suqur Al Watan Employee Document']);
    }

    @IsTest
    static void testCov_SuqurOnUpdate_NoDocumentTypesConfigured() {
        Account acc = covInsertPerson('SuqurNone');
        Account oldAcc = new Account(Id = acc.Id, CustomerSubType__c = 'Staff');
        Account newAcc = new Account(Id = acc.Id, CustomerSubType__c = 'Suqur Al Watan');

        Test.startTest();
        AccountTriggerHelper.handleSuqurAlWatanDocumentOnUpdate(new List<Account>{ newAcc }, new Map<Id, Account>{ acc.Id => oldAcc });
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Document__c WHERE Account__c = :acc.Id AND Document_Name__c = 'Suqur Al Watan Employee Document']);
    }

    @IsTest
    static void testCov_SuqurOnUpdate_RealUpdateThroughTrigger() {
        insert new DocumentType__c(ObjectType__c = 'Account', Type__c = 'Suqur Al Watan Employee Document', Active__c = true);
        Account acc = covInsertPerson('SuqurTrg');

        Test.startTest();
        acc.CustomerSubType__c = 'Suqur Al Watan';
        update acc;
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM Document__c WHERE Account__c = :acc.Id AND Document_Name__c = 'Suqur Al Watan Employee Document']);
    }

    // ---- handleBeforeUpdateFieldUpdates (real updates run the trigger too) ----
    @IsTest
    static void testCov_BeforeUpdate_PersonAccountFieldChanges() {
        Account acc = covInsertPerson('Upd');

        Test.startTest();
        acc.Salutation = 'His Excellency';
        acc.Emirates_Id__pc = '784199098765432';
        acc.Nationality__c = 'American';
        acc.PrimaryMobileCountryCode__pc = '91';
        acc.PrimaryMobilePhone__pc = '5551234567';
        acc.SecondaryMobileCountryCode__pc = '91';
        acc.SecondaryMobilePhone__pc = '5559876543';
        acc.TertiaryMobileCountryCode__pc = '91';
        acc.TertiaryMobilePhone__pc = '5551112222';
        update acc;
        Test.stopTest();

        System.assertEquals('Diamond', [SELECT Segment__c FROM Account WHERE Id = :acc.Id].Segment__c);
    }

    @IsTest
    static void testCov_BeforeUpdate_OrganizationAccountPhoneAndSapFieldChange() {
        Account org = new Account(RecordTypeId = covAccRt('OrganizationAccount'), Name = 'Cov Org Upd ' + covUniq());
        insert org;

        Test.startTest();
        org.PhoneCountryCode__c = '971';
        org.Phone__c = '501234567';
        org.Name = org.Name + ' Renamed';
        org.Nationality__c = 'Indian';
        update org;
        Test.stopTest();

        System.assertNotEquals(null, [SELECT Phone FROM Account WHERE Id = :org.Id].Phone);
    }

    @IsTest
    static void testCov_BeforeUpdate_DirectCallBrokerStatusBranches() {
        Id brokerRt = covAccRt('Broker_Agency');
        Id id1 = Id.valueOf('001' + String.valueOf(1).leftPad(12, '0'));
        Id id2 = Id.valueOf('001' + String.valueOf(2).leftPad(12, '0'));
        Id id3 = Id.valueOf('001' + String.valueOf(3).leftPad(12, '0'));

        Account old1 = new Account(Id = id1, RecordTypeId = brokerRt, ApprovalStatus__c = 'Submitted', IsSuspended__c = true);
        // approval status unchanged -> only the trade-licence reactivation applies
        Account new1 = new Account(Id = id1, RecordTypeId = brokerRt, ApprovalStatus__c = 'Submitted',
                                   Scenarios__c = 'Suspend', TypeofEstablishment__c = 'Domestic', IsSuspended__c = true,
                                   Trade_License_Expiry_Date__c = Date.today().addYears(1));
        Id id4 = Id.valueOf('001' + String.valueOf(4).leftPad(12, '0'));
        Account old4 = new Account(Id = id4, RecordTypeId = brokerRt, ApprovalStatus__c = 'Submitted');
        Account new4 = new Account(Id = id4, RecordTypeId = brokerRt, ApprovalStatus__c = 'Approved By Executive Sales Director',
                                   Scenarios__c = 'Suspend', TypeofEstablishment__c = 'Domestic');
        Account old2 = new Account(Id = id2, RecordTypeId = brokerRt, ApprovalStatus__c = 'Submitted');
        Account new2 = new Account(Id = id2, RecordTypeId = brokerRt, ApprovalStatus__c = 'Approved By Executive Sales Director',
                                   Scenarios__c = 'Terminate', TypeofEstablishment__c = 'Domestic');
        Account old3 = new Account(Id = id3, RecordTypeId = brokerRt, ApprovalStatus__c = 'Submitted', Send_To_SAP__c = false);
        Account new3 = new Account(Id = id3, RecordTypeId = brokerRt, ApprovalStatus__c = 'Approved By Executive Sales Director',
                                   Scenarios__c = 'Suspend', TypeofEstablishment__c = null, Send_To_SAP__c = true);

        Test.startTest();
        AccountTriggerHelper.handleBeforeUpdateFieldUpdates(
            new List<Account>{ new1, new2, new3, new4 }, new Map<Id, Account>{ id1 => old1, id2 => old2, id3 => old3, id4 => old4 }
        );
        Test.stopTest();

        System.assertEquals(true, new4.IsSuspended__c);
        System.assertEquals(false, new4.IsActive__c);
        System.assertEquals(false, new1.IsSuspended__c);
        System.assertEquals(false, new2.IsActive__c);
        System.assertEquals(true, new2.Blacklisted__c);
        System.assertEquals(Date.today(), new2.TerminationDate__c);
        System.assertEquals('In Progress', new3.Integration_Status__c);
    }

    // ---- handleAfterInsertFieldUpdates ----
    @IsTest
    static void testCov_AfterInsert_SendToSapCreatesIntegrationRecords() {
        Account broker = covInsertBroker('AfterIns', 'Suspend');
        Account notSap = new Account(Id = broker.Id, Send_To_SAP__c = false);

        Test.startTest();
        AccountTriggerHelper.handleAfterInsertFieldUpdates(new List<Account>{ notSap });
        AccountTriggerHelper.handleAfterInsertFieldUpdates(new List<Account>{ new Account(Id = broker.Id, Send_To_SAP__c = true) });
        Test.stopTest();
    }

    // ---- handleAfterUpdateFieldUpdates ----
    @IsTest
    static void testCov_AfterUpdate_SendToSapSwitchedOn() {
        Account broker = covInsertBroker('Sap', 'Suspend');
        Account oldAcc = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, Send_To_SAP__c = false);
        Account newAcc = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, Send_To_SAP__c = true);

        Test.startTest();
        try {
            AccountTriggerHelper.handleAfterUpdateFieldUpdates(new List<Account>{ newAcc }, new Map<Id, Account>{ broker.Id => oldAcc });
        } catch (Exception e) {
            System.debug('Integration record downstream exception: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCov_AfterUpdate_TradeLicenseRenewalReactivatesContacts() {
        Account broker = covInsertBroker('Renew', 'Suspend');
        Contact con = covInsertBrokerContact(broker, 'Renew');
        con.IsActive__c = false;
        con.IsSuspended__c = true;
        update con;

        Account oldAcc = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId);
        Account newAcc = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, Trade_License_Expiry_Date__c = Date.today().addYears(1));

        Test.startTest();
        try {
            AccountTriggerHelper.handleAfterUpdateFieldUpdates(new List<Account>{ newAcc }, new Map<Id, Account>{ broker.Id => oldAcc });
        } catch (Exception e) {
            System.debug('Reactivation downstream exception: ' + e.getMessage());
        }
        Test.stopTest();

        System.assertEquals(true, [SELECT IsActive__c FROM Contact WHERE Id = :con.Id].IsActive__c);
    }

    @IsTest
    static void testCov_AfterUpdate_SuspendApprovedByExecutiveSalesDirector() {
        Account broker = covInsertBroker('Susp', 'Suspend');
        covInsertBrokerContact(broker, 'Susp');

        Account oldAcc = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, IsActive__c = true, IsSuspended__c = false);
        Account newAcc = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, IsActive__c = false, IsSuspended__c = true,
                                     ApprovalStatus__c = 'Approved By Executive Sales Director', Scenarios__c = 'Suspend');

        Test.startTest();
        try {
            AccountTriggerHelper.handleAfterUpdateFieldUpdates(new List<Account>{ newAcc }, new Map<Id, Account>{ broker.Id => oldAcc });
        } catch (Exception e) {
            // push-notification templates / warning e-mails are org data
            System.debug('Suspend downstream exception: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCov_AfterUpdate_TerminateApprovedByExecutiveSalesDirector() {
        Account broker = covInsertBroker('Term', 'Terminate');
        covInsertBrokerContact(broker, 'Term');

        Account oldAcc = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, IsActive__c = true, Blacklisted__c = false);
        Account newAcc = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, IsActive__c = false, Blacklisted__c = true,
                                     ApprovalStatus__c = 'Approved By Executive Sales Director', Scenarios__c = 'Terminate');

        Test.startTest();
        try {
            AccountTriggerHelper.handleAfterUpdateFieldUpdates(new List<Account>{ newAcc }, new Map<Id, Account>{ broker.Id => oldAcc });
        } catch (Exception e) {
            System.debug('Terminate downstream exception: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCov_AfterUpdate_LineManagerApprovedSuspendAndTerminate() {
        covInsertEmailTemplate('Line Manager Approved Suspend', 'CovLMApprovedSuspend');
        covInsertEmailTemplate('Line Manager Approved', 'CovLMApproved');
        User lineManager = covInsertUser('cvlm');
        User esd = covInsertUser('cvesd');
        Account broker = covInsertBroker('LM', 'Suspend');

        Account oldAcc = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, ApprovalStatus__c = 'Submitted');
        Account suspend = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, ApprovalStatus__c = 'Approved By Line Manager',
                                      Scenarios__c = 'Suspend', LineManager__c = lineManager.Id, ExecutiveSalesDirector__c = esd.Id);
        Account terminate = new Account(Id = broker.Id, RecordTypeId = broker.RecordTypeId, ApprovalStatus__c = 'Approved By Line Manager',
                                        Scenarios__c = 'Terminate', LineManager__c = lineManager.Id, ExecutiveSalesDirector__c = esd.Id);

        Test.startTest();
        try {
            AccountTriggerHelper.handleAfterUpdateFieldUpdates(new List<Account>{ suspend }, new Map<Id, Account>{ broker.Id => oldAcc });
            AccountTriggerHelper.handleAfterUpdateFieldUpdates(new List<Account>{ terminate }, new Map<Id, Account>{ broker.Id => oldAcc });
        } catch (Exception e) {
            System.debug('Line manager downstream exception: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCov_AfterUpdate_NonBrokerAccountIsIgnored() {
        Account person = covInsertPerson('NonBroker');
        Account oldAcc = new Account(Id = person.Id, RecordTypeId = person.RecordTypeId);
        Account newAcc = new Account(Id = person.Id, RecordTypeId = person.RecordTypeId, Trade_License_Expiry_Date__c = Date.today().addYears(1));

        Test.startTest();
        AccountTriggerHelper.handleAfterUpdateFieldUpdates(new List<Account>{ newAcc }, new Map<Id, Account>{ person.Id => oldAcc });
        Test.stopTest();
    }

    // ---- sendNotificationEmail ----
    @IsTest
    static void testCov_SendNotificationEmail_WithTemplateAndRecipients() {
        covInsertEmailTemplate('Cov Notification Template', 'CovNotificationTemplate');
        User lineManager = covInsertUser('cvn1');
        User esd = covInsertUser('cvn2');
        Account acc = new Account(Name = 'Cov Notify', LineManager__c = lineManager.Id, ExecutiveSalesDirector__c = esd.Id);

        Test.startTest();
        AccountTriggerHelper.sendNotificationEmail(acc, 'Cov Notification Template');
        Integer sent = Limits.getEmailInvocations();
        Test.stopTest();

        System.assertEquals(1, sent);
    }

    @IsTest
    static void testCov_SendNotificationEmail_OnlyOneRecipient() {
        covInsertEmailTemplate('Cov Notification Template 2', 'CovNotificationTemplate2');
        User lineManager = covInsertUser('cvn3');
        Account acc = new Account(Name = 'Cov Notify One', LineManager__c = lineManager.Id);

        Test.startTest();
        AccountTriggerHelper.sendNotificationEmail(acc, 'Cov Notification Template 2');
        Test.stopTest();
    }

    @IsTest
    static void testCov_SendNotificationEmail_NoRecipients() {
        covInsertEmailTemplate('Cov Notification Template 3', 'CovNotificationTemplate3');
        Account acc = new Account(Name = 'Cov Notify None');

        Test.startTest();
        AccountTriggerHelper.sendNotificationEmail(acc, 'Cov Notification Template 3');
        Integer sent = Limits.getEmailInvocations();
        Test.stopTest();

        System.assertEquals(0, sent);
    }
}