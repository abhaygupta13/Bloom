@isTest
public class SurveyHandlerTest {
	 @istest
    static void TestMethod1(){
        Test.enableChangeDataCapture();

        // Test data for Project__c and related Units
        Account account = TestDataFactory.createPersonalAccount('Lastname', '01010101', '1234567890', 'test@gmail.com');
        account.CustomerType__c = 'Resident';
        INSERT account;

        Id accRecordTypeId = Schema.getGlobalDescribe().get('Account').getDescribe().getRecordTypeInfosByName().get('Broker Agency').getRecordTypeId();
        Account acc = new Account(Name = 'Test Account', RecordTypeId= accRecordTypeId);
        insert acc;
        
        //Test data for Project__c and related Units
        Project__c project = TestDataFactory.createProject('ProjectTest', Date.today() - 1);
        insert project;
        
        Unit__c u = TestDataFactory.createUnit(project.Id, 'A1-G01', 'Unassigned');
        u.Project__c = project.Id;
        u.RegistrationDate__c = Date.today();
        insert u;
        
        Contact con1 = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john.doe@example.com',
            MobileCountryCode__c = '+1',
            MobilePhone = '1234567890',
            AccountId = acc.Id
        );
        insert con1;
        
        Opportunity tempOpp1 = new Opportunity(
            Name ='tempOpp',
            StageName ='New',
            CloseDate =system.today(),
            LeadChannel__c ='Walk in',
            AccountId = account.Id,
            WinReason__c ='Loyalty',
            BrokerAgencyAccount__c = acc.Id,
            BrokerAgentContact__c = con1.Id
        );
        insert tempOpp1;
        
        Opportunity tempOpp2 = new Opportunity(
            Name ='tempOpp',
            StageName ='New',
            CloseDate =system.today(),
            LeadChannel__c ='Walk in',
            AccountId = account.Id,
            WinReason__c ='Loyalty',
            Sale_Type__c = 'Resale'
        );
        insert tempOpp2;
        
        //List<SalesOrder__c> solist = new List<SalesOrder__c>();
        SalesOrder__c soRec1 = TestDataFactory.createSalesOrder(account.Id, null, null, null, u.Id, 100.00);
        //salesOrder.DocumentUploadedDate__c = Date.today();
        soRec1.UnitRegistrationDate__c = Date.today();
        soRec1.Status__c= 'Sold';
        soRec1.Opportunity__c = tempOpp1.Id;
        insert soRec1;
        
        SalesOrder__c soRec2 = TestDataFactory.createSalesOrder(account.Id, null, null, null, u.Id, 100.00);
        //salesOrder.DocumentUploadedDate__c = Date.today();
        soRec2.UnitRegistrationDate__c = Date.today();
        soRec2.Status__c= 'Sold';
        soRec2.Opportunity__c = tempOpp2.Id;
        soRec2.Resale__c = true;
        soRec2.ResaleBrokerAgency__c = acc.Id;
        soRec2.ResaleBrokerAgent__c = con1.Id;
        insert soRec2;
        System.debug('soRec2 ::::: '+ soRec2);
        Set<Id> soRecIdSet = new Set<Id>();
        soRecIdSet.add(soRec1.Id);
        soRecIdSet.add(soRec2.Id);
        
        test.startTest();
        SurveyHandler.sendSalesCustomerSurvey(soRecIdSet);
        SurveyHandler.sendHandoverSurvey(soRecIdSet);
        test.stoptest();
    }

    @isTest
    static void testSendLeasingSurvey() {
        Account personAcc = TestDataFactory.createPersonalAccount('TenantLast', '02020202', '9876543210', 'tenant@test.com');
        personAcc.CustomerType__c = 'Resident';
        insert personAcc;
        
        Project__c project = TestDataFactory.createProject('TestLeasingProj', Date.today() - 1);
        insert project;
        
        Unit__c u = TestDataFactory.createUnit(project.Id, 'B1-101', 'Unassigned');
        u.Project__c = project.Id;
        insert u;
        
        LeasingOrder__c loNew = new LeasingOrder__c(
            Account__c = personAcc.Id,
            Unit__c = u.Id,
            Project__c = project.Id,
            LeaseType__c = 'New',
            LeasingStartDate__c = Date.today().addDays(-5)
        );
        insert loNew;
        
        Account busAcc = new Account(Name = 'Test Corporate Co', CompanyEmail__c = 'corp@test.com');
        insert busAcc;
        
        LeasingOrder__c loRenewal = new LeasingOrder__c(
            Account__c = busAcc.Id,
            Unit__c = u.Id,
            Project__c = project.Id,
            LeaseType__c = 'Renewal',
            LeasingStartDate__c = Date.today().addDays(-5)
        );
        insert loRenewal;

        Account blankEmailAcc = new Account(Name = 'No Email Co');
        insert blankEmailAcc;

        LeasingOrder__c loBlankEmail = new LeasingOrder__c(
            Account__c = blankEmailAcc.Id,
            Unit__c = u.Id,
            Project__c = project.Id,
            LeaseType__c = 'New',
            LeasingStartDate__c = Date.today().addDays(-5)
        );
        insert loBlankEmail;
        
        Test.startTest();
        SurveyHandler.sendLeasingSurvey(null);
        SurveyHandler.sendLeasingSurvey(new Set<Id>());
        SurveyHandler.sendLeasingSurvey(new Set<Id>{ loNew.Id, loRenewal.Id, loBlankEmail.Id });
        SurveyHandler.sendLeasingSurvey(new Set<Id>{ loNew.Id });
        Test.stopTest();
        
        List<Survey__c> surveys = [SELECT Id, Account__c, Contact__c, Email__c, SurveyType__c FROM Survey__c WHERE LeasingOrder__c IN :new Set<Id>{ loNew.Id, loRenewal.Id, loBlankEmail.Id }];
        System.assertEquals(2, surveys.size());
    }

    @isTest
    static void testSendBFMCaseAndBrokerSurvey() {
        Project__c project = TestDataFactory.createProject('TestBFMProj', Date.today() - 1);
        insert project;
        
        Unit__c u = TestDataFactory.createUnit(project.Id, 'BFM-101', 'Unassigned');
        u.Project__c = project.Id;
        insert u;

        Case c = TestDataFactory.createBFMCase('Web', 'Closed', 'Test Desc', 'BFM Case Test', '', 'testbfm@gmail.com', '1234567890');
        c.Unit__c = u.Id;
        insert c;

        Test.startTest();
        SurveyHandler.sendBrokerSurvey();
        SurveyHandler.sendBFMCaseSurvey(null);
        SurveyHandler.sendBFMCaseSurvey(new Set<Id>());
        SurveyHandler.sendBFMCaseSurvey(new Set<Id>{ c.Id });
        Test.stopTest();

        List<Survey__c> bfmSurveys = [SELECT Id FROM Survey__c WHERE Case__c = :c.Id];
        System.assertEquals(1, bfmSurveys.size());
    }
}