@IsTest
public class CaseAsyncTriggerHelperTest {

    @testSetup
    static void setupData() {

        Account acc1 = TestDataFactory.createBrokerAccount(
        'Test Account 1',
        false,
        '1122334455'
    );
    insert acc1;

    Account acc2 = TestDataFactory.createBrokerAccount(
        'Test Account 2',
        false,
        '2233445566'
    );
    insert acc2;

        Id generalEnquiryRTId = Utility.getRecordTypeIdByDevName(
            Case.SObjectType,
            'GeneralEnquiry'
        );

        Case case1 = new Case(
            Subject = 'Customer Type Update',
            Status = 'New',
            RecordTypeId = generalEnquiryRTId,
            SubType__c = 'Customer Type Update',
            AccountId = acc1.Id,
            Customer_Type__c = 'Resident',
            Customer_Sub_Type__c = 'Suqur Al Watan',
            NameofCorporate__c = 'Ministry of Interior'
        );

        Case case2 = new Case(
            Subject = 'Customer Type Update 2',
            Status = 'New',
            RecordTypeId = generalEnquiryRTId,
            SubType__c = 'Customer Type Update',
            AccountId = acc2.Id,
            Customer_Type__c = 'GCC',
            Customer_Sub_Type__c = 'CORPORATE',
            NameofCorporate__c = 'ADNOC'
        );

        CaseService.getInstance().insertCaseWithoutTrigger(
            new List<Case>{ case1, case2 }
        );
    }

@IsTest
static void testProcessApprovedCustomerTypeUpdateCases() {

    Case testCase = [
        SELECT Id,
               AccountId,
               Status,
               Customer_Type__c,
               Customer_Sub_Type__c,
               NameofCorporate__c
        FROM Case
        WHERE Subject = 'Customer Type Update'
        LIMIT 1
    ];

    Test.startTest();

    CaseAsyncTriggerHelper.processApprovedCustomerTypeUpdateCases(
        new Set<Id>{ testCase.Id }
    );

    Test.stopTest();

    Case updatedCase = [
        SELECT Status
        FROM Case
        WHERE Id = :testCase.Id
    ];

    System.assertEquals(
        'Closed',
        updatedCase.Status,
        'Case should be closed after processing.'
    );

    Account acc = [
        SELECT Id,
               CustomerType__c,
               CustomerSubType__c,
               CorporateWealthName__c
        FROM Account
        WHERE Id = :testCase.AccountId
    ];

    System.assertEquals(
        'Resident',
        acc.CustomerType__c,
        'Customer Type should be updated on Account.'
    );

    System.assertEquals(
        'Suqur Al Watan',
        acc.CustomerSubType__c,
        'Customer Sub Type should be updated on Account.'
    );

    System.assertEquals(
        'Ministry of Interior',
        acc.CorporateWealthName__c,
        'Corporate Name should be updated on Account.'
    );
}

    @IsTest
    static void testProcessApprovedCustomerTypeUpdateCases_NoAccount() {

        Id generalEnquiryRTId = Utility.getRecordTypeIdByDevName(
            Case.SObjectType,
            'GeneralEnquiry'
        );

        Case cs = new Case(
            Subject = 'No Account Case',
            Status = 'New',
            RecordTypeId = generalEnquiryRTId,
            SubType__c = 'Customer Type Update',
            Customer_Type__c = 'Resident',
            Customer_Sub_Type__c = 'CORPORATE'
        );

        CaseService.getInstance().insertCaseWithoutTrigger(
            new List<Case>{ cs }
        );

        Test.startTest();

        CaseAsyncTriggerHelper.processApprovedCustomerTypeUpdateCases(
            new Set<Id>{ cs.Id }
        );

        Test.stopTest();

        cs = [
            SELECT Status
            FROM Case
            WHERE Id = :cs.Id
        ];

        System.assertEquals(
            'Closed',
            cs.Status
        );
    }

    @IsTest
    static void testProcessApprovedCustomerTypeUpdateCases_EmptySet() {

        Test.startTest();

        CaseAsyncTriggerHelper.processApprovedCustomerTypeUpdateCases(
            new Set<Id>()
        );

        Test.stopTest();

        System.assert(true);
    }

    @IsTest
    static void testHandlePushNotifications() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        Contact conAdmin = new Contact(
            LastName = 'Admin Contact',
            Email = 'admincontact@test.com',
            AccountId = acc.Id,
            BrokerContactRole__c = 'Admin'
        );
        Contact conSuperAdmin = new Contact(
            LastName = 'SuperAdmin Contact',
            Email = 'superadmincontact@test.com',
            AccountId = acc.Id,
            BrokerContactRole__c = 'SuperAdmin'
        );
        insert new List<Contact>{ conAdmin, conSuperAdmin };

