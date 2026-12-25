@isTest
public class BrokerApplicantTriggerHelperTest {
    
    @testSetup
    static void setupTestData() {
        List<DocumentType__c> docTypes = new List<DocumentType__c>();
        docTypes.add(new DocumentType__c(
            ObjectType__c = 'Broker Applicant',
            Type__c = 'Broker Agreement',
            Active__c = true,
            IsDocgen__c = true,
            BrokerContactRole__c = 'Owner',
            TypeofEstablishment__c = 'Domestic'
        ));
        docTypes.add(new DocumentType__c(
            ObjectType__c = 'Broker Applicant',
            Type__c = 'Trade License',
            Active__c = true,
            IsDocgen__c = true,
            BrokerContactRole__c = 'CEO',
            TypeofEstablishment__c = 'Domestic'
        ));
        docTypes.add(new DocumentType__c(
            ObjectType__c = 'Broker Applicant',
            Type__c = 'National ID Back',
            Active__c = true,
            IsDocgen__c = true
        ));
        insert docTypes;
        
        BrokerApplication__c ba = new BrokerApplication__c(Name = 'Test Broker Application Record');
        insert ba;
    }
    
    @isTest
    static void testCreateDocuments() {
        BrokerApplication__c ba = [SELECT Id FROM BrokerApplication__c LIMIT 1];
        
        BrokerApplicant__c applicant = new BrokerApplicant__c(
            BrokerApplication__c = ba.Id,
            Title__c = 'Mr.',
            FirstName__c = 'Test',
            LastName__c = 'Contact',
            BrokerContactRole__c = 'CEO',
            TypeofEstablishment__c = 'Domestic'
        );
        insert applicant;
        update applicant;
        
        Test.startTest();
        BrokerApplicantTriggerHelper.createDocuments(new List<BrokerApplicant__c>{ applicant });
        Test.stopTest();
        
        List<Document__c> docs = [
            SELECT Id, BrokerApplicant__c, DocumentType__c, Document_Name__c
            FROM Document__c
            WHERE BrokerApplicant__c = :applicant.Id
        ];
        
        System.assertEquals(1, docs.size(), 'Expected 1 Document__c records to be created for BrokerApplicant');
    }

    @isTest
    static void testUpdateApplicantRole() {
        BrokerApplication__c ba = [SELECT Id FROM BrokerApplication__c LIMIT 1];
        BrokerApplicant__c applicant = new BrokerApplicant__c(
            BrokerApplication__c = ba.Id,
            Title__c = 'Mr.',
            FirstName__c = 'Test',
            LastName__c = 'RoleUpdate',
            BrokerContactRole__c = 'CEO',
            TypeofEstablishment__c = 'Domestic'
        );
        insert applicant;
        
        Test.startTest();
        applicant.BrokerContactRole__c = 'Owner';
        update applicant;
        Test.stopTest();
    }

    @isTest
    static void testEmptyAndNullRoles() {
        BrokerApplication__c ba = [SELECT Id FROM BrokerApplication__c LIMIT 1];
        BrokerApplicant__c applicantNoRole = new BrokerApplicant__c(
            BrokerApplication__c = ba.Id,
            Title__c = 'Mr.',
            FirstName__c = 'Test',
            LastName__c = 'NoRole'
        );
        insert applicantNoRole;

        Test.startTest();
        BrokerApplicantTriggerHelper.createDocuments(new List<BrokerApplicant__c>());
        BrokerApplicantTriggerHelper.createDocuments(new List<BrokerApplicant__c>{ applicantNoRole });
        Test.stopTest();
    }
}