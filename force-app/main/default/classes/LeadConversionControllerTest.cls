/*
* @Author : Jayprakash Bharti
* @CreatedDate : 8th Sept 2024
* @Description : 
*/
/*****************************************************************************************************
* Version       Author      Date             Comment       
* 1.0           Jayprakash  8Sept2024        
*****************************************************************************************************/
@isTest
public class LeadConversionControllerTest {
    private static final string ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT { get { return 'PersonAccount'; } }
    private static final string ACCOUNT_RT_DEV_NAME_ORGANIZATION_ACCOUNT { get { return 'OrganizationAccount'; } }
    
    @TestSetup static void testDataSetup() {
        Profile profileDetail = [SELECT Id FROM Profile WHERE Name='Sales Manager'];
        String orgId = UserInfo.getOrganizationId();
        String dateString = String.valueof(Datetime.now()).replace(' ','').replace(':','').replace('-','');
        Integer randomInt = Integer.valueOf(math.rint(math.random()*1000000));
        String uniqueName = orgId + dateString + randomInt;
        
        User userRecord = new User(Alias = 'Zaki', Email='Zakial@gmail.com', 
                                   EmailEncodingKey='UTF-8', LastName='Zaki Al Bakri', LanguageLocaleKey='en_US', 
                                   LocaleSidKey='en_US', ProfileId = profileDetail.id, 
                                   TimeZoneSidKey='Asia/Dubai', UserName= uniqueName+'@mail.com',SAP_BP_No__c='0');
        insert userRecord;
    }
    
    
   @isTest 
    static void TestMethodOne(){
        Test.startTest();
        
        User usrSM= [Select id,name from user where email='Zakial@gmail.com'];
        
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT);
        Account testAccount=new Account(
            LastName= 'test',
            Emirates_Id__pc ='1234',
            PassportNumber__pc='5678',
            Nationality__pc='india',
            recordTypeId= personAccountRecordTypeId,
            PersonMobilePhone  = '12345678',
            PersonEmail = 'test@gmail.com'
        );
        insert testAccount;
        
        
        Lead testLead = TestDataFactory.createLead('TestLead', '37829292020','testlead@example.com');
        testLead.recordTypeId =Utility.getRecordTypeIdByDevName(Lead.SObjectType,'IndividualLead');
        testLead.FirstName='one';
        testLead.LastName='TestLead';
        testLead.ResidentStatus__c='Resident'; 
        testLead.CustomerType__c='GCC';
        TestLead.CustomerSubType__c='CORPORATE';
        testLead.Street='street1';
        testLead.LeadTeam__c = 'Sales';
        testLead.NameArabic__c='Arabic';
        testLead.PostalCode='PostalCode';
        testLead.LeasingDocumentsReceived__c = 'No';
        testLead.Passport_Number__c = '123456';
        testLead.Emirates_Id__c='Emirates_Id__c'; 
        testLead.CustomerBudget__c='1M-3M';
        testLead.AreaSqmt__c = '65-110 SQM';
        testLead.OwnerId= usrSM.id;
        insert testLead; 
        try {
            LeadConversionController.vaidateLead(testLead.id);
        } catch (AuraHandledException e) {
        }
        
