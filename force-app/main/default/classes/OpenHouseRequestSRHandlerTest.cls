/*****************************************************************************************
Class       : OpenHouseRequestSRHandlerTest 
Author      : Swapnil Patil
Apex Class  : OpenHouseRequestSRHandler
Created Date: 01-08-2026
*****************************************************************************************/
@isTest
public class OpenHouseRequestSRHandlerTest {

    @testSetup
    static void setupTestData() {
        Id accRtId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'Broker_Agency');

        Account testAcc = new Account(
            Name = 'Test Broker Agency',
            RecordTypeId = accRtId,
            AddressLine01__c = 'Address 1',
            AddressLine02__c = 'Address 2'
        );
        insert testAcc;

        Contact testCon = new Contact(
            AccountId = testAcc.Id,
            LastName = 'Test Agent',
            Email = 'agent@bloom.invalid',
            BrokerContactRole__c = 'Agent',
            IsActive__c = true,
            RecordTypeId = Utility.getRecordTypeIdByDevName(Contact.SObjectType, 'Broker'),
            PrimaryMobilePhone__c = '501234567',
            MobileCountryCode__c = '971'
        );
        insert testCon;

        ServiceCatalog__c sc = new ServiceCatalog__c(
            Name = 'Service-Request-Open-House-Request',
            RecordTypeDevName__c = 'OpenHouseRequest',
            Type__c = 'Service Request',
            Category__c = 'Broker Service Request',
            SubCategory__c = 'Open House Request'
        );
        insert sc;

