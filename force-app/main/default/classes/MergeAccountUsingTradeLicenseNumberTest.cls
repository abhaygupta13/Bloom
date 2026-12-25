@IsTest
public class MergeAccountUsingTradeLicenseNumberTest {

    @testSetup
    static void setupData() {
        Id brokerAgencyRT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Broker_Agency').getRecordTypeId();
        Account acc = new Account(
            Name = 'Test Broker Account',
            RecordTypeId = brokerAgencyRT,
            Trade_License_No__c = 'TL-12345',
            BillingStreet = 'Street 1',
            BillingCity = 'Dubai',
            BillingState = 'Dubai',
            BillingPostalCode = '12345',
            BillingCountry = 'United Arab Emirates'
        );
        insert acc;

        Account acc2 = new Account(
            Name = 'Unmatched Broker Account',
            RecordTypeId = brokerAgencyRT,
            Trade_License_No__c = 'TL-99999',
            BillingStreet = 'Street 2',
            BillingCity = 'Dubai',
            BillingState = 'Dubai',
            BillingPostalCode = '12345',
            BillingCountry = 'United Arab Emirates'
        );
        insert acc2;

        BrokerApplication__c app = new BrokerApplication__c(
            Name = 'Test Broker App',
            TradeLicenseNumber__c = 'TL-12345',
            ApprovalStatus__c = 'Approved',
            City__c = 'Dubai',
            Country__c = 'United Arab Emirates',
            ZipCodePOBoxNumber__c = '12345',
            AddressLine01__c = 'Street 1',
            AddressLine02__c = 'Building A',
            AgreementInitiationdate__c = Date.today(),
            AgreementNumber__c = 'AGR-001',
            CommercialLicenseNumber__c = 'CL-99',
            CommercialLicenseExpiryDate__c = Date.today().addYears(1),
            AgencyEmail__c = 'broker@test.com',
            CompanyName__c = 'Test Broker Company',
            IsVATRegistered__c = 'Yes',
            LicenseType__c = 'Commercial',
            ORNADM__c = 'ORN001',
            CountryCode__c = '971',
            CompanyPhone_Number__c = '99999999',
            RegisteredCity__c = 'Dubai',
            RegisteredCountry__c = 'United Arab Emirates',
            RegisteredState__c = 'Dubai',
            TaxRegistrationNumber__c = '100000000000001',
            TaxRegistrationExpiryDate__c = Date.today().addYears(1),
            TradeLicenseExpiryDate__c = Date.today().addYears(1),
            AgencyType__c = 'LLC',
            TypeofEstablishment__c = 'Domestic',
            VATUndertakingIssueDate__c = Date.today(),
            Account_Number__c = 'ACC123',
            BankNameValue__c = 'Emirates Bank',
            BankBranchAddress__c = 'Dubai Mall Branch',
            BankCountry__c = 'United Arab Emirates',
            BankBranch__c = 'Main Branch',
            CurrencyIsoCode = 'AED',
            IBAN__c = 'AE123456789',
            SwiftCode__c = 'SWFT123'
        );
        insert app;

        BrokerApplicant__c applicant = new BrokerApplicant__c(
            BrokerApplication__c = app.Id,
            FirstName__c = 'John',
            LastName__c = 'Doe',
            MiddleName__c = 'M',
            Email__c = 'john@test.com',
            PhoneNumber__c = '88888888',
            CountryCode__c = '971',
            BrokerContactRole__c = 'Owner',
            IsOwner__c = true,
            IsCEO__c = true,
            IsAdmin__c = true,
            IsAgent__c = true,
            IsPartner__c = true,
            IsSuperAdmin__c = true,
            isFinancialAdmin__c = true,
            IsAuthorizedSignatory__c = true,
            LeadConversionallowed__c = true,
            ShareHoldingPercentage__c = 50,
            PassportNumber__c = 'P123456',
            PassportExpiryDate__c = Date.today().addYears(2),
            NationalID__c = '784123456789012',
            NationalIDExpiryDate__c = Date.today().addYears(2),
            Title__c = 'Mr.',
            Designation__c = 'Manager',
            Country__c = 'United Arab Emirates',
            DateOfBirth__c = Date.newInstance(1990, 1, 1),
            TypeOfEstablishment__c = 'Domestic'
        );
        insert applicant;

        ContentVersion cv = new ContentVersion(
            Title = 'Broker License',
            PathOnClient = 'BrokerLicense.pdf',
            VersionData = Blob.valueOf('Test File Body')
        );
        insert cv;

        ContentVersion insertedCV = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
        ];

        ContentDocumentLink link = new ContentDocumentLink(
            ContentDocumentId = insertedCV.ContentDocumentId,
            LinkedEntityId = app.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert link;

        Document__c brokerDoc = new Document__c(
            BrokerApplication__c = app.Id,
            Document_Name__c = 'Trade License',
            Content_Version_Id__c = insertedCV.Id,
            FileName__c = 'BrokerLicense.pdf',
            FileType__c = 'PDF',
            FileSizeMB__c = '1'
        );
        insert brokerDoc;

        Document__c accountDoc = new Document__c(
            Account__c = acc.Id,
            Document_Name__c = 'Trade License'
        );
        insert accountDoc;
    }

    @IsTest
    static void testFullMergeFlow() {
        Account acc = [
            SELECT Id
            FROM Account
            WHERE Trade_License_No__c = 'TL-12345'
            LIMIT 1
        ];

        Set<Id> accountIds = new Set<Id>{ acc.Id };

        Test.startTest();
        MergeAccountUsingTradeLicenseNumber.updateAccountsFromBrokerApps(accountIds);
        MergeAccountUsingTradeLicenseNumber.createOrUpdateAndMapBankAccount(accountIds);
        MergeAccountUsingTradeLicenseNumber.createContactfromApplicant(accountIds);
        Test.stopTest();
    }

    @IsTest
    static void testEdgeCasesAndNulls() {
        Account acc2 = [
            SELECT Id
            FROM Account
            WHERE Trade_License_No__c = 'TL-99999'
            LIMIT 1
        ];

        Set<Id> unmatchedIds = new Set<Id>{ acc2.Id };

        Test.startTest();
        MergeAccountUsingTradeLicenseNumber.updateAccountsFromBrokerApps(null);
        MergeAccountUsingTradeLicenseNumber.updateAccountsFromBrokerApps(new Set<Id>());
        MergeAccountUsingTradeLicenseNumber.updateAccountsFromBrokerApps(unmatchedIds);

        MergeAccountUsingTradeLicenseNumber.createOrUpdateAndMapBankAccount(new Set<Id>());
        MergeAccountUsingTradeLicenseNumber.createOrUpdateAndMapBankAccount(unmatchedIds);

        MergeAccountUsingTradeLicenseNumber.copyDocumentsBAppToAcc(new Set<Id>());
        MergeAccountUsingTradeLicenseNumber.copyDocumentsBAppToAcc(unmatchedIds);

        MergeAccountUsingTradeLicenseNumber.copyFilesBAppToAcc(new Set<Id>());
        MergeAccountUsingTradeLicenseNumber.copyFilesBAppToAcc(unmatchedIds);

        MergeAccountUsingTradeLicenseNumber.createContactfromApplicant(null);
        MergeAccountUsingTradeLicenseNumber.createContactfromApplicant(new Set<Id>());
        MergeAccountUsingTradeLicenseNumber.createContactfromApplicant(unmatchedIds);
        Test.stopTest();
    }
}