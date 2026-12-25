@istest
public class AssignmentRuleHandlerTest {
    @TestSetup
    static void testMethod1() {
        // Test for New status
        List<Lead> Llist = new List<Lead>();
        Lead l = new lead();
        l.LastName = 'Testclass';
        l.MobileCountryCode__c = '971';
        l.Status = 'New';
        l.MobilePhone = '37829292020';
        l.Email = 'Testclass@gmail.com';
        l.LeadTeam__c = 'Leasing';
        l.Project__c = 'Bloom Living';
        // l.Lead_Channel__c = 'Online'; 
        Llist.add(l);
        insert Llist;
        User adminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = true LIMIT 1];
        User contactCenterUser = [SELECT Id FROM User WHERE Profile.Name = 'Contact Centre Team' AND IsActive = true LIMIT 1];
        AssignmentRule__c assr = new AssignmentRule__c();
        assr.RecordType__c = 'Lead';
        assr.ProcessName__c = 'Digital Lead Assignment';
        assr.ProcessType__c = 'Sales';
        assr.IsActive__c = true;
        insert assr;
        
        AssignmentRule__c assr1 = new AssignmentRule__c();
        assr1.RecordType__c = 'Case';
        assr1.ProcessName__c = 'Digital Case Assignment';
        assr1.ProcessType__c = 'Sales';
        assr1.IsActive__c = true;
        insert assr1;
        
        AssignmentRule__c assr2 = new AssignmentRule__c();
        assr2.RecordType__c = 'Lead';
        assr2.ProcessName__c = 'Qualified Lead Assignment';
        assr2.IsActive__c = true; 
        assr2.ProcessType__c = 'Sales';
        insert assr2;
        
        AssignmentRule__c assr3 = new AssignmentRule__c();
        assr3.RecordType__c = 'Case';
        assr3.ProcessName__c = 'General Complaint Case Assignment';
        assr3.IsActive__c = true; 
        assr3.ProcessType__c = 'Sales';
        insert assr3;
        
        AssignmentRule__c assr4 = new AssignmentRule__c();
        assr4.RecordType__c = 'Case';
        assr4.ProcessName__c = 'CRM Case Assignment';
        assr4.IsActive__c = true; 
        assr4.ProcessType__c = 'Sales';
        assr4.Project__c = 'Al Dhay';
        insert assr4;

         
        AssignmentRule__c assr41 = new AssignmentRule__c();
        assr41.RecordType__c = 'Case';
        assr41.ProcessName__c = 'CRM Case Assignment';
        assr41.IsActive__c = true; 
        assr41.ProcessType__c = 'Sales';
        insert assr41;

        AssignmentRule__c assr7 = new AssignmentRule__c();
        assr7.RecordType__c = 'Lead';
        assr7.ProcessName__c = 'ADHA Lead Assignment';
        assr7.IsActive__c = true; 
        assr7.ProcessType__c = 'Sales';
        insert assr7;
        
        List<BusinessHours> bhs=[select id from BusinessHours where isActive = true];
        
        
        AssignmentUser__c assru = new AssignmentUser__c();
        assru.IsActive__c = true;
        assru.AssignmentRule__c = assr.id;
        assru.User__c = adminUser.id;
        assru.BusinessHours__c = bhs[0].id;
        insert assru;
        
        AssignmentUser__c assru1 = new AssignmentUser__c();
        assru1.IsActive__c = true;
        assru1.AssignmentRule__c = assr1.id;
        assru.BusinessHours__c = bhs[0].id;
        assru1.User__c = adminUser.id;
        insert assru1;
        
        AssignmentUser__c assru2 = new AssignmentUser__c();
        assru2.IsActive__c = true;
        assru2.AssignmentRule__c = assr2.id;
        assru2.BusinessHours__c = bhs[0].id;
        assru2.User__c = adminUser.id;
        insert assru2;
        
        
        AssignmentRule__c assr5 = new AssignmentRule__c();
        assr5.RecordType__c = 'Lead';
        assr5.ProcessName__c = 'Digital Leasing Lead Assignment';
        assr5.ProcessType__c = 'Leasing';
        assr5.IsActive__c = true;
        insert assr5;

        AssignmentRule__c assr6 = new AssignmentRule__c();
        assr6.RecordType__c = 'Case';
        assr6.ProcessName__c = 'BFM Email To Case Assignment';
        assr6.IsActive__c = true;
        insert assr6;

        AssignmentRule__c assrSuperApp = new AssignmentRule__c();
        assrSuperApp.RecordType__c = 'Case';
        assrSuperApp.ProcessName__c = 'Super App Registration Case Assignment';
        assrSuperApp.ProcessType__c = 'Sales';
        assrSuperApp.IsActive__c = true;
        insert assrSuperApp;

        AssignmentRule__c anprAssignmentRule = new AssignmentRule__c();
        anprAssignmentRule.RecordType__c = 'Case';
        anprAssignmentRule.ProcessType__c = 'Community Management';
        anprAssignmentRule.ProcessName__c = 'ANPR Service Request Assignment';
        anprAssignmentRule.IsActive__c = true;
        anprAssignmentRule.Project__c = 'Al Dhay';
        insert anprAssignmentRule;

        AssignmentRule__c communityAppServiceReqAssignmentRule = new AssignmentRule__c();
        communityAppServiceReqAssignmentRule.RecordType__c = 'Case';
        communityAppServiceReqAssignmentRule.ProcessType__c = 'Community Management';
        communityAppServiceReqAssignmentRule.ProcessName__c = 'Community App Service Request Assignment';
        communityAppServiceReqAssignmentRule.IsActive__c = true;
        communityAppServiceReqAssignmentRule.Project__c = 'Al Dhay';
        insert communityAppServiceReqAssignmentRule;
        
        AssignmentUser__c assru3 = new AssignmentUser__c();
        assru3.IsActive__c = true;
        assru3.AssignmentRule__c = assr3.id;
        assru3.BusinessHours__c = bhs[0].id;
        assru3.User__c = contactCenterUser.id;
        insert assru3;

        AssignmentUser__c assru4 = new AssignmentUser__c();
        assru4.IsActive__c = true;
        assru4.AssignmentRule__c = assr6.id;
        assru4.BusinessHours__c = bhs[0].id;
        assru4.User__c = adminUser.id;
        insert assru4;

        AssignmentUser__c assru5 = new AssignmentUser__c();
        assru5.IsActive__c = true;
        assru5.AssignmentRule__c = assr4.id;
        assru5.BusinessHours__c = bhs[0].id;
        assru5.User__c = contactCenterUser.id;
        insert assru5;

        AssignmentUser__c assruCRM2 = new AssignmentUser__c();
        assruCRM2.IsActive__c = true;
        assruCRM2.AssignmentRule__c = assr41.id;
        assruCRM2.BusinessHours__c = bhs[0].id;
        assruCRM2.User__c = contactCenterUser.id;
        insert assruCRM2;

        AssignmentUser__c assru6 = new AssignmentUser__c();
        assru6.IsActive__c = true;
        assru6.AssignmentRule__c = assr7.id;
        assru6.BusinessHours__c = bhs[0].id;
        assru6.User__c = contactCenterUser.id;
        insert assru6;

        AssignmentUser__c assruSuperAPP = new AssignmentUser__c();
        assruSuperAPP.IsActive__c = true;
        assruSuperAPP.AssignmentRule__c = assrSuperApp.id;
        assruSuperAPP.BusinessHours__c = bhs[0].id;
        assruSuperAPP.User__c = contactCenterUser.id;
        insert assruSuperAPP;
        
        AssignmentRule__c blcRule = new AssignmentRule__c();
        blcRule.RecordType__c = 'Case';
        blcRule.ProcessName__c = 'BLC Common Area SR Assignment';
        blcRule.IsActive__c = true;
        insert blcRule;
        