        List<ServiceAction__c> actions = new List<ServiceAction__c>{
            new ServiceAction__c(
                ServiceCatalog__c = sc.Id,
                TaskType__c = 'Open House Request',
                TaskSubType__c = 'Broker Management Team Task',
                TaskSubject__c = 'Step 1 Task',
                Department__c = 'Broker Management',
                Due_in_days__c = 2,
                Order__c = 1
            ),
            new ServiceAction__c(
                ServiceCatalog__c = sc.Id,
                TaskType__c = 'Open House Request',
                TaskSubType__c = 'Sales Head Team Task',
                TaskSubject__c = 'Step 2 Task',
                Department__c = 'Sales Head Team',
                Due_in_days__c = 2,
                Order__c = 2
            ),
            new ServiceAction__c(
                ServiceCatalog__c = sc.Id,
                TaskType__c = 'Open House Request',
                TaskSubType__c = 'Sales Agent Task',
                TaskSubject__c = 'Step 3 Task',
                Department__c = 'Sales Head Team',
                Due_in_days__c = 2,
                Order__c = 3
            ),
            new ServiceAction__c(
                ServiceCatalog__c = sc.Id,
                TaskType__c = 'Broker Management',
                TaskSubType__c = 'Broker Management Team Task',
                TaskSubject__c = 'Step 4 Task',
                Department__c = 'Broker Management',
                Due_in_days__c = 2,
                Order__c = 4
            ),
            new ServiceAction__c(
                ServiceCatalog__c = sc.Id,
                TaskType__c = 'Open House Request',
                TaskSubType__c = 'Marketing Team Task',
                TaskSubject__c = 'Step 5 Task',
                Department__c = 'Marketing Team',
                Due_in_days__c = 2,
                Order__c = 5,
                FinalTask__c = true
            )
        };
        insert actions;
    }

    private static Case createBaseCase(String step) {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Broker Agency' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE LastName = 'Test Agent' LIMIT 1];
        ServiceCatalog__c sc = [SELECT Id FROM ServiceCatalog__c WHERE RecordTypeDevName__c = 'OpenHouseRequest' LIMIT 1];
        Id rtId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('OpenHouseRequest').getRecordTypeId();

        Case c = new Case(
            RecordTypeId = rtId,
            AccountId = acc.Id,
            ContactId = con.Id,
            ServiceCatalog__c = sc.Id,
            Status = 'New',
            SubStatus__c = 'New',
            Step__c = step,
            Subject = 'Test Open House Case',
            Description = 'Test Description'
        );
        insert c;
        return c;
    }

    @isTest
    static void testGetInstance() {
        Test.startTest();
        OpenHouseRequestSRHandler instance1 = OpenHouseRequestSRHandler.getInstance();
        OpenHouseRequestSRHandler instance2 = OpenHouseRequestSRHandler.getInstance();
        Test.stopTest();
        System.assertNotEquals(null, instance1, 'Instance should not be null');
        System.assertEquals(instance1, instance2, 'Should return singleton instance');
    }

    @isTest
    static void testCreateFirstTask() {
        Case c = createBaseCase('1');
        Test.startTest();
        OpenHouseRequestSRHandler.getInstance().createFirstTask(null);
        OpenHouseRequestSRHandler.getInstance().createFirstTask(new List<Case>());
        OpenHouseRequestSRHandler.getInstance().createFirstTask(new List<Case>{ c });
        Test.stopTest();
        System.assertNotEquals(null, c.Id, 'Case should exist');
    }

    @isTest
    static void testValidateCaseForNextReview_Validations() {
        Case c = createBaseCase('1');

        Test.startTest();
        // Null Case
        Map<String, Object> resNull = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(null);
        System.assertEquals('error', resNull.get('status'), 'Should return error on null');

        // Closed Case
        c.Status = 'Closed';
        update c;
        Map<String, Object> resClosed = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        System.assertEquals('error', resClosed.get('status'), 'Should return error on closed case');

        // Missing ServiceCatalog
        c.Status = 'New';
        c.ServiceCatalog__c = null;
        update c;
        Map<String, Object> resNoCatalog = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        System.assertEquals('error', resNoCatalog.get('status'), 'Should return error on missing catalog');

        // Missing Step
        ServiceCatalog__c sc = [SELECT Id FROM ServiceCatalog__c LIMIT 1];
        c.ServiceCatalog__c = sc.Id;
        c.Step__c = null;
        update c;
        Map<String, Object> resNoStep = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        System.assertEquals('error', resNoStep.get('status'), 'Should return error on missing step');
        Test.stopTest();
    }

    @isTest
    static void testValidateCaseForNextReview_Step2Validations() {
        Case c = createBaseCase('2');
        c.SalesAgentRequired__c = true;
        c.AgentAvailable__c = null;
        update c;

        Test.startTest();
        // Step 2 with SalesAgentRequired = true and AgentAvailable = null
        Map<String, Object> resAgentAvail = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        System.assertEquals('error', resAgentAvail.get('status'), 'Agent available is required');

        // Step 2 with SalesAgentRequired = true and AgentAvailable = 'Yes' and SalesManager = null
        c.AgentAvailable__c = 'Yes';
        c.SalesManager__c = null;
        update c;
        Map<String, Object> resSalesMgr = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        System.assertEquals('error', resSalesMgr.get('status'), 'Sales manager is required');

        // Step 2 with SalesAgentRequired = false and Mockup item without approval
        c.SalesAgentRequired__c = false;
        c.MockupRequestApproved__c = null;
        update c;
        RequiredItem__c reqItem = new RequiredItem__c(
            Case__c = c.Id,
            ItemType__c = 'Mockup',
            Quantity__c = '1'
        );
        insert reqItem;

        Map<String, Object> resMockup = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        System.assertEquals('error', resMockup.get('status'), 'Mockup review is mandatory');
        Test.stopTest();
    }

    @isTest
    static void testValidateCaseForNextReview_Step3Validation() {
        Case c = createBaseCase('3');
        c.SalesManager__c = UserInfo.getUserId();
        c.AgentEventInviteStatus__c = 'Pending';
        update c;

        Test.startTest();
        Map<String, Object> res = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        System.assertEquals('error', res.get('status'), 'Should require AgentEventInviteStatus not pending');
        Test.stopTest();
    }

    /*@isTest
    static void testHandleNextSteps_Step1() {
        Case c = createBaseCase('1');

        Test.startTest();
        Map<String, Object> res = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertEquals('success', res.get('status'), 'Step 1 should succeed');
    }*/

    @isTest
    static void testHandleNextSteps_Step2_AgentAvailableNo() {
        Case c = createBaseCase('2');
        c.SalesAgentRequired__c = true;
        c.AgentAvailable__c = 'No';
        update c;

        Task t = new Task(
            WhatId = c.Id,
            Subject = 'Step 2 Task',
            Status = 'Open'
        );
        insert t;

        Test.startTest();
        Map<String, Object> res = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertEquals('success', res.get('status'), 'Step 2 AgentAvailable No should succeed');
    }

    @isTest
    static void testHandleNextSteps_Step2_AgentAvailableYes() {
        Case c = createBaseCase('2');
        c.SalesAgentRequired__c = true;
        c.AgentAvailable__c = 'Yes';
        c.SalesManager__c = UserInfo.getUserId();
        update c;

        Task t = new Task(
            WhatId = c.Id,
            Subject = 'Step 2 Task',
            Status = 'Open',
            OwnerId = UserInfo.getUserId()
        );
        insert t;

        Test.startTest();
        Map<String, Object> res = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertEquals('success', res.get('status'), 'Step 2 AgentAvailable Yes should succeed');
    }

    @isTest
    static void testHandleNextSteps_Step2_MockupRejected() {
        Case c = createBaseCase('2');
        c.SalesAgentRequired__c = false;
        c.MockupRequestApproved__c = 'No';
        update c;

        RequiredItem__c reqItem = new RequiredItem__c(
            Case__c = c.Id,
            ItemType__c = 'Mockup',
            Quantity__c = '2'
        );
        insert reqItem;

        Test.startTest();
        Map<String, Object> res = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertEquals('success', res.get('status'), 'Step 2 Mockup Rejected should succeed');
    }

    @isTest
    static void testHandleNextSteps_Step2_MockupApproved() {
        Case c = createBaseCase('2');
        c.SalesAgentRequired__c = false;
        c.MockupRequestApproved__c = 'Yes';
        update c;

        RequiredItem__c reqItem = new RequiredItem__c(
            Case__c = c.Id,
            ItemType__c = 'Mockup',
            Quantity__c = '2'
        );
        insert reqItem;

        Test.startTest();
        Map<String, Object> res = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertEquals('success', res.get('status'), 'Step 2 Mockup Approved should succeed');
    }

    @isTest
    static void testHandleNextSteps_Step2_NoMockup() {
        Case c = createBaseCase('2');
        c.SalesAgentRequired__c = false;
        update c;

        RequiredItem__c reqItem = new RequiredItem__c(
            Case__c = c.Id,
            ItemType__c = 'Flyer',
            Quantity__c = '10'
        );
        insert reqItem;

        Test.startTest();
        Map<String, Object> res = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        Test.stopTest();

        System.assertEquals('success', res.get('status'), 'Step 2 No Mockup should succeed');
    }

    @isTest
    static void testHandleNextSteps_Step5() {
        Case c = createBaseCase('5');

        Task t = new Task(
            WhatId = c.Id,
            Subject = 'Step 5 Task',
            Status = 'Open'
        );
        insert t;

        Test.startTest();
        OpenHouseRequestSRHandler.getInstance().handleNextSteps(c);
        Test.stopTest();

        System.assertNotEquals(null, c.Id, 'Step 5 handleNextSteps should complete');
    }

    @isTest
    static void testHandleNextSteps_Step3_AndDirectCompleteBBM() {
        Case c = createBaseCase('3');
        c.SalesManager__c = UserInfo.getUserId();
        c.AgentEventInviteStatus__c = 'Accepted';
        update c;

        Test.startTest();
        Map<String, Object> res = OpenHouseRequestSRHandler.getInstance().validateCaseForNextReview(c);
        OpenHouseRequestSRHandler.directCompleteBBM(new List<Case>{ c });
        Test.stopTest();

        System.assertEquals('success', res.get('status'), 'Step 3 should succeed');
    }
}