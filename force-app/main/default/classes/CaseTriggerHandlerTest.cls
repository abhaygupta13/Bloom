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
        Test.stopTest();
    }
    
    private static Account createAccount(String name) {
        Account acc = new Account(
            Name = name
        );
        insert acc;
        return acc;
    }
    
    private static Contact createContact(
        Account acc,
        String role,
        Boolean isActive,
        String lastName,
        String email
    ) {
        Contact con = new Contact(
            LastName = lastName,
            AccountId = acc.Id,
            BrokerContactRole__c = role,
            IsActive__c = isActive,
            Email = email,
            RecordTypeId = Utility.getRecordTypeIdByDevName(
                Contact.SObjectType, 'Broker'
            )
        );
        insert con;
        return con;
    }
    
    private static Case createValidCase(
        String status,
        String approvalStatus,
        String step
    ) {
        Account acc = createAccount('Test Broker Agency');
        createContact(acc, 'Admin', true, 'Admin Contact', 'conAdmin@invalid.com');
        ServiceCatalog__c catalog = new ServiceCatalog__c(
            Name = 'Service-Request-Broker-Agency-Details-Update',
            RecordTypeDevName__c = 'BrokerAgencyDetailsUpdate',
            Type__c = 'Service Request',
            Category__c = 'Broker Service Request',
            SubCategory__c = 'Broker Agency Details Update'
        );
        insert catalog;

        List<ServiceAction__c> actions = new List<ServiceAction__c>{
            new ServiceAction__c(
                Name = 'Broker Management Team Task',
                ServiceCatalog__c = catalog.Id,
                TaskType__c = 'Broker Agency Details Update',
                TaskSubType__c = 'Broker Management Team Task',
                TaskSubject__c = 'Broker Management Team Task',
                Department__c = 'Broker Management',
                Due_in_days__c = 1,
                Order__c = 1
            ),
            new ServiceAction__c(
                Name = 'Legal Team Task',
                ServiceCatalog__c = catalog.Id,
                TaskType__c = 'Broker Agency Details Update',
                TaskSubType__c = 'Legal Team Task',
                TaskSubject__c = 'Legal Team Task',
                Department__c = 'Legal',
                Due_in_days__c = 2,
                Order__c = 2
            ),
            new ServiceAction__c(
                Name = 'Broker Management Team Task Final',
                ServiceCatalog__c = catalog.Id,
                TaskType__c = 'Broker Agency Details Update',
                TaskSubType__c = 'Broker Management Team Task',
                TaskSubject__c = 'Broker Management Team Task',
                Department__c = 'Broker Management',
                Due_in_days__c = 2,
                Order__c = 3,
                FinalTask__c = true
            )
        };
        insert actions;
        
        ServiceCatalog__c sc = [
            SELECT Id
            FROM ServiceCatalog__c
            WHERE SubCategory__c = 'Broker Agency Details Update'
            LIMIT 1
        ];

        Contact con = [
            SELECT Id
            FROM Contact
            WHERE BrokerContactRole__c = 'Admin'
            LIMIT 1
        ];

        Case c = new Case(
            AccountId = acc.Id,
            ContactId = con.Id,
            Status = status,
            ApprovalStatus__c = approvalStatus,
            Step__c = step,
            ServiceCatalog__c = sc.Id,
            Subject = 'Broker Agency Details Update',
            CaseType__c = 'Service Request'
        );
        return c;
    }
    
    @isTest
    public static void testAfterUpdate() {
        Case c = createValidCase('New', 'Approved', '1');
        c.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'BrokerAgentRegistrationAndUpdate');
        c.TypeofEstablishment__c = 'Domestic';
        insert c;
        
        c.SubType__c = 'Broker New Agent Registration';
        update c;
    }
    
    @isTest
    public static void testAfterUpdate2() {
        Case c = createValidCase('New', 'Draft', '1');
        c.RecordTypeId = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'BrokerAgencyDetailsUpdate');
        c.TypeofEstablishment__c = 'Domestic';
        insert c;
        
        c.SubType__c = 'Broker New Agent Registration';
        c.ApprovalStatus__c = 'Approved';
        update c;
    }
}