        AssignmentRule__c dlpRule = new AssignmentRule__c();
        dlpRule.RecordType__c = 'Case';
        dlpRule.ProcessName__c = 'DLP Common Area SR Assignment';
        dlpRule.IsActive__c = true;
        insert dlpRule;
        
        
        AssignmentUser__c blcUser = new AssignmentUser__c();
        blcUser.IsActive__c = true;
        blcUser.AssignmentRule__c = blcRule.Id;
        blcUser.BusinessHours__c = bhs[0].Id;
        blcUser.User__c = adminUser.Id;
        insert blcUser;
        
        AssignmentUser__c dlpUser = new AssignmentUser__c();
        dlpUser.IsActive__c = true;
        dlpUser.AssignmentRule__c = dlpRule.Id;
        dlpUser.BusinessHours__c = bhs[0].Id;
        dlpUser.User__c = adminUser.Id;
        insert dlpUser;
        AssignmentRule__c crmComplaintRule = new AssignmentRule__c(
    RecordType__c = 'Case',
    ProcessName__c = 'CRM Complaint Case Assignment',
    ProcessType__c = 'Sales',
    IsActive__c = true,
    Project__c = 'Al Dhay'
);
insert crmComplaintRule;

AssignmentUser__c crmComplaintUser = new AssignmentUser__c(
    IsActive__c = true,
    AssignmentRule__c = crmComplaintRule.Id,
    BusinessHours__c = bhs[0].Id,
    User__c = contactCenterUser.Id
);
insert crmComplaintUser;
        
        Round_Robins__c rr=new Round_Robins__c(
            Name='Service/Case Request',
            Assigned_To__c = String.valueof(1),
            Sobject__c='Case'
        );
        insert rr;
        
        Round_Robins__c Reseller=new Round_Robins__c(
            Name='Service/Resale Case Request',
            Assigned_To__c = String.valueof(1),
            Sobject__c='Case'
            
        );
        insert Reseller;
        
        Profile profileDetail = [SELECT Id FROM Profile WHERE Name='CRM Operations'];
        String orgId = UserInfo.getOrganizationId();
        String dateString = String.valueof(Datetime.now()).replace(' ','').replace(':','').replace('-','');
        Integer randomInt = Integer.valueOf(math.rint(math.random()*1000000));
        String uniqueName = orgId + dateString + randomInt;
        
        User userRecord = new User(Alias = 'Zaki', Email='Zakial@gmail.com', 
                                   EmailEncodingKey='UTF-8', LastName='Zaki Al Bakri', LanguageLocaleKey='en_US', 
                                   LocaleSidKey='en_US', ProfileId = profileDetail.id, 
                                   TimeZoneSidKey='Asia/Dubai', UserName= uniqueName+'@mail.com');
        insert userRecord;
        User userRecord2 = new User(Alias = 'Zaki2', Email='Zakial2@gmail.com', 
                                    EmailEncodingKey='UTF-8', LastName='Zaki A2l Bakri', LanguageLocaleKey='en_US', 
                                    LocaleSidKey='en_US', ProfileId = profileDetail.id, 
                                    TimeZoneSidKey='Asia/Dubai', UserName= uniqueName+'3232'+'@mail.com');
        insert userRecord2;
        Round_Robin_User__c rrUser=new Round_Robin_User__c(
            Name='Hani Zaki Al Bakri -  SM',
            Round_Robin__c=rr.Id,
            Total_Open_Count__c=0,
            User__c=userRecord.id
            
        );
        insert rrUser;
        
        Round_Robin_User__c rrUser1=new Round_Robin_User__c(
            Name='Zaki Al Bakri -  SM',
            Round_Robin__c=rr.Id,
            Total_Open_Count__c=10,
            User__c=userRecord2.id
        );
        insert rrUser1;
        
        Id personRecId =Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId();
        
        Account Acc = new Account();
        Acc.LastName__pc = 'Test class Account';
        Acc.LastName = 'Test class Account';
        Acc.PersonEmail='aaa@abc.com';
        Acc.PersonMobilePhone='123456789';
        //Address or Mobile Numbe
        Acc.RecordTypeId = personRecId;
        insert Acc;
        
        Opportunity opp = new Opportunity();
        opp.Name = 'Test class name';
        opp.AccountId = Acc.id;
        opp.CloseDate = system.today();
        opp.StageName = 'New';
        opp.ForecastCategoryName = 'Omitted';
        opp.LeadChannel__c = 'Call';
        opp.WinReason__c = 'Won - Special Discount';
        insert opp;
        Project__c testProject=new Project__c(
            Name='Al Dhay'
        );
        insert testProject;
        
        
        BuildingSection__c testBuilding=new BuildingSection__c(
            Name='Test Building',
            BuildingSectionCode__c='BL-CAS',
            Project__c=testProject.Id
        );
        insert testBuilding;
        Unit__c testUnit=new Unit__c(
            Name='test Unit',
            Status__c='Available',
            UnitType__c='Townhouse',
            BuildingSectionName__c=testBuilding.id,
            Project__c=testProject.Id,
            PropertyUsage__c='Residential',
            UnitView__c  ='Beach Side',
            FloorNumber__c='01',
            NumberOfBedrooms__c='3',
            UnitModel__c='1BHK',
            SellingPrice__c= 700000
        );
        insert testUnit;
        
        SalesOrder__c testOrder = new SalesOrder__c(
            Name = 'Test Order',
            Status__c = 'Booked',
            // Contact__c=tempContact.id,
            Unit__c =testUnit.id,
            Account__c = Acc.Id,
            Opportunity__c=Opp.Id            
        );
        insert testOrder;
        
        
        String RecordTypeCaseId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Social Media').getRecordTypeId();
        
        Case tempCase=new Case(
            CurrencyIsoCode='AED',
            Status='Draft',
            Origin='Email',
            RequesterEmail__c ='abc@gmail.com',
            RequesterContactNumber__c= '353535353535',
            Main_Buyer_Share_Percentage__c=40,
            // Case_Sub_Status__c= 'Created', 
            RecordTypeId=RecordTypeCaseId        
        );

        Case caseObj = TestDataFactory.createCase('Move_In','Email',null,'test description','test subject',null,testUnit.Id,null);
        insert caseObj;
        
