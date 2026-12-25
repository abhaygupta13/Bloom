/*
* @Author : Mayur
* @CreatedDate : 15th DEC 2026
* @Description : Test class for LeadTriggerHelper
*/
@isTest
private class LeadTriggerHelperTest {

    @TestSetup
    static void setupData() {
        String uniqueName = UserInfo.getOrganizationId() + String.valueOf(Datetime.now().getTime());
        insert new List<User>{
            buildUser('Contact Centre Team', 'ltcc', 'ltcc' + uniqueName),
            buildUser('Sales Manager', 'ltsm', 'ltsm' + uniqueName),
            buildUser('Leasing', 'ltlo', 'ltlo' + uniqueName)
        };

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Lead salesLead = TestDataFactory.createLead('Sales Helper', '501234561', 'sales.helper@test.com');
            salesLead.LeadTeam__c = 'Sales';
            salesLead.Project__c = 'Bloom Living';
            Lead leasingLead = TestDataFactory.createLead('Leasing Helper', '501234562', 'leasing.helper@test.com');
            leasingLead.LeadTeam__c = 'Leasing';
            leasingLead.Project__c = 'Bloom Living';
            insert new List<Lead>{ salesLead, leasingLead };
        }
    }

    private static User buildUser(String profileName, String alias, String usernamePrefix) {
        Profile objProfile = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];
        return new User(Alias = alias, Email = alias + '@test.com', EmailEncodingKey = 'UTF-8', LastName = alias,
                        LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US', ProfileId = objProfile.Id,
                        TimeZoneSidKey = 'Asia/Dubai', UserName = usernamePrefix + '@test.com', SAP_BP_No__c = '0');
    }

    private static User getUser(String alias) {
        return [SELECT Id FROM User WHERE Alias = :alias AND Email = :(alias + '@test.com') LIMIT 1];
    }

    private static Lead getLead(String leadTeam) {
        return [SELECT Id, OwnerId, Status, LeadTeam__c, ContactCentreLeadStatus__c, LeadManagerStatus__c, FollowUpDate__c,
                WaitingListDate__c, Lead_Channel__c, LeadSource, LeadSubSource__c, ApplicationNumber__c, IsConverted,
                Emirates_Id__c, FirstName, MiddleName, LastName, MobilePhoneNumber__c, MobilePhone, MobileCountryCode__c,
                PhoneNumber__c, PhoneCountryCode__c, Unit__c
                FROM Lead WHERE LeadTeam__c = :leadTeam LIMIT 1];
    }

    private static void insertTasks(List<Task> tasks) {
        TaskTriggerHandler.isTriggerDisabled = true;
        insert tasks;
        TaskTriggerHandler.isTriggerDisabled = false;
    }

    private static Task buildTask(String subject, String status, Id whoId) {
        return new Task(Subject = subject, Status = status, WhoId = whoId, OwnerId = UserInfo.getUserId(), ActivityDate = Date.today());
    }

    @isTest
    static void testHandleBeforeInsertByProfile() {
        Map<String, Lead> leadsByAlias = new Map<String, Lead>();
        Test.startTest();
        for (String alias : new List<String>{ 'ltcc', 'ltsm', 'ltlo' }) {
            Lead objLead = new Lead(LastName = 'profile check', MiddleName = 'middle', LeadSource = 'Social Media',
                                    MobilePhone = '501234563', mobile_country_code__c = '971', Email = alias + '.lead@test.com');
            if (alias == 'ltlo') {
                objLead.sm_campaign_name__c = 'Leasing Campaign';
            }
            System.runAs(getUser(alias)) {
                LeadTriggerHelper.handleBeforeInsert(new List<Lead>{ objLead });
            }
            leadsByAlias.put(alias, objLead);
        }
        Test.stopTest();

        System.assertEquals('In Progress', leadsByAlias.get('ltcc').ContactCentreLeadStatus__c, 'Contact Centre lead should be In Progress');
        System.assertEquals('Sales', leadsByAlias.get('ltsm').LeadTeam__c, 'Sales Manager lead should be Sales team');
        System.assertEquals('In Progress', leadsByAlias.get('ltsm').LeadManagerStatus__c, 'Sales Manager lead should be In Progress');
        System.assertEquals('Leasing', leadsByAlias.get('ltlo').LeadTeam__c, 'Leasing lead should be Leasing team');
        System.assertEquals(true, leadsByAlias.get('ltlo').Sync_With_Marketing__c, 'Lead with email should sync with marketing');
    }

    @isTest
    static void testLeadManagerCommentMovesNewLeadToInProgress() {
        Lead objLead = getLead('Sales');
        objLead.LeadManagerStatus__c = 'New';
        objLead.SalesManagerComments__c = null;
        update objLead;
        insertTasks(new List<Task>{ buildTask('SM - Day 1 Call 1 - Follow Up', 'Open', objLead.Id) });

        Test.startTest();
        update new Lead(Id = objLead.Id, SalesManagerComments__c = 'Customer asked for a call back');
        Test.stopTest();

        System.assertEquals('In Progress', [SELECT LeadManagerStatus__c FROM Lead WHERE Id = :objLead.Id].LeadManagerStatus__c, 'Lead should move to In Progress');
        System.assertEquals('Completed', [SELECT Status FROM Task WHERE WhoId = :objLead.Id AND Subject = 'SM - Day 1 Call 1 - Follow Up' LIMIT 1].Status, 'SM Day 1 task should be completed');
    }

    @isTest
    static void testLeadManagerCommentKeepsOtherStatus() {
        Lead oldLead = getLead('Sales');
        oldLead.LeadManagerStatus__c = 'Follow Up';
        oldLead.SalesManagerComments__c = null;
        Lead newLead = oldLead.clone(true, true, false, false);
        newLead.SalesManagerComments__c = 'Customer will visit next week';

        Test.startTest();
        LeadTriggerHelper.handleBeforeUpdate(new List<Lead>{ newLead }, new Map<Id, Lead>{ oldLead.Id => oldLead });
        Test.stopTest();

        System.assertEquals('Follow Up', newLead.LeadManagerStatus__c, 'Status should stay Follow Up');
    }

    @isTest
    static void testHandleBeforeUpdateRetired() {
        Lead oldLead = getLead('Sales');
        Lead newLead = oldLead.clone(true, true, false, false);
        newLead.Status = 'Retired';
        newLead.FirstName = 'updated';
        newLead.LeadSource = 'Website';

        Test.startTest();
        LeadTriggerHelper.handleBeforeUpdate(new List<Lead>{ newLead }, new Map<Id, Lead>{ oldLead.Id => oldLead });
        Test.stopTest();

        System.assertEquals(Date.today(), newLead.Retried_Date__c, 'Retired date should be set');
        System.assertEquals('Yes', newLead.ExcludeDuplicateCheck__c, 'Retired lead should be excluded from duplicate check');
    }
}