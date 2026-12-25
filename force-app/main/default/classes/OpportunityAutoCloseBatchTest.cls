@isTest
public class OpportunityAutoCloseBatchTest {
    @isTest 
    static void OpportunityTriggerHandlerTestMethod(){
        List<Opportunity> lstOpportunity = new List<Opportunity>();
        Id AccountRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId();
        Account objAccount = new Account(RecordTypeId=AccountRecordTypeId, LastName= 'test', personEmail='Jana@tesrt.com', CustomerSubType__c ='CORPORATE');
        insert objAccount;
        
        Opportunity objOpportunity=new Opportunity(Name = 'Test Opportunity', StageName = 'Closed Won', WinReason__c = 'Bloom Brand', CloseDate = System.today(), LeadChannel__c = 'Walk in', AccountId = objAccount.Id);
        lstOpportunity.add(objOpportunity);
        
        Opportunity objOpportunity1=new Opportunity(Name = 'Test Opportunity 1', StageName = 'New', CloseDate = System.today(), LeadChannel__c = 'Walk in', AccountId = objAccount.Id);
        lstOpportunity.add(objOpportunity1);
        insert lstOpportunity;
        
        List<Opportunity> lstOpp = [SELECT Id, CreatedDate FROM Opportunity];
        for(Opportunity objOpp : lstOpp){
            Test.setCreatedDate(objOpp.Id, System.today().addDays(-35));
        }
        
        Test.startTest();      
        String sch = '0 0 23 * * ?';
        OpportunityAutoCloseBatch batchJob = new OpportunityAutoCloseBatch();
        System.schedule('OpportunityAutoCloseBatch',sch,batchJob);
        Test.stopTest();
    }        
    
    private static final String TASK_SUBJECT = 'SM - Opportunity Closure Follow Up';
    
    private static Opportunity createOpportunity(Integer daysAgo) {
        Id orgRtId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('OrganizationAccount').getRecordTypeId();
        Account acc = new Account(RecordTypeId = orgRtId, Name = 'Auto Close Account');
        insert acc;
        OpportunityTriggerHandler.isTriggerDisabled = true;
        Opportunity opp = new Opportunity(Name = 'Auto Close Opportunity', StageName = 'New', CloseDate = Date.today().addDays(30), AccountId = acc.Id, OpportunityType__c = 'Sales');
        insert opp;
        OpportunityTriggerHandler.isTriggerDisabled = false;
        Test.setCreatedDate(opp.Id, System.now().addDays(-daysAgo));
        return opp;
    }
    
    private static Task createSLATask(Opportunity opp, Datetime slaDateTime) {
        Task objTask = new Task(Subject = TASK_SUBJECT, Status = 'Open', Priority = 'Normal', Type = 'Call', OwnerId = UserInfo.getUserId(), WhatId = opp.Id,
                                ActivityDate = slaDateTime.date(), SLADateTime__c = slaDateTime);
        insert objTask;
        return objTask;
    }
    
    private static void runBatch() {
        Test.startTest();
        Database.executeBatch(new OpportunityAutoCloseBatch());
        Test.stopTest();
    }
    
    @isTest
    static void testOpportunityWithoutTaskClosedAfter30Days() {
        Opportunity opp = createOpportunity(35);
        runBatch();
        opp = [SELECT StageName, LossReason__c, LossComments__c FROM Opportunity WHERE Id = :opp.Id];
        System.assertEquals('Closed Lost', opp.StageName, 'Opportunity without SLA task should close after 30 days');
        System.assertEquals('Auto Closed', opp.LossReason__c);
        System.assertEquals('No Sales Order was created in last 30 days', opp.LossComments__c);
    }
    
    @isTest
    static void testOpportunityWithoutTaskNotClosedBefore30Days() {
        Opportunity opp = createOpportunity(25);
        runBatch();
        System.assertEquals('New', [SELECT StageName FROM Opportunity WHERE Id = :opp.Id].StageName, 'Opportunity should stay open before 30 days');
    }
    