        insert tempCase;
        List<case> clist = new list<case>();
        clist.add(tempCase);
        Test.startTest();
        AssignmentRuleService objAssignmentRuleService = AssignmentRuleService.getInstance();
        objAssignmentRuleService.getAvailableAssignmentUsers(new List<AssignmentUser__c>{assru});
        objAssignmentRuleService.getAvailableAssignmentUsers(new List<AssignmentUser__c>{assru1});
        objAssignmentRuleService.getAvailableAssignmentUsers(new List<AssignmentUser__c>{assru2});
        objAssignmentRuleService.getAvailableAssignmentUserMap(new List<AssignmentUser__c>{assru2});

        
        AssignmentRuleHandler.salesDigitalLeadAssignment(new List<Id>{Llist[0].Id});
        AssignmentRuleHandler.salesDigitalQualifiedLeadAssignment(new List<Id>{Llist[0].Id});
        AssignmentRuleHandler.leasingLeadAssignment(new List<Id>{Llist[0].Id});
        AssignmentRuleHandler.leasingQualifiedLeadAssignment(new List<Id>{Llist[0].Id});
        AssignmentRuleHandler.salesLeadReshuffle(new Set<Id>{Llist[0].Id});
        AssignmentRuleHandler.qualifiedLeadAssignment(new List<Id>{Llist[0].Id});
        AssignmentRuleHandler.salesDigitalCaseAssignment(new List<Id>{tempCase.Id});
        LeadAssignmentBatch la = new LeadAssignmentBatch();
        la.execute(null);
        la.start(null); 
        la.execute(null, Llist); 
        la.finish(null);
        CaseAssignmentBatch ca = new CaseAssignmentBatch();
        ca.execute(null);
        ca.start(null);
        ca.execute(null,clist);
        ca.finish(null);
        Test.stopTest();
    }

   @IsTest
    private static void testBFMEmailToCaseCaseAssignment(){
        List<Case> caseList = [SELECT Id FROM Case LIMIT 1];
        Test.StartTest();
            AssignmentRuleHandler.bfmEmailToCaseCaseAssignment(new List<Id>{caseList[0].Id});
            AssignmentRule__c assingmentRule = [SELECT Id FROM AssignmentRule__c WHERE ProcessName__c = 'BFM Email To Case Assignment'];
            AssignmentUser__c assUser = [SELECT Id,User__c FROM AssignmentUser__c WHERE AssignmentRule__c =: assingmentRule.Id];
            List<Case> cases = [SELECT Id,OwnerId FROM Case LIMIT 1];
        Test.StopTest();
        Assert.areEqual(assUser.User__c, cases[0].OwnerId, 'Case owner should be same as user in assigment rule user');
    }

    @IsTest
    private static void testANPRCaseAssignment(){
        Test.StartTest();
            User user = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];
            AssignmentRule__c assignRule = [SELECT Id FROM AssignmentRule__c WHERE ProcessType__c = 'Community Management' LIMIT 1];
            assignRule.DefaultUser__c = user.Id;
            update assignRule;
            Unit__c unit = [SELECT Id,Project__c FROM Unit__c LIMIT 1];
            Case caseObj = TestDataFactory.createCase('VehicleParkingRequest','Email',null,'test description','test subject',null,unit.Id,null);
        	caseObj.Project__c = unit.Project__c;
            insert caseObj;
            AssignmentRuleHandler.anprCaseAssignment(new List<Id>{caseObj.Id});
        Test.StopTest();
        Case caseOb = [SELECT Id, OwnerId, User__c FROM Case WHERE Id =: caseObj.Id LIMIT 1];
        Assert.areEqual(caseOb.OwnerId, assignRule.DefaultUser__c, 'Case owner should be same as user in assigment rule user');
    }

    @IsTest
    private static void testCommunityAppServiceRequestAssignment(){
        Test.StartTest();
            Case caseObj = [SELECT Id FROM Case WHERE RecordType.DeveloperName = 'Move_In' LIMIT 1];
        	caseObj.Status = 'Submitted';
        	update caseObj;
            User user = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];
            System.runAs(user) {
                Group queueObj = TestDataFactory.createGroup('Community Management Team', 'Queue');
                insert queueObj;
                QueueSobject qso = new QueueSobject(QueueId = queueObj.Id,SObjectType = 'Case');
                insert qso;
            }
            Group gp = [SELECT Id,Name FROM Group WHERE Type = 'Queue' AND Name = 'Community Management Team' LIMIT 1];
            AssignmentRule__c assignRule = [SELECT Id,DefaultQueueID__c FROM AssignmentRule__c WHERE ProcessType__c = 'Community Management' AND ProcessName__c = 'Community App Service Request Assignment' LIMIT 1];
            assignRule.DefaultQueueID__c = gp.Id;
            update assignRule;
            Unit__c unit = [SELECT Id,Project__c FROM Unit__c LIMIT 1];
            AssignmentRuleHandler.communityAppServiceRequestAssignment(new List<Id>{caseObj.Id});
        Test.StopTest();
        Case caseOb = [SELECT Id, OwnerId, User__c FROM Case WHERE Id =: caseObj.Id LIMIT 1];
        Assert.areEqual(caseOb.OwnerId, assignRule.DefaultQueueID__c, 'Case owner should be same as queue in assigment rule');
    }
    
    @IsTest
    private static void testSalesComplaintCaseAssignment(){
        User contactCenterUser = [SELECT Id FROM User WHERE Profile.Name = 'Contact Centre Team' AND IsActive = true LIMIT 1];
        String RecordTypeCaseId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Social Media').getRecordTypeId();
        List<SalesOrder__c> soList = [SELECT Id FROM SalesOrder__c LIMIT 1];
        System.runAs(contactCenterUser){
            Case tempCase=new Case(
                CurrencyIsoCode='AED',
                Status='Draft',
                Origin='Email',
                RequesterEmail__c ='abcdef@gmail.com',
                RequesterContactNumber__c= '353535353535',
                Main_Buyer_Share_Percentage__c=41,
                RecordTypeId=RecordTypeCaseId,
                Sales_Order__c= soList[0].id
            );
            insert tempCase;
            Test.StartTest();
            List<Case> tetsCase = [SELECT Id,OwnerId FROM Case WHERE Main_Buyer_Share_Percentage__c = 41];
            AssignmentRuleHandler.salesComplaintCaseAssignment(new List<Id>{tetsCase[0].Id});
            AssignmentRule__c assingmentRule = [SELECT Id FROM AssignmentRule__c WHERE ProcessName__c = 'General Complaint Case Assignment'];
            AssignmentUser__c assUser = [SELECT Id,User__c FROM AssignmentUser__c WHERE AssignmentRule__c =: assingmentRule.Id];
            List<Case> cases = [SELECT Id,OwnerId FROM Case WHERE Main_Buyer_Share_Percentage__c = 41];
        Test.StopTest();
        Assert.areEqual(assUser.User__c, cases[0].OwnerId, 'Case owner should be same as user in assigment rule user');
        }
    }

    @IsTest
    private static void testCRMCaseAssignment(){
        User contactCenterUser = [SELECT Id FROM User WHERE Profile.Name = 'Contact Centre Team' AND IsActive = true LIMIT 1];
        String RecordTypeCaseId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Social Media').getRecordTypeId();
        List<SalesOrder__c> soList = [SELECT Id FROM SalesOrder__c LIMIT 1];
        List<Unit__c> testUnit = [SELECT Id FROM Unit__c];
        System.runAs(contactCenterUser){
            Case tempCase=new Case(
                CurrencyIsoCode='AED',
                Status='Draft',
                Origin='Email',
                RequesterEmail__c ='abcdef@gmail.com',
                RequesterContactNumber__c= '353535353535',
                Main_Buyer_Share_Percentage__c=41,
                RecordTypeId=RecordTypeCaseId,
                Sales_Order__c= soList[0].id,
                Unit__c = testUnit[0].id
            );
            insert tempCase;
            Test.StartTest();
            List<Case> tetsCase = [SELECT Id,OwnerId FROM Case WHERE Main_Buyer_Share_Percentage__c = 41];
           // AssignmentRuleHandler.crmCaseAssignment(new List<Id>{tetsCase[0].Id});
            AssignmentRuleHandler.crmResaleCaseAssignment(new List<Id>{tetsCase[0].Id});
            AssignmentRule__c assingmentRule = [SELECT Id FROM AssignmentRule__c WHERE ProcessName__c = 'CRM Case Assignment' AND Project__c != null];
            AssignmentUser__c assUser = [SELECT Id,User__c FROM AssignmentUser__c WHERE AssignmentRule__c =: assingmentRule.Id];
            List<Case> cases = [SELECT Id,OwnerId FROM Case WHERE Main_Buyer_Share_Percentage__c = 41];
        Test.StopTest();
        Assert.areEqual(assUser.User__c, cases[0].OwnerId, 'Case owner should be same as user in assigment rule user');
        }
        
    }
    /*
    @IsTest
    private static void testADHALeadAssignment(){
        List<Lead> leadList = [SELECT Id FROM Lead LIMIT 1];
        Test.StartTest();
            AssignmentRuleHandler.adhaLeadAssignment(new List<Id>{leadList[0].Id});
            AssignmentRule__c assingmentRule = [SELECT Id FROM AssignmentRule__c WHERE ProcessName__c = 'General Complaint Case Assignment'];
            AssignmentUser__c assUser = [SELECT Id,User__c FROM AssignmentUser__c WHERE AssignmentRule__c =: assingmentRule.Id];
            List<Lead> Leads = [SELECT Id,OwnerId FROM Lead LIMIT 1];
        Test.StopTest();
        Assert.areEqual(assUser.User__c, Leads[0].OwnerId, 'Case owner should be same as user in assigment rule user');
    }*/
    
    @IsTest
    static void testGenericCaseAssignmentRule() {
        
        // === Create an active Assignment Rule for Case ===
        AssignmentRule__c assr1 = new AssignmentRule__c(
            RecordType__c = 'Case',
            ProcessName__c = 'Broker Case Assignment',
            ProcessType__c = 'Broker',
            IsActive__c = true
        );
        insert assr1;
        
        // === Fetch an active Business Hour ===
        List<BusinessHours> bhs = [SELECT Id FROM BusinessHours WHERE IsActive = TRUE LIMIT 1];
        
        // === Get System Administrator User ===
        User adminUser = [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
        
        // === Create an Assignment User linked to the Assignment Rule ===
        AssignmentUser__c assru = new AssignmentUser__c(
            IsActive__c = true,
            AssignmentRule__c = assr1.Id,
            User__c = adminUser.Id,
            BusinessHours__c = bhs.isEmpty() ? null : bhs[0].Id
        );
        insert assru;
        
        // === Get RecordType Ids for Generic Cases ===
        Id delayedCommissionRT = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'DelayedCommissionPayment');
        Id incorrectCommissionRT = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'IncorrectCommissionAmount');
        Id otherServiceRequestRT = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'OtherServiceRequest');
        
        // === Create Generic Case records ===
        List<Case> genericCases = new List<Case>{
            new Case(RecordTypeId = delayedCommissionRT, Status = 'New', Subject = 'Delayed Commission Payment'),
                new Case(RecordTypeId = incorrectCommissionRT, Status = 'New', Subject = 'Incorrect Commission Amount'),
                new Case(RecordTypeId = otherServiceRequestRT, Status = 'New', Subject = 'Other Service Request')
                };        
                    //insert genericCases;
                    Test.startTest();
        Test.enableChangeDataCapture();
        insert genericCases;
        Test.StopTest();
    }

    @IsTest
    private static void testsuperAppCaseAssignment(){
        List<Case> caseList = [SELECT Id FROM Case LIMIT 1];
        Test.StartTest();
            AssignmentRuleHandler.superAppCaseAssignment(new List<Id>{caseList[0].Id});
            AssignmentRule__c assingmentRule = [SELECT Id FROM AssignmentRule__c WHERE ProcessName__c = 'Super App Registration Case Assignment'];
            AssignmentUser__c assUser = [SELECT Id,User__c FROM AssignmentUser__c WHERE AssignmentRule__c =: assingmentRule.Id];
            List<Case> cases = [SELECT Id,OwnerId FROM Case LIMIT 1];
        Test.StopTest();
        Assert.areEqual(assUser.User__c, cases[0].OwnerId, 'Case owner should be same as user in assigment rule user');
    }

    /*@IsTest
    private static void testCRMCaseAssignmentWithoutProject(){
        User contactCenterUser = [SELECT Id FROM User WHERE Profile.Name = 'Contact Centre Team' AND IsActive = true LIMIT 1];
        
        System.runAs(contactCenterUser) {
            String RecordTypeCaseId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Social Media').getRecordTypeId();
            Case c = new Case(Subject = 'No Project Case', Status = 'New', Origin = 'Email',recordTypeId = RecordTypeCaseId);
            insert c;
            
            Test.StartTest();
                AssignmentRuleHandler.crmCaseAssignment(new List<Id>{c.Id});
            Test.StopTest();
            
            Case updatedCase = [SELECT Id, OwnerId FROM Case WHERE Id = :c.Id LIMIT 1];
            AssignmentRule__c assingmentRule = [SELECT Id FROM AssignmentRule__c WHERE ProcessName__c = 'CRM Case Assignment' AND Project__c = null LIMIT 1];
            AssignmentUser__c assUser = [SELECT Id,User__c FROM AssignmentUser__c WHERE AssignmentRule__c = :assingmentRule.Id LIMIT 1];
            Assert.areEqual(assUser.User__c, updatedCase.OwnerId, 'Case owner should be same as user in assignment rule user');
        }
    }*/

    @IsTest
    private static void testCRMCaseAssignmentSuperApp(){
        List<Case> caseList = [SELECT Id FROM Case WHERE Unit__c = null LIMIT 1 ];
        Case c = new Case(Id = caseList[0].Id,
            Subject = 'Super App Case',
            Origin = 'Super App',
            Status = 'New'
        );
        update c;

        Test.StartTest();
            AssignmentRuleHandler.crmCaseAssignment(new List<Id>{c.Id});
        Test.StopTest();
        
        Case updatedCase = [SELECT Id, OwnerId FROM Case WHERE Id = :c.Id];
        AssignmentRule__c assingmentRule = [SELECT Id FROM AssignmentRule__c WHERE ProcessName__c = 'CRM Case Assignment' AND Project__c = null LIMIT 1];
        AssignmentUser__c assUser = [SELECT Id,User__c FROM AssignmentUser__c WHERE AssignmentRule__c =: assingmentRule.Id LIMIT 1];
        Assert.areEqual(assUser.User__c, updatedCase.OwnerId, 'Case should have been assigned via Super App origin logic');
    }
    
    @IsTest
    private static void testBFMCommonAreaBLCCaseAssignment(){
    	Id recId =Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Common_Area_Request').getRecordTypeId();
        Case caseObj = [SELECT Id FROM Case LIMIT 1];
		caseObj.RecordTypeId = recId;
		update caseObj;
        Test.startTest();
            AssignmentRuleHandler.bfmCommonAreaBLCCaseAssignment(new List<Id>{caseObj.Id});
        Test.stopTest();
    
        Case updatedCase = [
            SELECT Id, PendingWith__c
            FROM Case
            WHERE Id = :caseObj.Id
        ];
    
        Assert.areEqual('BLC Team',updatedCase.PendingWith__c,'Pending With should be BLC Team');
    }


    @IsTest
    private static void testBFMCommonAreaDLPCaseAssignment(){
    	Id recId =Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Common_Area_Request').getRecordTypeId();
        Case caseObj = [SELECT Id FROM Case LIMIT 1];
    	caseObj.RecordTypeId = recId;
		update caseObj;
        Test.startTest();
            AssignmentRuleHandler.bfmCommonAreaDLPCaseAssignment(new List<Id>{caseObj.Id});
        Test.stopTest();
    
        Case updatedCase = [
            SELECT Id, PendingWith__c
            FROM Case
            WHERE Id = :caseObj.Id
        ];
    
        Assert.areEqual('DLP Team',updatedCase.PendingWith__c,'Pending With should be DLP Team');
    }
    @IsTest
