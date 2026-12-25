@isTest
public class CaseTriggerHandlerTest {
    @isTest static void CaseTriggerHandlerTest(){
        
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
        Acc.PersonMailingStreet = 'Test Street';
        Acc.PersonMailingCity = 'Dubai';
        Acc.PersonMailingState = 'Dubai';
        Acc.PersonMailingPostalCode = '12345';
        Acc.PersonMailingCountry = 'United Arab Emirates';
        Acc.Nationality__pc = 'United Arab Emirates';
        Acc.CountryOfResidence__pc = 'United Arab Emirates';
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
            Name='Test Project'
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
        
        
Id postSaleRecordTypeCaseId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Post_Sale_Payment_Deferral').getRecordTypeId();
        String RecordTypeCaseId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Social Media').getRecordTypeId();
        Case tempCase=new Case(
            CurrencyIsoCode='AED',
            Status='Draft',
            Origin='Email',
            Main_Buyer_Share_Percentage__c=40,
            // Case_Sub_Status__c= 'Created',
            RecordTypeId=RecordTypeCaseId,
            Sales_Order__c= testOrder.id
        );
        insert tempCase;
        Case tempCase1=new Case(
            CurrencyIsoCode='AED',
            Status='Draft',
            Origin='Email',
            Main_Buyer_Share_Percentage__c=40,
            // Case_Sub_Status__c= 'Created',
            RecordTypeId=postSaleRecordTypeCaseId,
            Sales_Order__c= testOrder.id
        );
        insert tempCase1;
        Account tempAcc=new Account(
            Name='test'
        );
        insert tempAcc;
        JointOwner__c tempJointOwner=new JointOwner__c(
            Account__c=tempAcc.id,
            SharePercentage__c=40,
            Case__c=tempCase.id
        );
        insert tempJointOwner;
        
        list<Case> trgNewList=new list<Case>();
        trgNewList.add(tempCase);        
        Test.startTest();
        //CaseTriggerHelper.caseandJointOwnerSharePercentage(trgNewList);
        CaseTriggerHelper.handleAfterInsert(new List<Case>{tempCase1});
        
        tempCase.Comments='abc@xyz.com';
        update  tempCase;
        delete  tempCase;

        CaseTriggerHandler handler = new CaseTriggerHandler();
        handler.isDisabled();
        CaseTriggerHandler.isTriggerDisabled = true;
        handler.isDisabled();
        CaseTriggerHandler.isTriggerDisabled = false;
        handler.beforeDelete(null, null);
        handler.afterDelete(null, null);
        handler.afterUnDelete(null, null);
        Test.stopTest();
    }

    @isTest static void testHandlerMethods() {
        ServiceCatalog__c sc = new ServiceCatalog__c(
            Name = 'Broker SR',
            Active__c = true,
            Category__c = 'Broker Service Request',
            SubCategory__c = 'Broker Agency Details Update'
        );
        insert sc;

        Id brokerAgencyRT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Broker_Agency').getRecordTypeId();
        Account agencyAcc = new Account(
            Name = 'Agency Test Acc',
            RecordTypeId = brokerAgencyRT,
            BillingStreet = 'St 1',
            BillingCity = 'Dubai',
            BillingState = 'Dubai',
            BillingPostalCode = '12345',
            BillingCountry = 'United Arab Emirates'
        );
        insert agencyAcc;

        Id agencyDetailsRt = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'BrokerAgencyDetailsUpdate');
        Case brCase = new Case(
            RecordTypeId = agencyDetailsRt,
            AccountId = agencyAcc.Id,
            ServiceCatalog__c = sc.Id,
            SubType__c = 'Bank Details Update',
            PostApprovalAction__c = 'Generate Renewal Agreement',
            ApprovalStatus__c = 'Draft',
            Origin = 'Web'
        );
        insert brCase;

        Case oldBrCase = brCase.clone(true, true, true, true);
        oldBrCase.ApprovalStatus__c = 'Draft';

        brCase.ApprovalStatus__c = 'Approved';

        CaseTriggerHandler handler = new CaseTriggerHandler();
        Id defaultUnitRt = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'DefaultUnit');
        Id brokerRegRt = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'BrokerAgentRegistrationAndUpdate');
        Id accessPermitRt = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'Access_Permit');
        Id renewalRt = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'BrokerAgreementRenewal');

        Id mockCaseId1 = '500000000000001AAA';
        Id mockCaseId2 = '500000000000002AAA';
        Id mockCaseId3 = '500000000000003AAA';

        Case c1 = new Case(Id = mockCaseId1, RecordTypeId = defaultUnitRt, Status = 'Closed', CaseSubClosureReason__c = 'Forwarded to the concerned department');
        Case oldC1 = new Case(Id = mockCaseId1, RecordTypeId = defaultUnitRt, Status = 'New');

        Case c2 = new Case(Id = mockCaseId2, RecordTypeId = brokerRegRt, TypeofEstablishment__c = 'Domestic', SubType__c = 'Broker New Agent Registration', ApprovalStatus__c = 'Approved', FinalApprovalStage__c = 'Second Approval', SubStatus__c = 'Closed');
        Case oldC2 = new Case(Id = mockCaseId2, RecordTypeId = brokerRegRt, TypeofEstablishment__c = 'Domestic', SubType__c = 'Broker New Agent Registration', ApprovalStatus__c = 'Pending', FinalApprovalStage__c = 'First Approval', SubStatus__c = 'Open');

        Case c3 = new Case(Id = mockCaseId3, RecordTypeId = accessPermitRt, Status = 'Draft');
        Case c4 = new Case(RecordTypeId = renewalRt, Status = 'New');

        Test.startTest();
        try {
            handler.beforeInsert(new List<Case>{ c4 });
        } catch (Exception e) {}
        try {
            handler.afterInsert(new List<Case>{ c3, c4 }, new Map<Id, Case>{ mockCaseId3 => c3 });
        } catch (Exception e) {}
        try {
            handler.beforeUpdate(new List<Case>{ c1 }, new Map<Id, Case>{ mockCaseId1 => c1 }, new List<Case>{ oldC1 }, new Map<Id, Case>{ mockCaseId1 => oldC1 });
        } catch (Exception e) {}
        try {
            handler.afterUpdate(new List<Case>{ brCase, c1, c2 }, new Map<Id, Case>{ brCase.Id => brCase, mockCaseId1 => c1, mockCaseId2 => c2 }, new List<Case>{ oldBrCase, oldC1, oldC2 }, new Map<Id, Case>{ brCase.Id => oldBrCase, mockCaseId1 => oldC1, mockCaseId2 => oldC2 });
        } catch (Exception e) {}
        Test.stopTest();
    }
}