/*****************************************************************************************************
* Description : Test class for BrokerApplicationTriggerHelper
* Version       Author      Date             Comment
* 1.1           Swapnil     16DEC2026        Added tests for the approval email logic.
*****************************************************************************************************/
@isTest
public class BrokerApplicationTriggerHelperTest {

    @testSetup
    static void setupTestData() {
        // Create DocumentType__c records with ObjectType__c = 'Broker Application'
        List<DocumentType__c> docTypes = new List<DocumentType__c>();
            docTypes.add(new DocumentType__c(
                //Name = 'DocType ' + i,
                ObjectType__c = 'Broker Application',
                Type__c = 'Broker Agreement',
                Active__c = true,
                IsDocgen__c = true,
                TypeOfEstablishment__c = 'Domestic'
            ));
        
        insert docTypes;
    }

    @isTest
    static void testCreateDocuments() {
        // Create Account with RecordType Broker_Agency and Same TL No.
        RecordType brokerAgencyRT = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Account'
            AND DeveloperName = 'Broker_Agency'
            LIMIT 1
        ];
        Account acc = new Account(
            Name = 'Test Account',
            RecordTypeId = brokerAgencyRT.Id,
            Trade_License_No__c = 'TLN12345678',
            BillingCountry = 'United Arab Emirates',
            BillingState = 'Dubai'

        );
        insert acc;

        
        // Create a BrokerApplication__c record
        List<BrokerApplication__c> brokerAppList = new List<BrokerApplication__c>{
            
            new BrokerApplication__c(
                Name = 'Test Broker App',
                TypeofEstablishment__c = 'Domestic',
                Emirate__c = 'Dubai',
                TradeLicenseNumber__c = 'TLN12345678',
                approvalStatus__c = 'Approved'
            ),
             new BrokerApplication__c(
                Name = 'Test Broker App',
                TypeofEstablishment__c = 'International',
                Emirate__c = 'Dubai',
                TradeLicenseNumber__c = 'TLN1234567',
                approvalStatus__c = 'Approved'
            ),
                
                // Create a BrokerApplication__c record with different TL
                new BrokerApplication__c(
                    Name = 'Test Broker App',
                    TypeofEstablishment__c = 'Domestic',
                    Emirate__c = 'Dubai',
                    TradeLicenseNumber__c = 'TLN123456789',
                    approvalStatus__c = 'Approved'
                )
                };
                    
          insert brokerAppList;


        BrokerApplicant__c applicant = new BrokerApplicant__c(
            BrokerApplication__c = brokerAppList[0].Id,
            Title__c = 'Mr.',
            FirstName__c = 'Test',
            LastName__c = 'Contact',
            BrokerContactRole__c = 'CEO',
            Email__c = 'test@bloomholding.com',
            typeOfEstablishment__c = 'Domestic'
        );
        insert applicant;

        // Call the method under test
        Test.startTest();
        BrokerApplicationTriggerHelper.createDocuments(brokerAppList);
        BrokerApplicationTriggerHelper.checkExistingAndCreateAccount(brokerAppList);
        Test.stopTest();

        // Assert that Document__c records were created correctly
        List<Document__c> docs = [SELECT Id, BrokerApplication__c, DocumentType__c, Document_Name__c FROM Document__c WHERE BrokerApplication__c IN :brokerAppList];
        System.assertEquals(4, docs.size(), 'Expected related Document__c records to be created');