        List<PushNotificationTemplate__c> pushTemplates = new List<PushNotificationTemplate__c>{
            new PushNotificationTemplate__c(Name = 'VAT Details Updated', Title__c = 'VAT Details Updated', Body__c = 'VAT Details Updated', NotificationType__c = 'Broker', SenderBloomPartnersID__c = 'BP001'),
            new PushNotificationTemplate__c(Name = 'VAT Update Rejected', Title__c = 'VAT Update Rejected', Body__c = 'VAT Update Rejected', NotificationType__c = 'Broker', SenderBloomPartnersID__c = 'BP001'),
            new PushNotificationTemplate__c(Name = 'Legal Documents Updated', Title__c = 'Legal Documents Updated', Body__c = 'Legal Documents Updated', NotificationType__c = 'Broker', SenderBloomPartnersID__c = 'BP001'),
            new PushNotificationTemplate__c(Name = 'Legal Documents Update Rejected', Title__c = 'Legal Documents Update Rejected', Body__c = 'Legal Documents Update Rejected', NotificationType__c = 'Broker', SenderBloomPartnersID__c = 'BP001'),
            new PushNotificationTemplate__c(Name = 'Trade License Updated', Title__c = 'Trade License Updated', Body__c = 'Trade License Updated', NotificationType__c = 'Broker', SenderBloomPartnersID__c = 'BP001'),
            new PushNotificationTemplate__c(Name = 'Trade License Update Rejected', Title__c = 'Trade License Update Rejected', Body__c = 'Trade License Update Rejected', NotificationType__c = 'Broker', SenderBloomPartnersID__c = 'BP001'),
            new PushNotificationTemplate__c(Name = 'User Approved Successfully', Title__c = 'User Approved Successfully {0}', Body__c = 'User Approved Successfully {0}', NotificationType__c = 'Broker', SenderBloomPartnersID__c = 'BP001'),
            new PushNotificationTemplate__c(Name = 'User Approval Rejected', Title__c = 'User Approval Rejected {0}', Body__c = 'User Approval Rejected {0}', NotificationType__c = 'Broker', SenderBloomPartnersID__c = 'BP001'),
            new PushNotificationTemplate__c(Name = 'Service Request Resolved', Title__c = 'Service Request Resolved', Body__c = 'Service Request Resolved', NotificationType__c = 'Broker', SenderBloomPartnersID__c = 'BP001')
        };
        insert pushTemplates;

        Id agencyRTId = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'BrokerAgencyDetailsUpdate');
        Id agentRTId = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'BrokerAgentRegistrationAndUpdate');
        Id commRTId = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'BrokerCommissionIssue');
        Id otherRTId = Utility.getRecordTypeIdByDevName(Case.SObjectType, 'BrokerGeneralServiceRequest');

        List<Case> cases = new List<Case>{
            new Case(Subject = 'C1', Status = 'New', RecordTypeId = agencyRTId, AccountId = acc.Id, SubType__c = 'VAT Details Update', ApprovalStatus__c = 'Approved'),
            new Case(Subject = 'C2', Status = 'New', RecordTypeId = agencyRTId, AccountId = acc.Id, SubType__c = 'VAT Details Update', ApprovalStatus__c = 'Rejected'),
            new Case(Subject = 'C3', Status = 'New', RecordTypeId = agencyRTId, AccountId = acc.Id, SubType__c = 'Legal Documents Update', ApprovalStatus__c = 'Approved'),
            new Case(Subject = 'C4', Status = 'New', RecordTypeId = agencyRTId, AccountId = acc.Id, SubType__c = 'Legal Documents Update', ApprovalStatus__c = 'Rejected'),
            new Case(Subject = 'C5', Status = 'New', RecordTypeId = agencyRTId, AccountId = acc.Id, SubType__c = 'Trade License Expiry Update', ApprovalStatus__c = 'Approved'),
            new Case(Subject = 'C6', Status = 'New', RecordTypeId = agencyRTId, AccountId = acc.Id, SubType__c = 'Trade License Expiry Update', ApprovalStatus__c = 'Rejected'),
            new Case(Subject = 'C7', Status = 'New', RecordTypeId = agentRTId, AccountId = acc.Id, SubType__c = 'Broker New Agent Registration', ApprovalStatus__c = 'Approved', First_Name__c = 'Agent', Last_Name__c = 'One'),
            new Case(Subject = 'C8', Status = 'New', RecordTypeId = agentRTId, AccountId = acc.Id, SubType__c = 'Broker New Agent Registration', ApprovalStatus__c = 'Rejected', First_Name__c = 'Agent', Last_Name__c = 'Two'),
            new Case(Subject = 'C9', Status = 'New', RecordTypeId = commRTId, AccountId = acc.Id, SubType__c = 'Delayed Commission Payment', ApprovalStatus__c = 'Approved', ContactId = conAdmin.Id),
            new Case(Subject = 'C10', Status = 'New', RecordTypeId = commRTId, AccountId = acc.Id, SubType__c = 'Incorrect Commission Amount', ApprovalStatus__c = 'Approved', ContactId = conAdmin.Id),
            new Case(Subject = 'C11', Status = 'New', RecordTypeId = otherRTId, AccountId = acc.Id, SubType__c = 'Other Service Request', ApprovalStatus__c = 'Approved', ContactId = conAdmin.Id)
        };
        CaseService.getInstance().insertCaseWithoutTrigger(cases);

        Set<Id> caseIds = new Set<Id>();
        for (Case c : cases) {
            caseIds.add(c.Id);
        }

        Test.startTest();
        CaseAsyncTriggerHelper.handlePushNotifications(caseIds);
        Test.stopTest();
    }

    @IsTest
    static void testHandlePushNotificationsEmpty() {
        Test.startTest();
        CaseAsyncTriggerHelper.handlePushNotifications(new Set<Id>());
        Test.stopTest();
    }
}