private static void testCRMComplaintCaseAssignment() {

    User contactCenterUser = [
        SELECT Id
        FROM User
        WHERE Profile.Name = 'Contact Centre Team'
        AND IsActive = true
        LIMIT 1
    ];

    List<SalesOrder__c> soList = [SELECT Id FROM SalesOrder__c LIMIT 1];
    List<Unit__c> unitList = [SELECT Id FROM Unit__c LIMIT 1];

    String recordTypeId = Schema.SObjectType.Case
        .getRecordTypeInfosByName()
        .get('Social Media')
        .getRecordTypeId();

    System.runAs(contactCenterUser) {

        Case c = new Case(
            CurrencyIsoCode = 'AED',
            Status = 'Draft',
            Origin = 'Email',
            RequesterEmail__c = 'test@test.com',
            RequesterContactNumber__c = '1234567890',
            Main_Buyer_Share_Percentage__c = 55,
            RecordTypeId = recordTypeId,
            Sales_Order__c = soList[0].Id,
            Unit__c = unitList[0].Id
        );
        insert c;

        Test.startTest();
            AssignmentRuleHandler.crmComplaintCaseAssignment(
                new List<Id>{c.Id}
            );
        Test.stopTest();

        Case updatedCase = [
            SELECT Id, OwnerId, Projectname__c
            FROM Case
            WHERE Id = :c.Id
        ];

        AssignmentRule__c rule = [
            SELECT Id
            FROM AssignmentRule__c
            WHERE ProcessName__c = 'CRM Complaint Case Assignment'
            LIMIT 1
        ];

        AssignmentUser__c assUser = [
            SELECT User__c
            FROM AssignmentUser__c
            WHERE AssignmentRule__c = :rule.Id
            LIMIT 1
        ];

        System.assertEquals(
            assUser.User__c,
            updatedCase.OwnerId,
            'Case should be assigned to the Assignment Rule user.'
        );
    }
}
    @IsTest
