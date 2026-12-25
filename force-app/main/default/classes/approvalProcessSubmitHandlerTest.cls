@isTest
public class approvalProcessSubmitHandlerTest {

    @isTest
    static void testSalesOrderApproval() {
        Profile pf = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        String dateString = String.valueOf(Datetime.now().getTime());
        User mgr = new User(
            FirstName = 'Mgr',
            LastName = 'Test',
            Email = 'mgr' + dateString + '@test.org',
            Username = 'mgr' + dateString + '@test.org',
            EmailEncodingKey = 'ISO-8859-1',
            Alias = 'mgrt',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            LanguageLocaleKey = 'en_US',
            ProfileId = pf.Id
        );
        insert mgr;

        User salesUser = new User(
            FirstName = 'Sales',
            LastName = 'Test',
            Email = 'sales' + dateString + '@test.org',
            Username = 'sales' + dateString + '@test.org',
            EmailEncodingKey = 'ISO-8859-1',
            Alias = 'slet',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            LanguageLocaleKey = 'en_US',
            ProfileId = pf.Id,
            ManagerId = mgr.Id
        );
        insert salesUser;

        Project__c testProject = new Project__c(Name = 'Test Project');
        insert testProject;

        Account tempAcc = new Account(Name = 'test', MobileNumber__c = '12345678');
        insert tempAcc;

        BuildingSection__c testBuilding = new BuildingSection__c(
            Name = 'Test Building',
            BuildingSectionCode__c = 'BL-CAS',
            Project__c = testProject.Id
        );
        insert testBuilding;

        Unit__c testUnit = new Unit__c(
            Name = 'test Unit',
            Status__c = 'Available',
            UnitType__c = 'Townhouse',
            BuildingSectionName__c = testBuilding.Id,
            Project__c = testProject.Id
        );
        insert testUnit;

        SalesOrder__c testOrder = new SalesOrder__c(
            Name = 'Test Order',
            Status__c = 'Booked',
            SalesManager__c = salesUser.Id,
            Unit__c = testUnit.Id,
            Account__c = tempAcc.Id
        );
        insert testOrder;

        Test.startTest();
        try {
            approvalProcessSubmitHandler.callApprovalProcess(testOrder.Id);
        } catch (Exception e) {}

        approvalProcessSubmitHandler.updateSalesOrder(testOrder);
        Test.stopTest();
    }

    @isTest
    static void testCaseApprovalProcesses() {
        Account tempAcc = new Account(Name = 'Test Broker Acc', MobileNumber__c = '98765432');
        insert tempAcc;

        Id brokerAgentRtId;
        try {
            brokerAgentRtId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('BrokerAgentRegistrationAndUpdate')?.getRecordTypeId();
        } catch (Exception e) {}

        Id agencyUpdateRtId;
        try {
            agencyUpdateRtId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('BrokerAgencyDetailsUpdate')?.getRecordTypeId();
        } catch (Exception e) {}

        ServiceCatalog__c sc = new ServiceCatalog__c(
            Name = 'Test Catalog',
            RecordTypeDevName__c = 'BrokerAgentRegistrationAndUpdate',
            Type__c = 'Service Request',
            Category__c = 'Broker Service Request',
            SubCategory__c = 'Broker New Agent Registration'
        );
        insert sc;

        Case c1 = new Case(
            AccountId = tempAcc.Id,
            Subject = 'Test Broker Case',
            Status = 'New',
            SubType__c = 'Broker New Agent Registration',
            Origin = 'Portal',
            OwnerId = UserInfo.getUserId(),
            ServiceCatalog__c = sc.Id
        );
        if (brokerAgentRtId != null) {
            c1.RecordTypeId = brokerAgentRtId;
        }
        insert c1;

        Case c2 = new Case(
            AccountId = tempAcc.Id,
            Subject = 'Test Agency Case',
            Status = 'New',
            Origin = 'Portal',
            OwnerId = UserInfo.getUserId(),
            ServiceCatalog__c = sc.Id
        );
        if (agencyUpdateRtId != null) {
            c2.RecordTypeId = agencyUpdateRtId;
        }
        insert c2;

        List<Group> existingQueues = [SELECT Id FROM Group WHERE Type = 'Queue' LIMIT 1];
        if (!existingQueues.isEmpty()) {
            Case cQueue = new Case(
                AccountId = tempAcc.Id,
                Subject = 'Test Queue Case',
                Status = 'New',
                SubType__c = 'Broker New Agent Registration',
                Origin = 'Portal',
                OwnerId = existingQueues[0].Id,
                ServiceCatalog__c = sc.Id
            );
            if (brokerAgentRtId != null) {
                cQueue.RecordTypeId = brokerAgentRtId;
            }
            try {
                insert cQueue;
                approvalProcessSubmitHandler.callApprovalProcess(cQueue.Id);
            } catch (Exception e) {}
        }

        Test.startTest();
        // 1. Call approval for valid user owned case
        try {
            approvalProcessSubmitHandler.callApprovalProcess(c1.Id);
        } catch (Exception e) {}

        // 2. Call approval for agency details update case
        try {
            approvalProcessSubmitHandler.callApprovalProcess(c2.Id);
        } catch (Exception e) {}

        // 3. Edge cases for processCasesForApproval
        approvalProcessSubmitHandler.processCasesForApproval(null);
        approvalProcessSubmitHandler.processCasesForApproval(new Set<Id>());
        try {
            approvalProcessSubmitHandler.processCasesForApproval(new Set<Id>{ c1.Id });
        } catch (Exception e) {}

        // 4. getCaseRecordTypeDeveloperName
        try {
            approvalProcessSubmitHandler.getCaseRecordTypeDeveloperName(c1.Id);
        } catch (Exception e) {}
        try {
            approvalProcessSubmitHandler.getCaseRecordTypeDeveloperName(null);
        } catch (Exception e) {}

        Test.stopTest();
    }
}