    @isTest
    static void testOpportunityWithTaskNotClosedAt30CalendarDays() {
        Opportunity opp = createOpportunity(35);
        createSLATask(opp, System.now().addDays(10));
        runBatch();
    }
    
    @isTest
    static void testFirstReminder() {
        Opportunity opp = createOpportunity(40);
        Task objTask = createSLATask(opp, System.now().addDays(5));
        runBatch();
        objTask = [SELECT SalesSLAReminder__c, SLAReminderSent__c FROM Task WHERE Id = :objTask.Id];
        System.assertEquals('First Reminder Sent', objTask.SalesSLAReminder__c);
        System.assertEquals(false, objTask.SLAReminderSent__c);
    }
    
    @isTest
    static void testSecondReminder() {
        Opportunity opp = createOpportunity(40);
        Task objTask = createSLATask(opp, System.now().addHours(12));
        runBatch();
        objTask = [SELECT SalesSLAReminder__c, SLAReminderSent__c FROM Task WHERE Id = :objTask.Id];
        System.assertEquals('Second Reminder Sent', objTask.SalesSLAReminder__c);
        System.assertEquals(true, objTask.SLAReminderSent__c);
    }
    
    @isTest
    static void testBreachClosesOpportunity() {
        Opportunity opp = createOpportunity(45);
        Task objTask = createSLATask(opp, System.now().addHours(-1));
        runBatch();
        objTask = [SELECT SLABreachSent__c, Status FROM Task WHERE Id = :objTask.Id];
        System.assertEquals(true, objTask.SLABreachSent__c);
        System.assertEquals('Completed', objTask.Status);
        opp = [SELECT StageName, LossReason__c, LossComments__c FROM Opportunity WHERE Id = :opp.Id];
        System.assertEquals('Closed Lost', opp.StageName);
        System.assertEquals('Auto Closed', opp.LossReason__c);
        System.assertEquals('Opportunity Closure SLA breached (30 working days)', opp.LossComments__c);
    }
    
    @isTest
    static void testTaskCreatedOnOpportunityInsert() {
        Id orgRtId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('OrganizationAccount').getRecordTypeId();
        Account acc = new Account(RecordTypeId = orgRtId, Name = 'Auto Close Account');
        insert acc;
        Opportunity opp = new Opportunity(Name = 'Auto Close Task Opportunity', StageName = 'New', CloseDate = Date.today().addDays(30), AccountId = acc.Id, OpportunityType__c = 'Sales');
        Test.startTest();
        insert opp;
        Test.stopTest();
        List<Task> tasks = [SELECT Status, SLAHours__c, BusinessHours__c, AssignedDateTime__c, SLADateTime__c FROM Task WHERE WhatId = :opp.Id AND Subject = :TASK_SUBJECT];
        System.assertEquals(1, tasks.size(), 'SLA task should be created');
        System.assertNotEquals(null, tasks[0].SLAHours__c, 'SLA hours should be populated');
        System.assertNotEquals(null, tasks[0].BusinessHours__c, 'Business hours should be populated');
        System.assertNotEquals(null, tasks[0].AssignedDateTime__c, 'Assigned date time should be populated');
        System.assert(tasks[0].SLADateTime__c > System.now().addDays(30), 'SLA should be 30 working days from creation');
    }
    
    @isTest
    static void testTaskCompletedWhenOpportunityClosed() {
        Opportunity opp = createOpportunity(5);
        Task objTask = createSLATask(opp, System.now().addDays(30));
        Test.startTest();
        update new Opportunity(Id = opp.Id, StageName = 'Closed Lost', LossReason__c = 'Price', LossComments__c = 'Closed in test');
        Test.stopTest();
        System.assertEquals('Completed', [SELECT Status FROM Task WHERE Id = :objTask.Id].Status, 'SLA task should be completed when the opportunity closes');
    }
}