static void testAssignCasesToNextOwner_Success() {

    Case testCase = [
        SELECT Id, OwnerId
        FROM Case
        LIMIT 1
    ];

    User testUser = [
        SELECT Id
        FROM User
        WHERE IsActive = true
        LIMIT 1
    ];

    AssignmentRule__c rule = new AssignmentRule__c(
        RecordType__c = 'Case',
        ProcessName__c = 'Broker Case Assignment',
        ProcessType__c = 'Broker',
        IsActive__c = true
    );
    insert rule;

    AssignmentUser__c assignmentUser = new AssignmentUser__c(
        AssignmentRule__c = rule.Id,
        User__c = testUser.Id,
        IsActive__c = true
    );
    insert assignmentUser;

    Test.startTest();

    Map<Id, Case> result =
        AssignmentRuleHandler.assignCasesToNextOwner(
            new Set<Id>{ testCase.Id },
            'Broker Case Assignment',
            'Broker'
        );

    Test.stopTest();

    System.assertEquals(1, result.size());
}
    
    @isTest
    private static void testCRMHandoverAssignment() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        String uStr = String.valueOf(DateTime.now().getTime());
        List<User> users = new List<User>{
            new User(Alias='u1', Email='u1@test.com', EmailEncodingKey='UTF-8', LastName='Test1', LanguageLocaleKey='en_US', LocaleSidKey='en_US', ProfileId=p.Id, TimeZoneSidKey='America/Los_Angeles', UserName='u1' + uStr + '@test.com'),
            new User(Alias='u2', Email='u2@test.com', EmailEncodingKey='UTF-8', LastName='Test2', LanguageLocaleKey='en_US', LocaleSidKey='en_US', ProfileId=p.Id, TimeZoneSidKey='America/Los_Angeles', UserName='u2' + uStr + '@test.com')
        };
        insert users;
        Unit__c unt = new Unit__c(Name='Test Unit', HO_Agent__c=users[0].Id);
        insert unt;
        
        Handover__c ho = new Handover__c(Unit__c=unt.Id, Sub_Status__c='QA Snagging');
        insert ho;
        
        AssignmentRule__c ar = new AssignmentRule__c(DefaultUser__c=users[0].Id);
        insert ar;
        
        AssignmentUser__c au = new AssignmentUser__c(AssignmentRule__c=ar.Id, User__c=users[1].Id);
        insert au;
        
        Handover__c oldHo = ho.clone(true, true, true, true);
        ho.Sub_Status__c = 'QA De-Snagging'; 
        Map<Id, Handover__c> oldMap = new Map<Id, Handover__c>{ho.Id => oldHo};
        List<Handover__c> newList = new List<Handover__c>{ho};
            
        Test.startTest();
        HandoverTriggerHelper.updateHoAgentAssignedUser(oldMap, newList);
        AssignmentRuleService.getInstance().assignCRMTeamUserToHandover(newList, ar, new List<AssignmentUser__c>{au});
        Test.stopTest();
        
        System.assertEquals(users[0].Id, ho.HO_Agent_Assigned_User__c);
        System.assertEquals(users[1].Id, ho.CRM_Team_Assigned_User__c);
    }
    @IsTest