        // Optional: Check Document Names
        for (Document__c doc : docs) {
            System.assertNotEquals(null, doc.Document_Name__c, 'Document name should not be null');
        }
    }
        @isTest
    static void testCopyDocuments() {
        // Create Broker Application
        BrokerApplication__c brokerApp = new BrokerApplication__c(Name = 'Test App');
        insert brokerApp;
        
        // Create Account with RecordType Broker_Agency
        RecordType brokerAgencyRT = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Account'
            AND DeveloperName = 'Broker_Agency'
            LIMIT 1
        ];
        Account acc = new Account(
            Name = 'Test Account',
            RecordTypeId = brokerAgencyRT.Id,
            Broker_Application__c = brokerApp.Id
        );
        insert acc;
        
        // Create a real ContentVersion for Broker Application's document
        ContentVersion cv = new ContentVersion(
            Title = 'Trade License',
            PathOnClient = 'trade_license.pdf',
            VersionData = Blob.valueOf('Sample PDF content')
        );
        insert cv;
        
        // Query back to get the ContentDocumentId and Id
        cv = [
            SELECT Id, ContentDocumentId, Title, VersionData
            FROM ContentVersion
            WHERE Id = :cv.Id
            LIMIT 1
        ];
        
        // Create Document__c for BrokerApplication (will be matched by name)
        Document__c brokerDoc = new Document__c(
            BrokerApplication__c = brokerApp.Id,
            Document_Name__c = 'Trade License',
            FileName__c = 'Trade License.pdf',
            FileSizeMB__c = String.valueOf(0.01),
            FileType__c = 'pdf',
            ContentDocumentId__c = cv.ContentDocumentId,
            Content_Version_Id__c = cv.Id
        );
        insert brokerDoc;
        
        // Create Document__c for Account with the same Document_Name__c so key matches
        Document__c accDoc = new Document__c(
            Account__c = acc.Id,
            Document_Name__c = 'Trade License'
        );
        insert accDoc;
        
        // Re-query account to ensure Broker_Application__c is populated
        acc = [
            SELECT Id, Broker_Application__c
            FROM Account
            WHERE Id = :acc.Id
            LIMIT 1
        ];
        
        // Call the method
        Test.startTest();
        BrokerApplicationTriggerHelper.copyDocuments(new List<Account>{ acc });
        BrokerApplicationTriggerHelper.createBrokerContacts(new List<Account>{ acc });
        Test.stopTest();
        
        // Verify Account's Document__c got updated from Broker Application doc
        Document__c updatedAccDoc = [
            SELECT Id, FileName__c, FileSizeMB__c, FileType__c,
            ContentDocumentId__c, Content_Version_Id__c
            FROM Document__c
            WHERE Id = :accDoc.Id
            LIMIT 1
        ];
        
        //System.assertEquals('Trade License.pdf', updatedAccDoc.FileName__c, 'FileName__c should match broker doc');
        //System.assertEquals(brokerDoc.ContentDocumentId__c, updatedAccDoc.ContentDocumentId__c, 'ContentDocumentId__c should match');
        //System.assertNotEquals(null, updatedAccDoc.Content_Version_Id__c, 'Content_Version_Id__c should not be null');
    }
    
     @IsTest
    static void testApplicantCopyDocuments() {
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
        BrokerApplicationTriggerHelper.copyDocumentsFromApplicantOrCase(new List<Contact>{contact});
        Test.stopTest();
        
        // Step 7: Verify the Contact's document was updated
        Document__c updatedDoc = [
            SELECT Id, ContentDocumentId__c, Content_Version_Id__c, FileName__c, FileType__c
            FROM Document__c
            WHERE Id = :contactDoc.Id
        ];
        
    }

    private static final String TYPE_DOMESTIC = 'Domestic';
    private static final String TYPE_INTERNATIONAL = 'International';
    private static final String APPROVED = 'Approved';
    private static final String EMIRATE_DUBAI = 'Dubai';
    private static final String COUNTRY_UAE = 'United Arab Emirates';
    private static final String ROLE_CEO = 'CEO';
    private static final String EXISTING_EMAIL = 'existing.contact@bloomtest.invalid';
    private static final String EXISTING_EMIRATES_ID = '784-1990-1234567-1';
    private static final String NEW_APPLICANT_EMAIL = 'new.applicant@bloomtest.invalid';
    private static final String DOC_NAME_TRADE_LICENSE = 'Trade License';
    private static final String EMIRATE_ABU_DHABI = 'Abu Dhabi';
    private static final String AGENCY_EMAIL = 'agency@bloomtest.invalid';

    /**
     * @description Checks that updateExistingAccounts updates an approved application's Account, updates the Contacts matched by email
     *              and by Emirates ID, creates a Contact for the unmatched applicant, and skips an application that is not approved.
     */
    @IsTest
    static void testUpdateExistingAccountsAndContacts() {
        Account existingAccount = new Account(Name = 'Existing Agency', RecordTypeId = getAccountRecordTypeId());
        insert existingAccount;

        Id contactRecordTypeId = Utility.getRecordTypeIdByDevName(Contact.SObjectType, 'Broker');
        Contact contactByEmail = new Contact(LastName = 'Email Match', AccountId = existingAccount.Id, Email = EXISTING_EMAIL,
                                             IsActive__c = true, RecordTypeId = contactRecordTypeId);
        Contact contactByEmiratesId = new Contact(LastName = 'Emirates Match', AccountId = existingAccount.Id, Emirates_Id__c = EXISTING_EMIRATES_ID,
                                                  IsActive__c = true, RecordTypeId = contactRecordTypeId);
        // Triggers are off for these setup Contacts: ContactTrigger creates an Azure user, which needs an email the Emirates ID Contact does not have.
        TriggerDispatcher.disableAllTriggers();
        insert new List<Contact>{ contactByEmail, contactByEmiratesId };
        TriggerDispatcher.enableAllTriggers();

        BrokerApplication__c approvedApp = new BrokerApplication__c(Name = 'Approved App', CompanyName__c = 'Updated Agency',
                                                                    TypeofEstablishment__c = TYPE_DOMESTIC, Emirate__c = EMIRATE_DUBAI,
                                                                    Country__c = COUNTRY_UAE, approvalStatus__c = APPROVED);
        BrokerApplication__c internationalApp = new BrokerApplication__c(Name = 'International App', TypeofEstablishment__c = TYPE_INTERNATIONAL,
                                                                         approvalStatus__c = APPROVED);
        BrokerApplication__c pendingApp = new BrokerApplication__c(Name = 'Pending App', TypeofEstablishment__c = TYPE_DOMESTIC);
        insert new List<BrokerApplication__c>{ approvedApp, internationalApp, pendingApp };

        insert new List<BrokerApplicant__c>{
            new BrokerApplicant__c(BrokerApplication__c = approvedApp.Id, FirstName__c = 'Updated', LastName__c = 'ByEmail',
                                   Email__c = EXISTING_EMAIL, BrokerContactRole__c = ROLE_CEO, TypeofEstablishment__c = TYPE_DOMESTIC),
            new BrokerApplicant__c(BrokerApplication__c = approvedApp.Id, FirstName__c = 'Updated', LastName__c = 'ByEmiratesId',
                                   NationalID__c = EXISTING_EMIRATES_ID, BrokerContactRole__c = ROLE_CEO, TypeofEstablishment__c = TYPE_DOMESTIC),
            new BrokerApplicant__c(BrokerApplication__c = approvedApp.Id, FirstName__c = 'New', LastName__c = 'Applicant',
                                   Email__c = NEW_APPLICANT_EMAIL, BrokerContactRole__c = ROLE_CEO, TypeofEstablishment__c = TYPE_DOMESTIC)
        };

        Account internationalAccount = new Account(Name = 'International Agency', RecordTypeId = getAccountRecordTypeId());
        Account pendingAccount = new Account(Name = 'Pending Agency', RecordTypeId = getAccountRecordTypeId());
        insert new List<Account>{ internationalAccount, pendingAccount };

        Map<BrokerApplication__c, Account> appToAccountMap = new Map<BrokerApplication__c, Account>{
            approvedApp => existingAccount,
            internationalApp => internationalAccount,
            pendingApp => pendingAccount
        };

        Test.startTest();
        BrokerApplicationTriggerHelper.updateExistingAccounts(appToAccountMap);
        Test.stopTest();

        Account updatedAccount = [SELECT CompanyName__c, Broker_Application__c, IsActive__c FROM Account WHERE Id = :existingAccount.Id];
        System.assertEquals('Updated Agency', updatedAccount.CompanyName__c, 'The Account should get the application company name.');
        System.assertEquals(approvedApp.Id, updatedAccount.Broker_Application__c, 'The Account should be linked to the application.');

        Account skippedAccount = [SELECT Broker_Application__c FROM Account WHERE Id = :pendingAccount.Id];
        System.assertEquals(null, skippedAccount.Broker_Application__c, 'An application that is not approved should be skipped.');

        Contact updatedByEmail = [SELECT LastName FROM Contact WHERE Id = :contactByEmail.Id];
        Contact updatedByEmiratesId = [SELECT LastName FROM Contact WHERE Id = :contactByEmiratesId.Id];
        System.assertEquals('ByEmail', updatedByEmail.LastName, 'The Contact matched by email should be updated.');
        System.assertEquals('ByEmiratesId', updatedByEmiratesId.LastName, 'The Contact matched by Emirates ID should be updated.');
        System.assertEquals(1, [SELECT COUNT() FROM Contact WHERE Email = :NEW_APPLICANT_EMAIL AND AccountId = :existingAccount.Id],
                            'A Contact should be created for the unmatched applicant.');
    }

    /**
     * @description Checks that createBankAccount creates a Bank Account for every application and a Broker Account for each approved
     *              Domestic and International application, with the applicant created as a Contact.
     */
    @IsTest
    static void testCreateBankAccountAndBrokerAccount() {
        BrokerApplication__c domesticApp = new BrokerApplication__c(Name = 'Domestic Agency', TypeofEstablishment__c = TYPE_DOMESTIC,
                                                                    Emirate__c = EMIRATE_DUBAI, TradeLicenseNumber__c = 'TLN-NEW-001',
                                                                    approvalStatus__c = APPROVED);
        BrokerApplication__c internationalApp = new BrokerApplication__c(Name = 'International Agency', TypeofEstablishment__c = TYPE_INTERNATIONAL,
                                                                         CommercialLicenseNumber__c = 'CLN-NEW-001', approvalStatus__c = APPROVED);
        List<BrokerApplication__c> apps = new List<BrokerApplication__c>{ domesticApp, internationalApp };
        insert apps;
        insert new BrokerApplicant__c(BrokerApplication__c = domesticApp.Id, FirstName__c = 'Agency', LastName__c = 'Owner',
                                      Email__c = NEW_APPLICANT_EMAIL, BrokerContactRole__c = ROLE_CEO, TypeofEstablishment__c = TYPE_DOMESTIC);
        Set<Id> appIds = new Map<Id, BrokerApplication__c>(apps).keySet();
        Map<Id, Id> appToBankAccountMap;

        Test.startTest();
        appToBankAccountMap = BrokerApplicationTriggerHelper.createBankAccount(apps);
        Test.stopTest();

        System.assertEquals(2, appToBankAccountMap.size(), 'A Bank Account should be created for each application.');
        System.assert([SELECT COUNT() FROM Account WHERE Broker_Application__c IN :appIds] >= 2,
                      'A Broker Account should be created for each approved application.');
        System.assert([SELECT COUNT() FROM Contact WHERE Email = :NEW_APPLICANT_EMAIL] >= 1,
                      'The applicant should be created as a Contact.');
    }

    /**
     * @description Checks that checkExistingAndCreateAccount updates the Account matched by commercial license for an International application.
     */
    @IsTest
    static void testCheckExistingAccountByCommercialLicense() {
        Account existingAccount = new Account(Name = 'International Existing', RecordTypeId = getAccountRecordTypeId(),
                                              CommercialLicenseNumber__c = 'CLN-EXISTING-001');
        insert existingAccount;
        BrokerApplication__c internationalApp = new BrokerApplication__c(Name = 'International Existing App', CompanyName__c = 'Matched Agency',
                                                                         TypeofEstablishment__c = TYPE_INTERNATIONAL,
                                                                         CommercialLicenseNumber__c = 'CLN-EXISTING-001',
                                                                         approvalStatus__c = APPROVED);
        insert internationalApp;

        Test.startTest();
        BrokerApplicationTriggerHelper.checkExistingAndCreateAccount(new List<BrokerApplication__c>{ internationalApp });
        Test.stopTest();

        Account updatedAccount = [SELECT CompanyName__c FROM Account WHERE Id = :existingAccount.Id];
        System.assertEquals('Matched Agency', updatedAccount.CompanyName__c, 'The Account matched by commercial license should be updated.');
    }

    /**
     * @description Checks that copyFilesFromBrokerAppToAccount links the application's files to the Account.
     */
    @IsTest
    static void testCopyFilesFromBrokerAppToAccount() {
        BrokerApplication__c brokerApp = new BrokerApplication__c(Name = 'Files App');
        insert brokerApp;
        Account acc = new Account(Name = 'Files Account', RecordTypeId = getAccountRecordTypeId(), Broker_Application__c = brokerApp.Id);
        insert acc;
        ContentVersion cv = new ContentVersion(Title = DOC_NAME_TRADE_LICENSE, PathOnClient = 'trade_license.pdf',
                                               VersionData = Blob.valueOf('Sample file'), FirstPublishLocationId = brokerApp.Id);
        insert cv;
        Id contentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;

        Test.startTest();
        BrokerApplicationTriggerHelper.copyFilesFromBrokerAppToAccount(new List<Account>{ acc });
        Test.stopTest();

        System.assertEquals(1, [SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId = :acc.Id AND ContentDocumentId = :contentDocumentId],
                            'The application file should be linked to the Account.');
    }

    /**
     * @description Checks that copyDocumentsFromApplicantOrCase copies a Case document's file to the Contact document with the same name.
     */
    @IsTest
    static void testCopyDocumentsFromCase() {
        Case caseRecord = new Case(Subject = 'Broker Contact Update', Case_Sub_Status__c = null);
        TriggerDispatcher.disableAllTriggers();
        insert caseRecord;
        TriggerDispatcher.enableAllTriggers();

        ContentVersion cv = new ContentVersion(Title = DOC_NAME_TRADE_LICENSE, PathOnClient = 'trade_license.pdf', VersionData = Blob.valueOf('Case file'));
        insert cv;
        cv = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
        insert new Document__c(Case__c = caseRecord.Id, Document_Name__c = DOC_NAME_TRADE_LICENSE, FileName__c = 'trade_license.pdf',
                               ContentDocumentId__c = cv.ContentDocumentId, Content_Version_Id__c = cv.Id);

        Contact con = new Contact(LastName = 'Case Contact', CaseId__c = caseRecord.Id);
        insert con;
        Document__c contactDoc = new Document__c(Contact__c = con.Id, Document_Name__c = DOC_NAME_TRADE_LICENSE);
        insert contactDoc;

        Test.startTest();
        BrokerApplicationTriggerHelper.copyDocumentsFromApplicantOrCase(new List<Contact>{ con });
        Test.stopTest();

        Document__c updatedDoc = [SELECT FileName__c FROM Document__c WHERE Id = :contactDoc.Id];
        System.assertEquals('trade_license.pdf', updatedDoc.FileName__c, 'The Case document details should be copied to the Contact document.');
    }

    /**
     * @description Checks that the copy and contact methods return without changes when no record is linked to an application, applicant or Case.
     */
    @IsTest
    static void testMethodsWithoutLinkedRecords() {
        Account acc = new Account(Name = 'Unlinked Account', RecordTypeId = getAccountRecordTypeId());
        insert acc;
        Contact con = new Contact(LastName = 'Unlinked Contact');
        insert con;
        Integer contactCountBefore = [SELECT COUNT() FROM Contact];
        Boolean isError = false;

        Test.startTest();
        try {
            BrokerApplicationTriggerHelper.copyDocuments(new List<Account>{ acc });
            BrokerApplicationTriggerHelper.copyFilesFromBrokerAppToAccount(new List<Account>{ acc });
            BrokerApplicationTriggerHelper.createContactsFromApplicants(new List<Account>{ acc });
            BrokerApplicationTriggerHelper.copyDocumentsFromApplicantOrCase(new List<Contact>{ con });
        } catch (Exception ex) {
            isError = true;
        }
        Test.stopTest();

        System.assertEquals(false, isError, 'Records without links should be ignored.');
        System.assertEquals(contactCountBefore, [SELECT COUNT() FROM Contact], 'No Contact should be created.');
    }

    /**
     * @description Checks which approval template each type of broker gets.
     */
    @IsTest
    static void testApprovalTemplateSelection() {
        Test.startTest();
        String dubaiTemplate = BrokerApplicationTriggerHelper.getApprovalTemplateName(getApplication(TYPE_DOMESTIC, EMIRATE_DUBAI));
        String abuDhabiTemplate = BrokerApplicationTriggerHelper.getApprovalTemplateName(getApplication(TYPE_DOMESTIC, EMIRATE_ABU_DHABI));
        String internationalTemplate = BrokerApplicationTriggerHelper.getApprovalTemplateName(getApplication(TYPE_INTERNATIONAL, null));
        String noEmirateTemplate = BrokerApplicationTriggerHelper.getApprovalTemplateName(getApplication(TYPE_DOMESTIC, null));
        Map<String, String> otherEmirateTemplates = new Map<String, String>();
        for (String emirate : new List<String>{ 'Sharjah', 'Ajman', 'Fujairah', 'Ras al-Khaimah', 'Umm al-Quwain' }) {
            otherEmirateTemplates.put(emirate, BrokerApplicationTriggerHelper.getApprovalTemplateName(getApplication(TYPE_DOMESTIC, emirate)));
        }
        BrokerApplication__c addressOnlyApp = new BrokerApplication__c(TypeofEstablishment__c = TYPE_DOMESTIC, Emirate__c = EMIRATE_DUBAI);
        String addressOnlyTemplate = BrokerApplicationTriggerHelper.getApprovalTemplateName(addressOnlyApp);
        Test.stopTest();

        Assert.areEqual(3, new Set<String>{ dubaiTemplate, abuDhabiTemplate, internationalTemplate }.size(),
                        'Dubai, Abu Dhabi and International should each have their own template.');
        for (String emirate : otherEmirateTemplates.keySet()) {
            Assert.areEqual(abuDhabiTemplate, otherEmirateTemplates.get(emirate), emirate + ' should use the Abu Dhabi template.');
        }
        Assert.areEqual(dubaiTemplate, addressOnlyTemplate, 'Emirate__c should be used when RegisteredEmirate__c is blank.');
        Assert.isNull(noEmirateTemplate, 'A Domestic application without an emirate should have no template.');
    }

    /**
     * @description Checks that one email per application is built and addressed to the agency.
     */
    @IsTest
    static void testBuildApprovalEmails() {
        List<BrokerApplication__c> apps = new List<BrokerApplication__c>{
            getApplication(TYPE_DOMESTIC, EMIRATE_DUBAI),
            getApplication(TYPE_DOMESTIC, 'Sharjah'),
            getApplication(TYPE_INTERNATIONAL, null)
        };
        insert apps;

        Test.startTest();
        List<Messaging.SingleEmailMessage> emails = BrokerApplicationTriggerHelper.buildApprovalEmails(apps);
        Test.stopTest();

        Assert.areEqual(3, emails.size(), 'An email should be built for each application.');
        for (Messaging.SingleEmailMessage email : emails) {
            Assert.areEqual(new List<String>{ AGENCY_EMAIL }, email.getToAddresses(), 'The email should go to the agency.');
        }
    }

    /**
     * @description Checks that the email job is queued once for valid applications and completes.
     */
    @IsTest
    static void testSendApprovalEmails() {
        List<BrokerApplication__c> apps = new List<BrokerApplication__c>{
            getApplication(TYPE_DOMESTIC, EMIRATE_DUBAI),
            getApplication(TYPE_INTERNATIONAL, null)
        };
        insert apps;

        Test.startTest();
        Integer jobsBefore = Limits.getQueueableJobs();
        BrokerApplicationTriggerHelper.sendApprovalEmails(apps);
        Integer jobsQueued = Limits.getQueueableJobs() - jobsBefore;
        Test.stopTest();

        Assert.areEqual(1, jobsQueued, 'One email job should be queued for all applications.');
        Assert.areEqual(1, [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable' AND Status = 'Completed'],
                        'The email job should complete.');
    }

    /**
     * @description Checks that no email job is queued without an agency email, without an emirate, or for an empty list.
     */
    @IsTest
    static void testSendApprovalEmailsSkipped() {
        BrokerApplication__c noEmailApp = getApplication(TYPE_DOMESTIC, EMIRATE_DUBAI);
        noEmailApp.AgencyEmail__c = null;
        BrokerApplication__c noEmirateApp = getApplication(TYPE_DOMESTIC, null);

        Test.startTest();
        Integer jobsBefore = Limits.getQueueableJobs();
        BrokerApplicationTriggerHelper.sendApprovalEmails(new List<BrokerApplication__c>{ noEmailApp, noEmirateApp });
        BrokerApplicationTriggerHelper.sendApprovalEmails(new List<BrokerApplication__c>());
        BrokerApplicationTriggerHelper.sendApprovalEmails(null);
        Integer jobsQueued = Limits.getQueueableJobs() - jobsBefore;
        Test.stopTest();

        Assert.areEqual(0, jobsQueued, 'No email job should be queued.');
    }

    /**
     * @description Returns an application with an agency email. The record is not inserted.
     * @param establishmentType Domestic or International
     * @param emirate registered emirate, or null
     * @return the BrokerApplication__c record
     */
    private static BrokerApplication__c getApplication(String establishmentType, String emirate) {
        return new BrokerApplication__c(Name = 'Approval Email App', TypeofEstablishment__c = establishmentType,
                                        RegisteredEmirate__c = emirate, AgencyEmail__c = AGENCY_EMAIL);
    }

    /**
     * @description Returns the Broker Agency Account record type Id when the running user can use it, otherwise null.
     * @return the record type Id, or null
     */
    private static Id getAccountRecordTypeId() {
        Schema.RecordTypeInfo recordTypeInfo = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Broker_Agency');
        return (recordTypeInfo != null && recordTypeInfo.isAvailable()) ? recordTypeInfo.getRecordTypeId() : null;
    }
}