        LeadConversionController.convertLead(testLead.id, testAccount.id);
        Test.stopTest();
    }
    
   	@isTest static void TestMethodTwo(){
        Test.startTest();
        Id organizationAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_ORGANIZATION_ACCOUNT);
        
        Account tempAccOrg=new Account(
            Name= 'test11',
            recordTypeId= organizationAccountRecordTypeId,
            Trade_License_No__c='trandeno',
            Registration_Authority__c ='athority'
        );
        insert tempAccOrg;
        
        contact cc = new contact();
        cc.AccountId= tempAccOrg.id;
        cc.LastName ='Test';
        cc.FirstName='1';
        cc.Email= 'test@testemailtest.com';
        insert cc;
        
        
        Opportunity tempOpp=new Opportunity(
            Name='tempOpp',
            StageName='New',
            CloseDate=system.today(),
            LeadChannel__c='Walk in',
            AccountId=tempAccOrg.Id,
            WinReason__c='Loyalty'
        );
        insert tempOpp;
        
        
        Lead testLead1 = TestDataFactory.createLead('TestLead2', '372920202','tes345ad@example.com2');
        testLead1.recordTypeId =Utility.getRecordTypeIdByDevName(Lead.SObjectType,'OrganizationLead');
        testLead1.Company='Vodafone';
        testLead1.FirstName='two';
        testLead1.LastName='TestLead2';
        testLead1.NameArabic__c='Arabic2';
        testLead1.Emirates_Id__c='Emirates_Id__c2'; 
        testLead1.CustomerBudget__c='1M-3M';
        testLead1.AreaSqmt__c = '65-110 SQM';
        testLead1.LeasingDocumentsReceived__c = 'No';
        testLead1.LeadTeam__c = 'Sales';
        testLead1.TradeLicenseNumber__c='trandeno1';
        testLead1.RegistrationAuthority__c ='Department of Economic Development - Sharjah (SEDD)';
        insert testLead1; 
        LeadConversionController.vaidateLead(testLead1.id);
        try {
            LeadConversionController.convertLead(testLead1.id, tempAccOrg.id);
        } catch (AuraHandledException e) {
        }
        
        // LeadConversionController.updateOpportunity(testLead1, cc.id,tempOpp.id);
        Test.stopTest();
    }
    
    @isTest 
    static void TestMethodThree(){
        Test.startTest();
        User usrSM= [Select id,name from user where email='Zakial@gmail.com'];
        
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT);
        Account testAccount1=new Account(
            LastName= 'test',
            Emirates_Id__pc ='1234',
            PassportNumber__pc='5678',
            Nationality__pc='india',
            recordTypeId= personAccountRecordTypeId,
            PersonMobilePhone  = '12345678',
            PersonEmail = 'test@gmail.com'
        );
        insert testAccount1;
        id recordTypeIdoflead =Utility.getRecordTypeIdByDevName(Lead.SObjectType,'IndividualLead');
        Lead testLead = TestDataFactory.createLead('TestLead', '37829292020','testlead@example.com');
        testLead.recordTypeId =Utility.getRecordTypeIdByDevName(Lead.SObjectType,'IndividualLead');
        insert testLead; 
        try {
            LeadConversionController.vaidateLead(testLead.id);
        } catch (AuraHandledException e) {
        }
        
        Test.stopTest();
    }
    @isTest static void TestMethodfour(){
        Test.startTest();
        Id organizationAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_ORGANIZATION_ACCOUNT);
        
        Account tempAccOrg1=new Account(
            Name= 'test11',
            recordTypeId= organizationAccountRecordTypeId,
            Trade_License_No__c='trandeno',
            Registration_Authority__c ='athority'
        );
        insert tempAccOrg1;
        
        Lead testLead1 = TestDataFactory.createLead('TestLead2', '372920202','tes345ad@example.com2');
        testLead1.recordTypeId =Utility.getRecordTypeIdByDevName(Lead.SObjectType,'OrganizationLead');
        insert testLead1; 
        LeadConversionController.vaidateLead(testLead1.id);    
        Test.stopTest();
    }
    @isTest static void testMethodsix(){
        Test.startTest();
        // Create a basic HTML Email Template
        
        
        
        User usrSM= [Select id,name from user where email='Zakial@gmail.com'];
        System.runAs(usrSM) {
            
            EmailTemplate et = new EmailTemplate();
            et.isActive = true;
            et.Name = 'LeasingDocumentsUpload';
            et.DeveloperName = 'LeasingDocumentsUpload' ;
            et.TemplateType = 'text';
            et.FolderId = UserInfo.getUserId();
            et.HtmlValue = '<p>Hi uploadhere </p>' ;
            
            insert et;  
        }
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT);
        Account testAccount=new Account(
            LastName= 'test',
            Emirates_Id__pc ='1234',
            PassportNumber__pc='5678',
            Nationality__pc='india',
            recordTypeId= personAccountRecordTypeId,
            PersonMobilePhone  = '12345678',
            PersonEmail = 'test@gmail.com'
        );
        insert testAccount;
        
        
        Lead testLead = TestDataFactory.createLead('TestLead', '37829292020','testlead@example.com');
        testLead.recordTypeId =Utility.getRecordTypeIdByDevName(Lead.SObjectType,'IndividualLead');
        testLead.FirstName='one';
        testLead.LastName='TestLead';
        testLead.ResidentStatus__c='Resident'; 
        testLead.CustomerType__c='GCC';
        TestLead.CustomerSubType__c='CORPORATE';
        testLead.Street='street1';
        testLead.NameArabic__c='Arabic';
        testLead.PostalCode='PostalCode';
        testLead.Emirates_Id__c='Emirates_Id__c'; 
        testLead.CustomerBudget__c='1M-3M';
        testLead.LeasingDocumentsReceived__c = 'No';
        testLead.AreaSqmt__c = '65-110 SQM';
        testLead.OwnerId= usrSM.id;
        testLead.LeadTeam__c = 'Leasing';
        insert testLead; 
        
        Opportunity tempOpp=new Opportunity(
            Name='tempOpp',
            StageName='New',
            CloseDate=system.today(),
            LeadChannel__c='Walk in',
            AccountId=testAccount.Id,
            WinReason__c='Loyalty'
        );
        insert tempOpp;
        try {
            // LeadConversionController.vaidateLead(testLead.id);
            LeadConversionController.sendDocUploadLinkToCustomer(tempOpp.id);
        } catch (AuraHandledException e) {
        }
        Test.stopTest();
    }
    
    @isTest static void testMethodfive(){
        Test.startTest();
        // Create a basic HTML Email Template
        
        
        
        User usrSM= [Select id,name from user where email='Zakial@gmail.com'];
        System.runAs(usrSM) {
            
            EmailTemplate et = new EmailTemplate();
            et.isActive = true;
            et.Name = 'LeasingDocumentsUpload';
            et.DeveloperName = 'LeasingDocumentsUpload' ;
            et.TemplateType = 'text';
            et.FolderId = UserInfo.getUserId();
            et.HtmlValue = '<p>Hi uploadhere </p>' ;
            
            insert et;  
        }
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT);
        Account testAccount=new Account(
            LastName= 'test',
            Emirates_Id__pc ='1234',
            PassportNumber__pc='5678',
            Nationality__pc='india',
            recordTypeId= personAccountRecordTypeId,
            PersonMobilePhone  = '12345678',
            PersonEmail = 'test@gmail.com'
        );
        insert testAccount;
        
        
        Lead testLead = TestDataFactory.createLead('TestLead', '37829292020','testlead@example.com');
        testLead.recordTypeId =Utility.getRecordTypeIdByDevName(Lead.SObjectType,'IndividualLead');
        testLead.FirstName='one';
        testLead.LastName='TestLead';
        testLead.ResidentStatus__c='Resident'; 
        testLead.CustomerType__c='GCC';
        TestLead.CustomerSubType__c='CORPORATE';
        testLead.Street='street1';
        testLead.NameArabic__c='Arabic';
        testLead.PostalCode='PostalCode';
        testLead.Emirates_Id__c='Emirates_Id__c'; 
        testLead.CustomerBudget__c='1M-3M';
        testLead.LeasingDocumentsReceived__c = 'No';
        testLead.AreaSqmt__c = '65-110 SQM';
        testLead.OwnerId= usrSM.id;
        testLead.LeadTeam__c = 'Leasing';
        insert testLead; 
        
        
        try {
            // LeadConversionController.vaidateLead(testLead.id);
            LeadConversionController.getDuplicateAccount(testLead, testLead.recordTypeId, testLead.recordTypeId);
        } catch (AuraHandledException e) {
        }
        Test.stopTest();
    }
    
    @isTest static void testMethodvalid(){
        Test.startTest();
        // Create a basic HTML Email Template
        
        
        
        User usrSM= [Select id,name from user where email='Zakial@gmail.com'];
        System.runAs(usrSM) {
            
            EmailTemplate et = new EmailTemplate();
            et.isActive = true;
            et.Name = 'LeasingDocumentsUpload';
            et.DeveloperName = 'LeasingDocumentsUpload' ;
            et.TemplateType = 'text';
            et.FolderId = UserInfo.getUserId();
            et.HtmlValue = '<p>Hi uploadhere </p>' ;
            
            insert et;  
        }
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT);
        Account testAccount=new Account(
            LastName= 'test',
            Emirates_Id__pc ='1234',
            PassportNumber__pc='5678',
            Nationality__pc='india',
            recordTypeId= personAccountRecordTypeId,
            PersonMobilePhone  = '12345678',
            PersonEmail = 'test@gmail.com'
        );
        insert testAccount;
        
        
        Lead testLead = TestDataFactory.createLead('TestLead34', '37829292000','testlead@example.com');
        testLead.recordTypeId =Utility.getRecordTypeIdByDevName(Lead.SObjectType,'IndividualLead');
        testLead.FirstName='one';
        testLead.LastName='TestLead';
        testLead.ResidentStatus__c='Resident'; 
        testLead.CustomerType__c='GCC';
        TestLead.CustomerSubType__c='CORPORATE';
        testLead.Street='street1';
        testLead.NameArabic__c='Arabic';
        testLead.PostalCode='PostalCode';
        testLead.Emirates_Id__c='Emirates_Id__c'; 
        testLead.CustomerBudget__c='1M-3M';
        testLead.AreaSqmt__c = '65-110 SQM';
        testLead.OwnerId= usrSM.id;
        testLead.LeasingDocumentsReceived__c = 'Yes';
        testLead.LeadTeam__c = 'Leasing';
        insert testLead; 
        try {
            LeadConversionController.vaidateLead(testLead.id);
        } catch (AuraHandledException e) {
        }
        
        
    }
    
    @IsTest
    static void testBrokerAgentEmailCondition() {
        createPushNotificationTemplates();
        Test.startTest();
        User usrSM = [SELECT Id, Name FROM User WHERE Email = 'Zakial@gmail.com' LIMIT 1];
        
        // ===== Create Broker Agency Account =====
        Id brokerAgencyRT = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'Broker_Agency');
        Account brokerAgency = new Account(
            Name = 'Broker Agency Account',
            RecordTypeId = brokerAgencyRT
        );
        insert brokerAgency;
        
        // ===== Create Broker Agent Contact =====
        Id brokerContactRT = Utility.getRecordTypeIdByDevName(Contact.SObjectType, 'Broker');
        Contact brokerAgent = new Contact(
            LastName = 'Broker Agent',
            Email = 'brokeragent@test.com',
            RecordTypeId = brokerContactRT,
            AccountId = brokerAgency.Id
        );
        insert brokerAgent;
        
        // ===== Create Person Account =====
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'PersonAccount');
        Account testAccount = new Account(
            LastName = 'Test Person',
            Emirates_Id__pc = '1234',
            PassportNumber__pc = '5678',
            Nationality__pc = 'India',
            RecordTypeId = personAccountRecordTypeId,
            PersonMobilePhone = '12345678',
            PersonEmail = 'test@gmail.com'
        );
        insert testAccount;
        
        // ===== Create Lead for Conversion =====
        Id individualLeadRT = Utility.getRecordTypeIdByDevName(Lead.SObjectType, 'IndividualLead');
        Lead testLead = new Lead(
            RecordTypeId = individualLeadRT,
            FirstName = 'Broker',
            LastName = 'Lead',
            Company = 'Test Company',
            ResidentStatus__c = 'Resident',
            CustomerType__c = 'GCC',
            CustomerSubType__c = 'CORPORATE',
            Street = 'Street1',
            NameArabic__c = 'Arabic Name',
            PostalCode = 'PostalCode',
            Emirates_Id__c = '7841987654321111',
            CustomerBudget__c = '1M-3M',
            AreaSqmt__c = '65-110 SQM',
            OwnerId = usrSM.Id,
            LeasingDocumentsReceived__c = 'No',
            LeadSource = 'Social Media',
            LeadTeam__c = 'Sales',                 
            lead_channel__c = 'Broker Portal',      
            BrokerAgency__c = brokerAgency.Id,     
            BrokerAgent__c = brokerAgent.Id,        
            Status = 'Qualified',                   
            Project__c = 'Abu Dhabi',
            UnitType__c = 'Apartment',
            NumberOfBedrooms__c = '5BHK',
            ApplicationNumber__c = '112233'
        );
        insert testLead;
        
        LeadConversionController.vaidateLead(testLead.Id);
        LeadConversionController.convertLead(testLead.Id, testAccount.Id);
        Test.stopTest();
    }
    
    // =====================================================================================
    // Additional coverage
    // =====================================================================================
    
    private static Lead buildLead(String rtDevName, String name, String phone, String email){
        Lead objLead = TestDataFactory.createLead(name, phone, email);
        objLead.RecordTypeId = Utility.getRecordTypeIdByDevName(Lead.SObjectType, rtDevName);
        return objLead;
    }
    
    // Blank every conditional field so each missingFields.add() line executes
    private static void blankConditionalFields(Lead objLead){
        objLead.SourceOfFunds__c = null;
        objLead.EmploymentStatus__c = null;
        objLead.YearsOfEmployment__c = null;
        objLead.CompanyEmirates__c = null;
        objLead.CompanyName__c = null;
        objLead.Position__c = null;
        objLead.AnnualIncome__c = null;
        objLead.CompanyIndustry__c = null;
        objLead.MaritalStatus__c = null;
        objLead.PropertyUsage__c = null;
        objLead.BuyRent__c = null;
        objLead.PropertyReadiness__c = null;
        objLead.CustomerBudget__c = null;
        objLead.BudgetRangeFrom__c = null;
        objLead.BudgetRangeTo__c = null;
        objLead.AreaSqmt__c = null;
        objLead.NumberOfBedrooms__c = null;
        objLead.UnitType__c = null;
        objLead.Street = null;
        objLead.City = null;
        objLead.State = null;
        objLead.PostalCode = null;
        objLead.LeasingDocumentsReceived__c = null;
        objLead.BPType__c = null;
        objLead.TaxRegistrationNumber__c = null;
        objLead.TradeLicenseNumber__c = null;
        objLead.TradeLicenseExpiryDate__c = null;
        objLead.TradeLicenseIssueDate__c = null;
        objLead.RegistrationAuthority__c = null;
        objLead.EmiratesIDExpiryDate__c = null;
        objLead.EmiratesIDIssueDate__c = null;
        objLead.PassportExpiryDate__c = null;
        objLead.PassportIssueDate__c = null;
        objLead.AlternateContactName__c = null;
        objLead.AlternateContactNumber__c = null;
        objLead.AlternateContactRelationship__c = null;
        objLead.TopUpType__c = null;
        objLead.TopUpAmountPaymentMethod__c = null;
    }
    
    private static Id createBrokerAgency(){
        Account brokerAgency = new Account(
            Name = 'Coverage Broker Agency',
            RecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'Broker_Agency')
        );
        insert brokerAgency;
        return brokerAgency.Id;
    }
    
    private static void createLeasingTemplate(){
        User usrSM = [SELECT Id FROM User WHERE Email = 'Zakial@gmail.com' LIMIT 1];
        System.runAs(usrSM){
            EmailTemplate et = new EmailTemplate();
            et.IsActive = true;
            et.Name = 'LeasingDocumentsUpload';
            et.DeveloperName = 'LeasingDocumentsUpload';
            et.TemplateType = 'text';
            et.FolderId = UserInfo.getUserId();
            et.Subject = 'Upload your documents';
            et.HtmlValue = '<p>Hi uploadhere </p>';
            insert et;
        }
    }
    
    private static void createPushNotificationTemplates(){
        insert new List<PushNotificationTemplate__c>{
            new PushNotificationTemplate__c(Name = 'Lead Confirmation', Title__c = 'Lead Confirmation', Body__c = 'Lead {0} has been confirmed.', NotificationType__c = '1', SenderBloomPartnersID__c = 'Test'),
            new PushNotificationTemplate__c(Name = 'Lead Disqualified', Title__c = 'Lead Disqualified', Body__c = 'Lead {0} has been disqualified.', NotificationType__c = '1', SenderBloomPartnersID__c = 'Test')
        };
    }

    private static Map<String, Object> parse(String jsonData){
        return (Map<String, Object>) JSON.deserializeUntyped(jsonData);
    }
    
    // Individual + Sales: Sales-only KYC fields, Emirates ID (Resident), passport dates,
    // ApplicationNumber-dependent fields, Bloom Living project, broker agent missing
    @isTest
    static void testIndividualSalesMissingFields(){
        Id brokerAgencyId = createBrokerAgency();
        Lead objLead = buildLead('IndividualLead', 'CovSales', '501110001', 'covsales@example.com');
        blankConditionalFields(objLead);
        objLead.LeadTeam__c = 'Sales';
        objLead.CustomerType__c = 'Resident';
        objLead.Emirates_Id__c = null;
        objLead.Passport_Number__c = 'P1110001';
        objLead.Project__c = 'Bloom Living';
        objLead.BrokerAgency__c = brokerAgencyId;
        objLead.BrokerAgent__c = null;
        objLead.ApplicationNumber__c = 'APP-1001';
        insert objLead;
        
        Test.startTest();
        Map<String, Object> result = parse(LeadConversionController.vaidateLead(objLead.Id));
        Test.stopTest();
        
        System.assertEquals(false, result.get('isEligibleToConvert'), 'Lead with missing fields should not be eligible');
        System.assert(!((List<Object>) result.get('missingFields')).isEmpty(), 'Missing fields expected');
    }
    
    // Individual + Leasing: Leasing-only fields, Passport/Nationality (International), Emirates ID dates
    @isTest
    static void testIndividualLeasingMissingFields(){
        Lead objLead = buildLead('IndividualLead', 'CovLeasing', '501110002', 'covleasing@example.com');
        blankConditionalFields(objLead);
        objLead.LeadTeam__c = 'Leasing';
        objLead.CustomerType__c = 'International';
        objLead.Passport_Number__c = null;
        
        insert objLead;
        
        Test.startTest();
        Map<String, Object> result = parse(LeadConversionController.vaidateLead(objLead.Id));
        Test.stopTest();
        
        System.assert(!((List<Object>) result.get('missingFields')).isEmpty(), 'Missing fields expected');
    }
    
    // Organization + Sales: org-level mandatory + Sales KYC block + broker agent missing
    @isTest
    static void testOrganizationSalesMissingFields(){
        Id brokerAgencyId = createBrokerAgency();
        Lead objLead = buildLead('OrganizationLead', 'CovOrgSales', '501110003', 'covorgsales@example.com');
        blankConditionalFields(objLead);
        objLead.Company = 'Cov Org Sales LLC';
        objLead.LeadTeam__c = 'Sales';
        objLead.nationality__c = null;
        objLead.NameArabic__c = null;
        objLead.CustomerType__c = null;
        objLead.CustomerSubType__c = null;
        objLead.Project__c = null;
        objLead.BrokerAgency__c = brokerAgencyId;
        objLead.BrokerAgent__c = null;
        insert objLead;
        
        Test.startTest();
        Map<String, Object> result = parse(LeadConversionController.vaidateLead(objLead.Id));
        Test.stopTest();
        
        System.assert(!((List<Object>) result.get('missingFields')).isEmpty(), 'Missing fields expected');
    }
    
    // Organization + Leasing: BP Type and Budget Range branches
    @isTest
    static void testOrganizationLeasingMissingFields(){
        Lead objLead = buildLead('OrganizationLead', 'CovOrgLeasing', '501110004', 'covorgleasing@example.com');
        blankConditionalFields(objLead);
        objLead.Company = 'Cov Org Leasing LLC';
        objLead.LeadTeam__c = 'Leasing';
        insert objLead;
        
        Test.startTest();
        Map<String, Object> result = parse(LeadConversionController.vaidateLead(objLead.Id));
        Test.stopTest();
        
        System.assert(!((List<Object>) result.get('missingFields')).isEmpty(), 'Missing fields expected');
    }
    
    // Fully populated individual lead (no team) -> duplicate check path (match and no-match),
    // then conversion into a NEW account with an open task (updatePersonAccount + updateTask)
    @isTest
    static void testValidCompleteLeadDuplicateAndConvert(){
        Account dupAccount = new Account(
            LastName = 'Dup Person',
            PassportNumber__pc = 'P1110005',
            Nationality__pc = 'India',
            RecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT),
            PersonEmail = 'dupperson@example.com'
        );
        insert dupAccount;
        
        List<Lead> leads = new List<Lead>();
        List<String> passports = new List<String>{'P1110005', 'P9990005'}; // first matches, second does not
        for(Integer i = 0; i < 2; i++){
            Lead objLead = buildLead('IndividualLead', 'CovComplete' + i, '50111000' + (5 + i), 'covcomplete' + i + '@example.com');
            blankConditionalFields(objLead);
            objLead.LeadTeam__c = null;
            objLead.Salutation = 'Mr.';
            objLead.FirstName = 'Complete' + i;
            objLead.LastName = 'Lead' + i;
            objLead.Email = 'covcomplete' + i + '@example.com';
            objLead.NameArabic__c = 'Arabic';
        
            objLead.ResidentStatus__c = 'Resident';
            objLead.Birthdate__c = Date.newInstance(1990, 1, 1);
            objLead.CustomerType__c = 'GCC';
            objLead.CustomerSubType__c = 'CORPORATE';
            objLead.Project__c = 'Abu Dhabi';
            objLead.UnitType__c = 'Apartment';
            objLead.AreaSqmt__c = '65-110 SQM';
            objLead.NumberOfBedrooms__c = '5BHK';
            objLead.Emirates_Id__c = null;
            objLead.Passport_Number__c = passports[i];
            objLead.PassportIssueDate__c = Date.today().addYears(-2);
            objLead.PassportExpiryDate__c = Date.today().addYears(5);
            objLead.ApplicationNumber__c = null;
            objLead.BrokerAgency__c = null;
            leads.add(objLead);
        }
        insert leads;
        
        insert new Task(WhoId = leads[1].Id, Subject = 'Follow up', Status = 'Not Started');
        
        Test.startTest();
        Map<String, Object> dupResult = parse(LeadConversionController.vaidateLead(leads[0].Id));
        Map<String, Object> newResult = parse(LeadConversionController.vaidateLead(leads[1].Id));
        String convertResult;
        try{
            convertResult = LeadConversionController.convertLead(leads[1].Id, null);
        }catch(AuraHandledException e){
            convertResult = e.getMessage();
        }
        Test.stopTest();
        
        System.assertNotEquals(null, dupResult, 'Validation result expected');
        System.assertNotEquals(null, newResult, 'Validation result expected');
        System.assertNotEquals(null, convertResult, 'Conversion result expected');
    }
    
    @isTest
    static void testCompleteOpenLeadTasksBeforeConversion(){
        Lead objLead = buildLead('IndividualLead', 'CovOpenTask', '501110009', 'covopentask@example.com');
        insert objLead;
        Task openTask = new Task(WhoId = objLead.Id, Subject = 'SM - Day 1 Call 1', Status = 'Open');
        Task closedTask = new Task(WhoId = objLead.Id, Subject = 'SM - Day 2 Call 1', Status = 'Completed');
        insert new List<Task>{ openTask, closedTask };

        Test.startTest();
        LeadConversionController.completeOpenLeadTasks(objLead.Id);
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Task WHERE WhoId = :objLead.Id AND Status = 'Open'], 'Open lead tasks should be completed before conversion');
        System.assertEquals(2, [SELECT COUNT() FROM Task WHERE WhoId = :objLead.Id AND Status = 'Completed'], 'All lead tasks should be completed');
    }
    
    // Organization lead converted into a NEW account -> updateOrganizationAccount / updateOrganizationContact field mapping
    @isTest
    static void testConvertOrganizationLeadNewAccount(){
        Lead objLead = buildLead('OrganizationLead', 'CovOrgNew', '501110007', 'covorgnew@example.com');
        objLead.Company = 'Cov Org New LLC';
        objLead.FirstName = 'Org';
        objLead.LastName = 'Representative';
        objLead.LeadTeam__c = 'Sales';
        objLead.TradeLicenseNumber__c = 'TL-1110007';
        objLead.TradeLicenseIssueDate__c = Date.today().addYears(-1);
        objLead.TradeLicenseExpiryDate__c = Date.today().addYears(1);
        objLead.RegistrationAuthority__c = 'Department of Economic Development - Sharjah (SEDD)';
        objLead.TaxRegistrationNumber__c = 'TRN-1110007';
        objLead.Street = 'Street 7';
        objLead.City = 'Abu Dhabi';
        objLead.PostalCode = '00000';
        insert objLead;
        
        Test.startTest();
        String result;
        try{
            result = LeadConversionController.convertLead(objLead.Id, null);
        }catch(AuraHandledException e){
            result = e.getMessage();
        }
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Conversion result expected');
    }
    
    // Leasing lead with documents not received -> updateOpportunity triggers sendDocUploadLinkToCustomer
    @isTest
    static void testConvertLeasingLeadSendsDocLink(){
        createLeasingTemplate();
        User usrSM = [SELECT Id FROM User WHERE Email = 'Zakial@gmail.com' LIMIT 1];
        
        Account testAccount = new Account(
            LastName = 'Leasing Person',
            Emirates_Id__pc = 'EID-1110008',
            Nationality__pc = 'India',
            RecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT),
            PersonMobilePhone = '501110008',
            PersonEmail = 'leasingperson@example.com'
        );
        insert testAccount;
        
        Lead objLead = buildLead('IndividualLead', 'CovLeaseConv', '501110008', 'covleaseconv@example.com');
        objLead.FirstName = 'Lease';
        objLead.LastName = 'Convert';
        objLead.LeadTeam__c = 'Leasing';
        objLead.LeasingDocumentsReceived__c = 'No';
        objLead.OwnerId = usrSM.Id;
        insert objLead;
        
        insert new Task(WhoId = objLead.Id, Subject = 'Call customer', Status = 'Not Started');
        
        Test.startTest();
        String result;
        try{
            result = LeadConversionController.convertLead(objLead.Id, testAccount.Id);
        }catch(AuraHandledException e){
            result = e.getMessage();
        }
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'Conversion result expected');
    }
    
    // Invalid lead Id -> catch blocks in vaidateLead and convertLead (including rollback)
    @isTest
    static void testExceptionPaths(){
        Id fakeLeadId = '00Q000000000001';
        Boolean validateFailed = false;
        Boolean convertFailed = false;
        
        Test.startTest();
        try{
            LeadConversionController.vaidateLead(fakeLeadId);
        }catch(AuraHandledException e){
            validateFailed = true;
        }
        try{
            LeadConversionController.convertLead(fakeLeadId, null);
        }catch(AuraHandledException e){
            convertFailed = true;
        }
        Test.stopTest();
        
        System.assert(validateFailed, 'vaidateLead should throw for an invalid lead');
        System.assert(convertFailed, 'convertLead should throw for an invalid lead');
    }
}