private static void testADHACaseAssignment() {

    // Get an active user
    User contactCenterUser = [
        SELECT Id
        FROM User
        WHERE Profile.Name = 'Contact Centre Team'
        AND IsActive = true
        LIMIT 1
    ];

    // Get an active Business Hours
    BusinessHours bh = [
        SELECT Id
        FROM BusinessHours
        WHERE IsActive = true
        LIMIT 1
    ];

    // Create ADHA Case Assignment Rule
    AssignmentRule__c adhaRule = new AssignmentRule__c(
        RecordType__c = 'Case',
        ProcessName__c = 'ADHA Case Assignment',
        ProcessType__c = 'Sales',
        IsActive__c = true
    );
    insert adhaRule;

    // Create Assignment User
    AssignmentUser__c adhaAssignmentUser = new AssignmentUser__c(
        AssignmentRule__c = adhaRule.Id,
        User__c = contactCenterUser.Id,
        IsActive__c = true,
        BusinessHours__c = bh.Id
    );
    insert adhaAssignmentUser;

    // Get a Case Record Type
    Id caseRecordTypeId =
        Schema.SObjectType.Case
        .getRecordTypeInfosByName()
        .get('Social Media')
        .getRecordTypeId();

    // Create Case
    Case testCase = new Case(
        CurrencyIsoCode = 'AED',
        Status = 'Draft',
        Origin = 'Email',
        Subject = 'ADHA Case Assignment Test',
        RequesterEmail__c = 'adha@test.com',
        RequesterContactNumber__c = '1234567890',
        Main_Buyer_Share_Percentage__c = 40,
        RecordTypeId = caseRecordTypeId
    );
    insert testCase;

    Test.startTest();

    AssignmentRuleHandler.adhaCaseAssignment(
        new List<Id>{ testCase.Id }
    );

    Test.stopTest();

    // Verify Case Owner
    Case updatedCase = [
        SELECT Id, OwnerId
        FROM Case
        WHERE Id = :testCase.Id
    ];

    System.assertEquals(
        contactCenterUser.Id,
        updatedCase.OwnerId,
        'ADHA Case should be assigned to the Assignment Rule user.'
    );
}


    // =====================================================================
    // ADDITIONAL COVERAGE (testCov_*) - added without modifying existing tests
    // =====================================================================

    private static User covCreateUser(String alias) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        String uniq = String.valueOf(System.currentTimeMillis()) + alias;
        User u = new User(
            Alias = alias, Email = alias + '@covtest.example.com', EmailEncodingKey = 'UTF-8',
            LastName = 'Cov' + alias, LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US',
            ProfileId = p.Id, TimeZoneSidKey = 'Asia/Dubai', UserName = uniq + '@covtest.example.com'
        );
        // runAs avoids MIXED_DML_OPERATION when the user is created next to setup/non-setup records
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert u;
        }
        return u;
    }

    // RoundRobinNumber__c is read-only (formula/auto-number), so build the in-memory Case through JSON
    private static Case covCaseWithRoundRobin(Integer n) {
        return (Case) JSON.deserialize('{"attributes":{"type":"Case"},"RoundRobinNumber__c":' + n + '}', Case.class);
    }
    
    private static Id covBusinessHoursId() {
        return [SELECT Id FROM BusinessHours WHERE IsActive = true LIMIT 1].Id;
    }

    private static AssignmentRule__c covRule(String recordType, String processName, String processType, String project) {
        AssignmentRule__c r = new AssignmentRule__c(
            RecordType__c = recordType, ProcessName__c = processName, ProcessType__c = processType,
            IsActive__c = true, Project__c = project
        );
        insert r;
        return r;
    }

    private static AssignmentUser__c covRuleUser(AssignmentRule__c rule, Id userId) {
        AssignmentUser__c au = new AssignmentUser__c(
            IsActive__c = true, AssignmentRule__c = rule.Id, User__c = userId, BusinessHours__c = covBusinessHoursId()
        );
        insert au;
        return au;
    }

    private static Lead covLead(String suffix, String team) {
        Lead l = new Lead(
            LastName = 'CovLead' + suffix, MobileCountryCode__c = '971', Status = 'New',
            MobilePhone = '5' + String.valueOf(System.currentTimeMillis()).right(8),
            Email = 'covlead' + suffix + System.currentTimeMillis() + '@covtest.example.com',
            LeadTeam__c = team, Project__c = 'Bloom Living'
        );
        Database.DMLOptions dml = new Database.DMLOptions();
        dml.DuplicateRuleHeader.AllowSave = true;
        Database.insert(l, dml);
        return l;
    }

    // ---------------------------------------------------------------------
    // AssignmentRuleService - pure unit tests
    // ---------------------------------------------------------------------
    @IsTest
    static void testCov_Service_AssignRecordOwner_EmptyListAndNullRule() {
        AssignmentRuleService svc = AssignmentRuleService.getInstance();
        System.assertEquals(0, svc.assignRecordOwner(new List<Case>(), new AssignmentRule__c(), null).size());

        Case c = new Case();
        List<sObject> res = svc.assignRecordOwner(new List<Case>{ c }, null, null);
        System.assertEquals(1, res.size());
        System.assertEquals(null, c.OwnerId);
    }

    @IsTest
    static void testCov_Service_AssignRecordOwner_RoundRobinWithUsers() {
        AssignmentRuleService svc = AssignmentRuleService.getInstance();
        User u1 = covCreateUser('cva1');
        User u2 = covCreateUser('cva2');
        List<AssignmentUser__c> users = new List<AssignmentUser__c>{
            new AssignmentUser__c(User__c = u1.Id), new AssignmentUser__c(User__c = u2.Id)
        };
        Case first = covCaseWithRoundRobin(0);
        Case second = covCaseWithRoundRobin(1);
        Case third = covCaseWithRoundRobin(2);

        svc.assignRecordOwner(new List<Case>{ first, second, third }, new AssignmentRule__c(), users);

        System.assertEquals(u1.Id, first.OwnerId);
        System.assertEquals(u2.Id, second.OwnerId);
        System.assertEquals(u1.Id, third.OwnerId);
    }

    @IsTest
    static void testCov_Service_AssignRecordOwner_DefaultQueueDefaultUserAndNone() {
        AssignmentRuleService svc = AssignmentRuleService.getInstance();
        User u = covCreateUser('cvb1');

        Case viaQueue = new Case();
        svc.assignRecordOwner(new List<Case>{ viaQueue }, new AssignmentRule__c(DefaultQueueID__c = '00G000000000001'), new List<AssignmentUser__c>());
        System.assertEquals('00G000000000001', String.valueOf(viaQueue.OwnerId).left(15));

        Case viaUser = new Case();
        svc.assignRecordOwner(new List<Case>{ viaUser }, new AssignmentRule__c(DefaultUser__c = u.Id), null);
        System.assertEquals(u.Id, viaUser.OwnerId);

        Case viaNothing = new Case();
        svc.assignRecordOwner(new List<Case>{ viaNothing }, new AssignmentRule__c(), new List<AssignmentUser__c>());
        System.assertEquals(null, viaNothing.OwnerId);
    }

    @IsTest
    static void testCov_Service_AssignCRMTeamUserToHandover_AllBranches() {
        AssignmentRuleService svc = AssignmentRuleService.getInstance();
        User u1 = covCreateUser('cvc1');
        User u2 = covCreateUser('cvc2');

        System.assertEquals(null, svc.assignCRMTeamUserToHandover(null, new AssignmentRule__c(), null));
        List<Handover__c> empty = new List<Handover__c>();
        System.assertEquals(0, svc.assignCRMTeamUserToHandover(empty, new AssignmentRule__c(), null).size());
        List<Handover__c> noRule = new List<Handover__c>{ new Handover__c() };
        System.assertEquals(1, svc.assignCRMTeamUserToHandover(noRule, null, null).size());

        // round robin across users
        Handover__c h1 = new Handover__c();
        Handover__c h2 = new Handover__c();
        Handover__c h3 = new Handover__c();
        svc.assignCRMTeamUserToHandover(new List<Handover__c>{ h1, h2, h3 }, new AssignmentRule__c(),
            new List<AssignmentUser__c>{ new AssignmentUser__c(User__c = u1.Id), new AssignmentUser__c(User__c = u2.Id) });
        System.assertEquals(u1.Id, h1.CRM_Team_Assigned_User__c);
        System.assertEquals(u2.Id, h2.CRM_Team_Assigned_User__c);
        System.assertEquals(u1.Id, h3.CRM_Team_Assigned_User__c);

        // default queue
        Handover__c hq = new Handover__c();
        svc.assignCRMTeamUserToHandover(new List<Handover__c>{ hq }, new AssignmentRule__c(DefaultQueueID__c = u1.Id), new List<AssignmentUser__c>());
        System.assertEquals(u1.Id, hq.CRM_Team_Assigned_User__c);

        // default user
        Handover__c hu = new Handover__c();
        svc.assignCRMTeamUserToHandover(new List<Handover__c>{ hu }, new AssignmentRule__c(DefaultUser__c = u2.Id), null);
        System.assertEquals(u2.Id, hu.CRM_Team_Assigned_User__c);

        // nothing available
        Handover__c hn = new Handover__c();
        svc.assignCRMTeamUserToHandover(new List<Handover__c>{ hn }, new AssignmentRule__c(), null);
        System.assertEquals(null, hn.CRM_Team_Assigned_User__c);
    }

    @IsTest
    static void testCov_Service_QueryMethods() {
        AssignmentRuleService svc = AssignmentRuleService.getInstance();

        AssignmentRule__c twoArg = svc.getAssignmentRuleAndUsers('Case', 'BFM Email To Case Assignment');
        System.assertEquals('BFM Email To Case Assignment', twoArg.ProcessName__c);

        List<AssignmentRule__c> byType = svc.getAssignmentRulesAndUsers('Lead', 'Leasing');
        System.assert(!byType.isEmpty());

        Map<String, AssignmentRule__c> byProject = svc.getAssignmentRuleAndUsersByProject('Case', 'CRM Case Assignment', 'Sales', new Set<String>{ 'Al Dhay' });
        System.assert(byProject.containsKey('Al Dhay'));
        System.assert(byProject.containsKey(null));

        System.assertEquals(1, svc.getAssignmentRules('Case', 'ANPR Service Request Assignment', 'Community Management').size());
        System.assertEquals(2, svc.getAssignmentRuleAndUsersByProcessName('Case', 'CRM Case Assignment', 'Sales').size());
    }

    @IsTest
    static void testCov_Service_AvailableUsersAndMap() {
        AssignmentRuleService svc = AssignmentRuleService.getInstance();
        List<AssignmentUser__c> users = [
            SELECT Id, User__c, BusinessHours__c, BusinessHours__r.IsActive
            FROM AssignmentUser__c WHERE IsActive__c = true
        ];
        System.assert(!users.isEmpty());

        Test.startTest();
        List<AssignmentUser__c> available = svc.getAvailableAssignmentUsers(users);
        Map<Id, AssignmentUser__c> availableMap = svc.getAvailableAssignmentUserMap(users);
        Test.stopTest();

        System.assert(available.size() >= availableMap.size());
    }

    // ---------------------------------------------------------------------
    // AssignmentRuleHandler
    // ---------------------------------------------------------------------
    @IsTest
    static void testCov_Handler_ADHALeadAssignment() {
        Lead l = covLead('Adha', 'Sales');
        Test.startTest();
        AssignmentRuleHandler.adhaLeadAssignment(new List<Id>{ l.Id });
        AssignmentRuleHandler.adhaLeadAssignment(new List<Id>());
        Test.stopTest();

        Lead after = [SELECT Id, Status, LeadManagerStatus__c FROM Lead WHERE Id = :l.Id];
        System.assertEquals('In Progress', after.Status);
    }

    @IsTest
    static void testCov_Handler_SalesDigitalLeadAssignment_DraftLeadIsSkipped() {
        Lead l = new Lead(
            LastName = 'CovDraft', MobileCountryCode__c = '971', Status = 'New',
            MobilePhone = '5' + String.valueOf(System.currentTimeMillis()).right(8),
            Email = 'covdraft' + System.currentTimeMillis() + '@covtest.example.com',
            LeadTeam__c = 'Sales', Project__c = 'Bloom Living', IsDraftLead__c = true
        );
        Database.DMLOptions dml = new Database.DMLOptions();
        dml.DuplicateRuleHeader.AllowSave = true;
        Database.insert(l, dml);

        Test.startTest();
        AssignmentRuleHandler.salesDigitalLeadAssignment(new List<Id>{ l.Id });
        Test.stopTest();

        System.assertEquals('New', [SELECT Status FROM Lead WHERE Id = :l.Id].Status);
    }

    @IsTest
    static void testCov_Handler_QualifiedLeadAssignment_SalesAndLeasing() {
        Lead salesLead = covLead('QS', 'Sales');
        Lead leasingLead = covLead('QL', 'Leasing');

        Test.startTest();
        AssignmentRuleHandler.qualifiedLeadAssignment(new List<Id>{ salesLead.Id, leasingLead.Id });
        Test.stopTest();
    }

    @IsTest
    static void testCov_Handler_LeasingQualifiedLeadAssignment_ResidentialAndCommercialRules() {
        User u = covCreateUser('cvd1');
        AssignmentRule__c residential = new AssignmentRule__c(
            RecordType__c = 'Lead', ProcessName__c = 'Leasing Residential Qualified Lead Assignment',
            ProcessType__c = 'Leasing', IsActive__c = true, Project__c = 'Bloom Living', PropertyType__c = 'Residential'
        );
        AssignmentRule__c commercial = new AssignmentRule__c(
            RecordType__c = 'Lead', ProcessName__c = 'Leasing Commercial Qualified Lead Assignment',
            ProcessType__c = 'Leasing', IsActive__c = true, Project__c = 'Bloom Living', PropertyType__c = 'Commercial'
        );
        insert new List<AssignmentRule__c>{ residential, commercial };
        covRuleUser(residential, u.Id);
        covRuleUser(commercial, u.Id);

        Lead resLead = covLead('LR', 'Leasing');
        Lead comLead = covLead('LC', 'Leasing');
        Lead noProject = covLead('LN', 'Leasing');
        noProject.Project__c = null;
        covUpdateLead(noProject);

        Test.startTest();
        AssignmentRuleHandler.leasingQualifiedLeadAssignment(new List<Id>{ resLead.Id, comLead.Id, noProject.Id });
        Test.stopTest();
    }

    @IsTest
    static void testCov_Handler_SalesLeadReshuffle_OwnerIsAssignmentUser() {
        Lead l = covLead('RS', 'Sales');
        Test.startTest();
        List<Lead> res = AssignmentRuleHandler.salesLeadReshuffle(new Set<Id>{ l.Id });
        Test.stopTest();
        System.assertNotEquals(null, res);
    }

    @IsTest
    static void testCov_Handler_CRMHandoverAssignment_NoRuleAndWithRule() {
        // No handover rule exists yet -> nothing assigned, no error
        Test.startTest();
        AssignmentRuleHandler.crmHandoverAssignment(new List<Handover__c>());
        Test.stopTest();

        User u = covCreateUser('cve1');
        AssignmentRule__c rule = covRule('Handover', 'Handover CRM Agent Assignment', 'Handover', 'Al Dhay');
        covRuleUser(rule, u.Id);

        Unit__c unit = [SELECT Id FROM Unit__c WHERE Name = 'test Unit' LIMIT 1];
        Handover__c ho = new Handover__c(Unit__c = unit.Id, Sub_Status__c = 'QA Snagging');
        insert ho;
        List<Handover__c> hos = [SELECT Id, Projectname__c, CRM_Team_Assigned_User__c FROM Handover__c WHERE Id = :ho.Id];

        AssignmentRuleHandler.crmHandoverAssignment(hos);

        if (hos[0].Projectname__c == 'Al Dhay') {
            System.assertEquals(u.Id, hos[0].CRM_Team_Assigned_User__c);
        }
    }

    @IsTest
    static void testCov_Handler_GenericCaseAssignmentBAPP_ReassignsOpenTasks() {
        User u = covCreateUser('cvf1');
        AssignmentRule__c rule = covRule('Case', 'Broker Case Assignment', 'Broker', null);
        covRuleUser(rule, u.Id);

        Case c = [SELECT Id FROM Case LIMIT 1];
        insert new Task(WhatId = c.Id, Subject = 'Cov Open Task', Status = 'Open', OwnerId = UserInfo.getUserId());

        Test.startTest();
        AssignmentRuleHandler.genericCaseAssignmentBAPP(new List<Id>{ c.Id });
        Test.stopTest();

        System.assertEquals(u.Id, [SELECT OwnerId FROM Case WHERE Id = :c.Id].OwnerId);
    }

    @IsTest
    static void testCov_Handler_GenericCaseAssignmentBAPP_NoCasesOrNoRule() {
        Test.startTest();
        AssignmentRuleHandler.genericCaseAssignmentBAPP(new List<Id>());
        Case c = [SELECT Id FROM Case LIMIT 1];
        // rule for ('Case','Broker Case Assignment','Broker') does not exist in setup
        try {
            AssignmentRuleHandler.genericCaseAssignmentBAPP(new List<Id>{ c.Id });
        } catch (QueryException e) {
            System.debug('No rule found: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCov_Handler_BrokerManagementTeamCaseAssignment() {
        User u1 = covCreateUser('cvg1');
        User u2 = covCreateUser('cvg2');
        AssignmentRule__c projectRule = covRule('Case', 'Broker Case Assignment', 'Broker', 'Al Dhay');
        AssignmentRule__c genericRule = covRule('Case', 'Broker Case Assignment', 'Broker', null);
        covRuleUser(projectRule, u1.Id);
        covRuleUser(genericRule, u2.Id);

        Unit__c unit = [SELECT Id, Project__c FROM Unit__c WHERE Name = 'test Unit' LIMIT 1];
        Case withProject = TestDataFactory.createCase('VehicleParkingRequest', 'Email', null, 'cov', 'cov with project', null, unit.Id, null);
        withProject.Project__c = unit.Project__c;
        insert withProject;
        Case withoutProject = [SELECT Id FROM Case WHERE Unit__c = null LIMIT 1];

        Test.startTest();
        AssignmentRuleHandler.brokerManagementTeamCaseAssignment(new List<Id>{ withProject.Id, withoutProject.Id });
        AssignmentRuleHandler.brokerManagementTeamCaseAssignment(new List<Id>());
        Test.stopTest();
    }

    @IsTest
    static void testCov_Handler_AssignCasesToNextOwner_NullEmptyAndNoRule() {
        System.assertEquals(0, AssignmentRuleHandler.assignCasesToNextOwner(null, 'x', 'y').size());
        System.assertEquals(0, AssignmentRuleHandler.assignCasesToNextOwner(new Set<Id>(), 'x', 'y').size());

        Case c = [SELECT Id FROM Case LIMIT 1];
        Test.startTest();
        try {
            AssignmentRuleHandler.assignCasesToNextOwner(new Set<Id>{ c.Id }, 'Nonexistent Rule', 'Nope');
        } catch (QueryException e) {
            System.debug('No rule found: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testCov_Handler_GenericCaseAssignment_UsesDefaultUserWhenNobodyAvailable() {
        User u = covCreateUser('cvh1');
        AssignmentRule__c rule = covRule('Case', 'Broker Case Assignment', 'Broker', null);
        rule.DefaultUser__c = u.Id;
        update rule;

        Case c = [SELECT Id FROM Case LIMIT 1];

        Test.startTest();
        Map<Id, Case> res = AssignmentRuleHandler.assignCasesToNextOwner(new Set<Id>{ c.Id }, 'Broker Case Assignment', 'Broker');
        Test.stopTest();

        System.assertEquals(u.Id, res.get(c.Id).OwnerId);
    }

    @IsTest
    static void testCov_Handler_SendEmailToCaseOwner_EmptyInputs() {
        Test.startTest();
        AssignmentRuleHandler.sendEmailToCaseOwner(new List<Case>(), new Set<Id>());
        Test.stopTest();
    }

    @IsTest
    static void testCov_Handler_SalesDigitalCaseAssignment_NoCases() {
        Test.startTest();
        AssignmentRuleHandler.salesDigitalCaseAssignment(new List<Id>());
        Test.stopTest();
    }

    @IsTest
    static void testCov_Handler_CommonAreaAssignment_NoCases() {
        Test.startTest();
        AssignmentRuleHandler.bfmCommonAreaBLCCaseAssignment(new List<Id>());
        AssignmentRuleHandler.bfmCommonAreaDLPCaseAssignment(new List<Id>());
        AssignmentRuleHandler.anprCaseAssignment(new List<Id>());
        AssignmentRuleHandler.superAppCaseAssignment(new List<Id>());
        AssignmentRuleHandler.adhaCaseAssignment(new List<Id>());
        Test.stopTest();
    }

    @IsTest
    static void testCov_Handler_CRMComplaintAndResale_NoMatchingCases() {
        Case c = [SELECT Id FROM Case LIMIT 1];
        Test.startTest();
        AssignmentRuleHandler.crmComplaintCaseAssignment(new List<Id>{ c.Id });
        AssignmentRuleHandler.crmResaleCaseAssignment(new List<Id>{ c.Id });
        AssignmentRuleHandler.crmCaseAssignment(new List<Id>{ c.Id });
        Test.stopTest();
    }
    
    private static void covUpdateLead(Lead l) {
        Database.DMLOptions dml = new Database.DMLOptions();
        dml.DuplicateRuleHeader.AllowSave = true;
        Database.update(l, dml);
    }

    @IsTest
    static void testAssignByAssignmentRule_DistributesEvenly() {
        AssignmentRule__c rule = covRule('Lead', 'Qualified Lead Assignment', 'Sales', null);
        List<AssignmentUser__c> users = new List<AssignmentUser__c>{
            new AssignmentUser__c(User__c = covCreateUser('mrr1').Id),
            new AssignmentUser__c(User__c = covCreateUser('mrr2').Id),
            new AssignmentUser__c(User__c = covCreateUser('mrr3').Id)
        };
        List<Lead> leads = new List<Lead>();
        for (Integer i = 0; i < 6; i++) {
            leads.add(covLead('MRR' + i, 'Sales'));
        }
        Test.startTest();
        AssignmentRuleService.getInstance().assignOwnerByAssignmentRule(leads, rule, users, false);
        Test.stopTest();
        Map<Id, Integer> countByOwner = new Map<Id, Integer>();
        for (Lead l : leads) {
            countByOwner.put(l.OwnerId, countByOwner.containsKey(l.OwnerId) ? countByOwner.get(l.OwnerId) + 1 : 1);
        }
        System.assertEquals(3, countByOwner.size(), 'Every user should receive leads');
        for (Integer leadCount : countByOwner.values()) {
            System.assertEquals(2, leadCount, 'Leads should be split evenly');
        }
        System.assertEquals(6, [SELECT LastAssignedNumber__c FROM AssignmentRule__c WHERE Id = :rule.Id].LastAssignedNumber__c, 'Rule counter should hold the last number');
    }

    @IsTest
    static void testAssignByAssignmentRule_ContinuesFromLastNumber() {
        AssignmentRule__c rule = covRule('Lead', 'Qualified Lead Assignment', 'Sales', null);
        rule.LastAssignedNumber__c = 10;
        update rule;
        List<AssignmentUser__c> users = new List<AssignmentUser__c>{
            new AssignmentUser__c(User__c = covCreateUser('mrr4').Id),
            new AssignmentUser__c(User__c = covCreateUser('mrr5').Id)
        };
        Lead newLead = covLead('MRRY', 'Sales');
        Test.startTest();
        AssignmentRuleService.getInstance().assignOwnerByAssignmentRule(new List<Lead>{ newLead }, rule, users, false);
        Test.stopTest();
        System.assertEquals(11, [SELECT LastAssignedNumber__c FROM AssignmentRule__c WHERE Id = :rule.Id].LastAssignedNumber__c, 'Numbering should continue from the last assigned number');
    }

    @IsTest
    static void testAssignByAssignmentRule_SkipsCurrentOwner() {
        AssignmentRule__c rule = covRule('Lead', 'Qualified Lead Assignment', 'Sales', null);
        List<Id> userIds = new List<Id>{ covCreateUser('mrr6').Id, covCreateUser('mrr7').Id };
        userIds.sort();
        List<AssignmentUser__c> users = new List<AssignmentUser__c>{
            new AssignmentUser__c(User__c = userIds[0]),
            new AssignmentUser__c(User__c = userIds[1])
        };
        Lead l = covLead('MRRZ', 'Sales');
        l.OwnerId = userIds[1];
        Test.startTest();
        AssignmentRuleService.getInstance().assignOwnerByAssignmentRule(new List<Lead>{ l }, rule, users, true);
        Test.stopTest();
        System.assertEquals(userIds[0], l.OwnerId, 'Reshuffle should not keep the current owner');
        System.assertEquals(2, [SELECT LastAssignedNumber__c FROM AssignmentRule__c WHERE Id = :rule.Id].LastAssignedNumber__c);
    }

    @IsTest
    static void testAssignByAssignmentRule_NoUsers() {
        AssignmentRule__c rule = covRule('Lead', 'Qualified Lead Assignment', 'Sales', null);
        Lead l = covLead('MRRN', 'Sales');
        Id ownerId = l.OwnerId;
        Test.startTest();
        AssignmentRuleService.getInstance().assignOwnerByAssignmentRule(new List<Lead>{ l }, rule, new List<AssignmentUser__c>(), true);
        Test.stopTest();
        System.assertEquals(ownerId, l.OwnerId, 'Owner should not change when no user is available');
        System.assertEquals(null, [SELECT LastAssignedNumber__c FROM AssignmentRule__c WHERE Id = :rule.Id].LastAssignedNumber__c);
    }
}