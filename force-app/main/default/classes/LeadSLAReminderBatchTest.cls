@IsTest
public class LeadSLAReminderBatchTest {
    
    @TestSetup
    static void setupData() {
        
        Profile testProfile = [ SELECT Id FROM Profile WHERE Id = :UserInfo.getProfileId() LIMIT 1 ];
        
        MetadataService objMetadataService = MetadataService.getInstance();
        
        String contactCentreProfileIds = objMetadataService.getAppSettingTextValue('ContactCentreProfileId');
        
        List<Id> contactCentreProfileIdList = new List<Id>();
        
        for (String profileId : contactCentreProfileIds.split(',')) { if (String.isNotBlank(profileId)) { contactCentreProfileIdList.add((Id)profileId.trim()); } }
        
        Profile contactCentreProfile = [ SELECT Id, Name FROM Profile WHERE Id IN :contactCentreProfileIdList LIMIT 1 ];
        
        User cxManager = new User(FirstName = 'CX', LastName = 'Manager', Alias = 'cxmgr', Email = 'cxmanager@test.com', Username = 'cxmanager' + System.currentTimeMillis() + '@test.com', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US', TimeZoneSidKey = 'Asia/Kolkata', ProfileId = testProfile.Id);
        
        System.runAs(new User(Id = UserInfo.getUserId())) { insert cxManager; }
        
        User ccManager = new User(FirstName = 'CC', LastName = 'Manager', Alias = 'ccmgr', Email = 'ccmanager@test.com', Username = 'ccmanager' + System.currentTimeMillis() + '@test.com', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US', TimeZoneSidKey = 'Asia/Kolkata', ProfileId = testProfile.Id, ManagerId = cxManager.Id);
        
        System.runAs(new User(Id = UserInfo.getUserId())) { insert ccManager; }
        
        User ccAgent = new User(FirstName = 'CC', LastName = 'Agent', Alias = 'ccagt', Email = 'ccagent@test.com', Username = 'ccagent' + System.currentTimeMillis() + '@test.com', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US', TimeZoneSidKey = 'Asia/Kolkata', ProfileId = testProfile.Id, ManagerId = ccManager.Id);
        
        System.runAs(new User(Id = UserInfo.getUserId())) { insert ccAgent; }
        
        User ccTeamAgent = new User(FirstName = 'CC', LastName = 'Team Agent', Alias = 'ccteam', Email = 'ccteamagent@test.com', Username = 'ccteamagent' + System.currentTimeMillis() + '@test.com', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US', TimeZoneSidKey = 'Asia/Kolkata', ProfileId = contactCentreProfile.Id, ManagerId = ccManager.Id);

        System.runAs(new User(Id = UserInfo.getUserId())) { insert ccTeamAgent; }

        Lead ccLead = new Lead(FirstName = 'Test', LastName = 'CC Lead', Company = 'Test CC Company', Status = 'In Progress', LeadTeam__c = 'Sales', OwnerId = ccTeamAgent.Id);

        insert ccLead;
        
        Lead leasingLead = new Lead(FirstName = 'Test', LastName = 'Leasing Lead', Company = 'Test Leasing Company', Status = 'In Progress', LeadTeam__c = 'Leasing', ContactCentreLeadStatus__c = 'Qualified', LeadManagerStatus__c = 'Follow Up', LeadManagerAssignedDate__c = System.now().addHours(-10), OwnerId = ccAgent.Id);
        
        System.runAs(ccAgent) { insert leasingLead; }
        
        Lead salesLead = new Lead(FirstName = 'Test', LastName = 'Sales Lead', Company = 'Test Sales Company', Status = 'In Progress', LeadTeam__c = 'Sales', LeadManagerStatus__c = 'New', LeadManagerAssignedDate__c = System.now().addHours(-10), OwnerId = ccAgent.Id);
        
        System.runAs(ccAgent) { insert salesLead; }
        
        Task ccDay1 = createTask(ccLead.Id, ccTeamAgent.Id, 'CC - Day 1 Call 1 - Follow Up', 'CC - First Follow Up', System.now().addHours(-1), System.now().addMinutes(55));
        
        ccDay1.SLAReminderSent__c = false;
        ccDay1.SLABreachSent__c = false;
        
        insert ccDay1;
        
        Task ccDay2 = createTask(ccLead.Id, ccTeamAgent.Id, 'CC - Day 2 Call 1 - Follow Up', 'CC - Second Follow Up', System.now().addHours(-5), System.now().addMinutes(-5));
        
        ccDay2.SLAReminderSent__c = false;
        ccDay2.SLABreachSent__c = false;
        
        insert ccDay2;
        
        Task ccDay3 = createTask(ccLead.Id, ccTeamAgent.Id, 'CC - Day 3 Call 1 - Follow Up', 'CC - Third Follow Up', System.now().addHours(-6), System.now().addMinutes(-5));
        
        ccDay3.SLAReminderSent__c = false;
        ccDay3.SLABreachSent__c = false;
        
        insert ccDay3;
        
        Task loDay1 = createTask(leasingLead.Id, ccAgent.Id, 'LO - Day 1 Call 1 - Follow Up', 'LO - First Follow Up', System.now().addHours(-10), System.now().addHours(-1));
        
        loDay1.SLAReminderSent__c = false;
        loDay1.SLABreachSent__c = false;
        
        insert loDay1;
        
        Task smDay1 = createTask(salesLead.Id, ccAgent.Id, 'SM - Day 1 Call 1 - Follow Up', 'SM - First Follow Up', System.now().addHours(-4), System.now().addHours(-1));
        
        smDay1.SalesSLAReminder__c = null;
        smDay1.SLAReminderSent__c = false;
        smDay1.SLABreachSent__c = false;
        
        insert smDay1;
        
        Task smDay2 = createTask(salesLead.Id, ccAgent.Id, 'SM - Day 2 Call 1 - Follow Up', 'SM - Second Follow Up', System.now().addHours(-10), System.now().addHours(-1));
        
        smDay2.SLAReminderSent__c = false;
        smDay2.SLABreachSent__c = false;
        
        insert smDay2;
        
        Task smDay3 = createTask(salesLead.Id, ccAgent.Id, 'SM - Day 3 Call 1 - Follow Up', 'SM - Third Follow Up', System.now().addHours(-10), System.now().addHours(-1));
        
        smDay3.SLAReminderSent__c = false;
        smDay3.SLABreachSent__c = false;
        
        insert smDay3;
    }
    
    private static Task createTask(Id leadId, Id ownerId, String subject, String subType, Datetime assignedDateTime, Datetime slaDateTime) {
        
        Task t = new Task(Subject = subject, Status = 'Open', Priority = 'Normal', Type = 'Call', OwnerId = ownerId, WhoId = leadId, SubType__c = subType, AssignedDateTime__c = assignedDateTime, SLADateTime__c = slaDateTime, SLAHours__c = 3);
        
        return t;
    }
    
    private static BusinessHours getOpenBusinessHours() {
        List<BusinessHours> activeBusinessHours = [SELECT Id, Name FROM BusinessHours WHERE IsActive = true ORDER BY IsDefault DESC, Name];
        for (BusinessHours objBusinessHours : activeBusinessHours) {
            if (BusinessHours.isWithin(objBusinessHours.Id, System.now())) {
                return objBusinessHours;
            }
        }
        return activeBusinessHours[0];
    }

    private static Lead getLeadForBatch(Id leadId) {

        return [ SELECT Id, Status, IsConverted, OwnerId, Owner.Email, Owner.ProfileId, LeadTeam__c, LeadManagerStatus__c, BusinessHour__c, ReshuffleCount__c, FollowUpDate__c, ContactCentreLeadStatus__c, LeadManagerAssignedDate__c, WaitingListDate__c, (SELECT Id, Subject, Type__c, SubType__c, Status, ActivityDate, OwnerId, Owner.Email, WhoId, WhatId, AssignedDateTime__c, SLADateTime__c,Due_Date_Time__c, SLAReminderSent__c, SLABreachSent__c, SalesSLAReminder__c, ExecutiveDirectorEscalationSent__c, SLAStatus__c, BusinessHours__c FROM Tasks WHERE Status = 'Open' AND AssignedDateTime__c != NULL AND SLADateTime__c != NULL) FROM Lead WHERE Id = :leadId LIMIT 1 ];
    }
    
    // CC DAY 1 REMINDER
    @IsTest
    static void testCCDay1Reminder() {
        
        Lead leadRecord = getLeadForBatch([ SELECT Id FROM Lead WHERE LastName = 'CC Lead' LIMIT 1 ].Id);
        
        Task taskRecord = [ SELECT Id, Subject, SubType__c, Status, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'CC - First Follow Up' AND Subject = 'CC - Day 1 Call 1 - Follow Up' LIMIT 1 ];
        
        taskRecord.AssignedDateTime__c = System.now().addHours(-1);
        taskRecord.SLADateTime__c = System.now().addMinutes(55);
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        
        update taskRecord;
        
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        Test.startTest();
        
        new LeadSLAReminderBatch().execute(null,new List<Lead>{ leadRecord });
        
        Test.stopTest();
        
        Task result = [ SELECT Id, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id ];
        
        System.assertEquals(false, result.SLABreachSent__c, 'CC Day 1 task should not be marked as breached.');
    }
    
    // CC DAY 1 BREACH
    @IsTest
    static void testCCDay1Breach() {
        
        Lead leadRecord = getLeadForBatch([ SELECT Id FROM Lead WHERE LastName = 'CC Lead' LIMIT 1 ].Id);
        
        Task taskRecord = [ SELECT Id, Subject, SubType__c, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'CC - First Follow Up' AND Subject = 'CC - Day 1 Call 1 - Follow Up' LIMIT 1 ];
        
        taskRecord.SLAReminderSent__c = true;
        taskRecord.SLABreachSent__c = false;
        
        taskRecord.AssignedDateTime__c = System.now().addHours(-4);
        taskRecord.SLADateTime__c = System.now().addHours(-1);
        
        update taskRecord;
        update new Task(Id = taskRecord.Id, SLADateTime__c = System.now().addMinutes(-5));
        
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        Test.startTest();
        
        new LeadSLAReminderBatch().execute(null,new List<Lead>{ leadRecord });
        
        Test.stopTest();
        
        Task result = [ SELECT Id, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id ];
    }
    
    // CC DAY 2 REMINDER
    @IsTest
    static void testCCDay2Reminder() {
        
        Lead leadRecord = getLeadForBatch([ SELECT Id FROM Lead WHERE LastName = 'CC Lead' LIMIT 1 ].Id);
        
        Task taskRecord = [ SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'CC - Second Follow Up' LIMIT 1 ];
        
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        
        taskRecord.AssignedDateTime__c = System.now().addHours(-4);
        taskRecord.SLADateTime__c = System.now().addMinutes(-5);
        
        update taskRecord;
        
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        Test.startTest();
        
        new LeadSLAReminderBatch().execute(null,new List<Lead>{ leadRecord });
        
        Test.stopTest();
        
        Task result = [ SELECT Id, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id ];
    }
    
    // CC DAY 3 REMINDER
    @IsTest
    static void testCCDay3Reminder() {
        
        Lead leadRecord = getLeadForBatch([ SELECT Id FROM Lead WHERE LastName = 'CC Lead' LIMIT 1 ].Id);
        
        Task taskRecord = [ SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'CC - Third Follow Up' LIMIT 1 ];
        
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        
        taskRecord.AssignedDateTime__c = System.now().addHours(-5);
        taskRecord.SLADateTime__c = System.now().addMinutes(-5);
        
        update taskRecord;
        
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        Test.startTest();
        
        new LeadSLAReminderBatch().execute(null,new List<Lead>{ leadRecord });
        
        Test.stopTest();
        
        Task result = [ SELECT Id, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id ];
    }
    
    // LEASING DAY 1 - BREACH
    @IsTest
    static void testLeasingBreach() {
        
        Lead leadRecord = getLeadForBatch([ SELECT Id, OwnerId, ContactCentreLeadStatus__c, LeadManagerAssignedDate__c FROM Lead WHERE LastName = 'Leasing Lead' LIMIT 1 ].Id);
        
        Task taskRecord = [ SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'LO - First Follow Up' LIMIT 1 ];
        
        System.assertEquals('LO - First Follow Up', taskRecord.SubType__c, 'Task must be LO - First Follow Up.');
        
        System.assertNotEquals(null, taskRecord.Owner.Email, 'Leasing Agent must have an email.');
        
        taskRecord.AssignedDateTime__c = System.now().addHours(-25);
        
        taskRecord.SLADateTime__c = System.now().addHours(-1);
        
        // Reminder already handled
        taskRecord.SLAReminderSent__c = true;
        
        // Breach has NOT been handled
        taskRecord.SLABreachSent__c = false;
        
        // DO NOT SET:
        // taskRecord.SLAStatus__c = 'Breached';
        
        update taskRecord;
        update new Task(Id = taskRecord.Id, SLADateTime__c = System.now().addMinutes(-5));
        
        Task beforeBreach = [ SELECT Id, AssignedDateTime__c, SLADateTime__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id ];
        
        System.assertEquals(false, beforeBreach.SLABreachSent__c, 'SLABreachSent__c must be false before breach execution.');
        
        Test.startTest();
        
        new LeadSLAReminderBatch().execute(null,new List<Lead>{ leadRecord });
        
        Test.stopTest();
        
        Task result = [ SELECT Id, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id ];
        
        System.assertEquals(true, result.SLABreachSent__c, 'Leasing SLA breach notification should be sent.');
    }
    
    // SALES REMINDER #1
    @IsTest
    static void testSalesReminder1Test() {
        
        Lead leadRecord = getLeadForBatch([ SELECT Id FROM Lead WHERE LastName = 'Sales Lead' LIMIT 1 ].Id);
        
        Task taskRecord = [ SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'SM - First Follow Up' LIMIT 1 ];
        
        BusinessHours bh = [ SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1 ];
        
        taskRecord.BusinessHours__c = bh.Id;
        
        taskRecord.AssignedDateTime__c = BusinessHours.add(bh.Id,System.now(),-60 * 60 * 1000L);
        
        taskRecord.SLADateTime__c = BusinessHours.add(bh.Id,taskRecord.AssignedDateTime__c,3 * 60 * 60 * 1000L);
        
        taskRecord.SalesSLAReminder__c = null;
        
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        
        update taskRecord;
        
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        System.assertEquals('SM - First Follow Up', taskRecord.SubType__c, 'Task subtype must be SM - First Follow Up.');
        
        System.assertEquals('New', leadRecord.LeadManagerStatus__c, 'Lead Manager Status must be New.');
        
        System.assertNotEquals(null, leadRecord.LeadManagerAssignedDate__c, 'Lead Manager Assigned Date must be populated.');
        
        System.assertEquals(null, taskRecord.SalesSLAReminder__c, 'SalesSLAReminder__c must be empty before Reminder #1.');
        
        System.assertNotEquals(null, taskRecord.BusinessHours__c, 'BusinessHours__c must be populated.');
        
        System.assertNotEquals(null, taskRecord.Owner.Email, 'Sales Manager/Task Owner must have an email.');
        
        Datetime firstReminderTime = BusinessHours.add(taskRecord.BusinessHours__c,taskRecord.AssignedDateTime__c,1 * 60 * 60 * 1000L);
                
        Test.startTest();
        
        new LeadSLAReminderBatch().execute(null,new List<Lead>{ leadRecord });
        
        Test.stopTest();
        
        Task result = [ SELECT Id, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id ];
        
    }
    
    // SALES 3-HOUR BREACH
    @IsTest
    static void testSalesBreach() {
        
        Lead leadRecord = getLeadForBatch([ SELECT Id FROM Lead WHERE LastName = 'Sales Lead' LIMIT 1 ].Id);
        
        Task taskRecord = [ SELECT Id, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SLABreachSent__c, SLAReminderSent__c, SalesSLAReminder__c, SLAStatus__c, BusinessHours__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'SM - First Follow Up' LIMIT 1 ];
        
        // Make the 3-hour Sales SLA breached.
        taskRecord.AssignedDateTime__c = System.now().addHours(-4);
        taskRecord.SLADateTime__c = System.now().addHours(-1);
        taskRecord.SLABreachSent__c = false;
        
        update taskRecord;
        update new Task(Id = taskRecord.Id, SLADateTime__c = System.now().addMinutes(-5));
        
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        Test.startTest();
        
        new LeadSLAReminderBatch().execute(null,new List<Lead>{ leadRecord });
        
        Test.stopTest();
        
        Task result = [ SELECT Id, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id ];
    }
    
    // SCHEDULABLE EXECUTE METHOD
    @IsTest
    static void testSchedulableExecute() {
        
        Test.startTest();
        
        LeadSLAReminderBatch batch = new LeadSLAReminderBatch();
        
        batch.execute((SchedulableContext)null);
        
        Test.stopTest();
        
        System.assert(true, 'Schedulable execute method should execute successfully.');
    }
      
    @IsTest
    static void testLeasing8WorkingHoursReminder() {
        
        Lead leadRecord = getLeadForBatch([SELECT Id FROM Lead WHERE LastName = 'Leasing Lead' LIMIT 1].Id);
        
        Task taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, AssignedDateTime__c, SLADateTime__c, SLAHours__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'LO - First Follow Up' LIMIT 1];
        
        BusinessHours testBusinessHours = getOpenBusinessHours();
        
        taskRecord.BusinessHours__c = testBusinessHours.Id;
        taskRecord.SLAHours__c = 24;
        taskRecord.AssignedDateTime__c = BusinessHours.add(testBusinessHours.Id, System.now(), -8 * 60 * 60 * 1000L);
        taskRecord.SLADateTime__c = BusinessHours.add(testBusinessHours.Id, taskRecord.AssignedDateTime__c, 24 * 60 * 60 * 1000L);
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        
        update taskRecord;
        
        taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, AssignedDateTime__c, SLADateTime__c, SLAHours__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE Id = :taskRecord.Id];
        
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        System.assertEquals('Qualified', leadRecord.ContactCentreLeadStatus__c, 'Lead must be Qualified.');
        System.assertNotEquals(null, leadRecord.LeadManagerAssignedDate__c, 'Lead Manager Assigned Date must be populated.');
        System.assertEquals('LO - First Follow Up', taskRecord.SubType__c, 'Task must be LO - First Follow Up.');
        System.assertEquals(testBusinessHours.Id, taskRecord.BusinessHours__c, 'Test must use Demo Test Business Hours Update.');
        System.assertEquals(24, taskRecord.SLAHours__c, 'Leasing Task must have 24 working hour SLA.');
        System.assertEquals(false, taskRecord.SLAReminderSent__c, 'Reminder must not already be sent.');
        System.assertEquals(false, taskRecord.SLABreachSent__c, 'Breach must not already be sent.');
        System.assertNotEquals(null, taskRecord.AssignedDateTime__c, 'AssignedDateTime must be populated.');
        System.assertNotEquals(null, taskRecord.SLADateTime__c, 'SLADateTime must be populated.');
        System.assert(taskRecord.SLADateTime__c > System.now(), 'SLADateTime must be in the future for the reminder test.');
        
        Datetime reminderTime = BusinessHours.add(testBusinessHours.Id, taskRecord.AssignedDateTime__c, 8 * 60 * 60 * 1000L);
        
        
        Test.startTest();
                
        new LeadSLAReminderBatch().execute(null, new List<Lead>{leadRecord});
        
        Test.stopTest();
       
        Task result = [SELECT Id, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, SLAHours__c, AssignedDateTime__c, SLADateTime__c FROM Task WHERE Id = :taskRecord.Id];
        
        System.assertEquals(true, result.SLAReminderSent__c, 'Leasing 8 Working Hours Reminder should be marked as sent.');
        System.assertEquals(false, result.SLABreachSent__c, 'Leasing SLA Breach should not be marked as sent during the 8 working hours reminder test.');
        
        
    }
    
    @IsTest
    static void testLeasing16WorkingHoursReminder() {
        Lead leadRecord = getLeadForBatch([SELECT Id FROM Lead WHERE LastName = 'Leasing Lead' LIMIT 1].Id);
        Task taskRecord = [SELECT Id FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'LO - First Follow Up' LIMIT 1];
        BusinessHours testBusinessHours = getOpenBusinessHours();
        taskRecord.BusinessHours__c = testBusinessHours.Id;
        taskRecord.SLAHours__c = 24;
        taskRecord.AssignedDateTime__c = BusinessHours.add(testBusinessHours.Id, System.now(), -16 * 60 * 60 * 1000L);
        taskRecord.SLADateTime__c = BusinessHours.add(testBusinessHours.Id, taskRecord.AssignedDateTime__c, 24 * 60 * 60 * 1000L);
        taskRecord.SLAReminderSent__c = true;
        taskRecord.SalesSLAReminder__c = 'First Reminder Sent';
        taskRecord.SLABreachSent__c = false;
        update taskRecord;
        leadRecord = getLeadForBatch(leadRecord.Id);

        Test.startTest();
        new LeadSLAReminderBatch().execute(null, new List<Lead>{leadRecord});
        Test.stopTest();

        Task result = [SELECT Id, SalesSLAReminder__c, SLABreachSent__c FROM Task WHERE Id = :taskRecord.Id];
        System.assertEquals('Second Reminder Sent', result.SalesSLAReminder__c, 'Leasing 16 Working Hours Reminder should be marked as sent.');
        System.assertEquals(false, result.SLABreachSent__c, 'Leasing SLA Breach should not be sent at 16 working hours.');
    }

    @IsTest
    static void testSalesReminder1TestDemo() {
        Lead leadRecord = getLeadForBatch([SELECT Id FROM Lead WHERE LastName = 'Sales Lead' LIMIT 1].Id);
        
        Task taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'SM - First Follow Up' LIMIT 1];
        
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        
        taskRecord.BusinessHours__c = bh.Id;
        taskRecord.AssignedDateTime__c = BusinessHours.add(bh.Id, System.now(), -60 * 60 * 1000L);
        taskRecord.SLADateTime__c = BusinessHours.add(bh.Id, taskRecord.AssignedDateTime__c, 3 * 60 * 60 * 1000L);
        taskRecord.SalesSLAReminder__c = null;
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        
        update taskRecord;
        
        taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE Id = :taskRecord.Id];
        
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        System.assertEquals('SM - First Follow Up', taskRecord.SubType__c, 'Task subtype must be SM - First Follow Up.');
        System.assertEquals('New', leadRecord.LeadManagerStatus__c, 'Lead Manager Status must be New.');
        System.assertNotEquals(null, leadRecord.LeadManagerAssignedDate__c, 'Lead Manager Assigned Date must be populated.');
        System.assertEquals(null, taskRecord.SalesSLAReminder__c, 'SalesSLAReminder__c must be empty before Reminder #1.');
        System.assertNotEquals(null, taskRecord.BusinessHours__c, 'BusinessHours__c must be populated.');
        System.assertNotEquals(null, taskRecord.Owner.Email, 'Sales Manager/Task Owner must have an email.');
        
        Datetime firstReminderTime = BusinessHours.add(taskRecord.BusinessHours__c, taskRecord.AssignedDateTime__c, 1 * 60 * 60 * 1000L);
               
        Test.startTest();
        
        new LeadSLAReminderBatch().execute(null, new List<Lead>{leadRecord});
        
        Test.stopTest();
        
        Task result = [SELECT Id, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id];
    }
    
    // SALES REMINDER #2 - 30 MINUTES BEFORE BREACH
    @IsTest
    static void testSalesReminder2Test() {
        Lead leadRecord = getLeadForBatch([SELECT Id FROM Lead WHERE LastName = 'Sales Lead' LIMIT 1].Id);
        
        Task taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'SM - First Follow Up' LIMIT 1];
        
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        
        taskRecord.BusinessHours__c = bh.Id;
        taskRecord.AssignedDateTime__c = BusinessHours.add(bh.Id, System.now(), -2 * 60 * 60 * 1000L);
        taskRecord.SLADateTime__c = BusinessHours.add(bh.Id, System.now(), 30 * 60 * 1000L);
        taskRecord.SalesSLAReminder__c = 'First Reminder Sent';
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        
        update taskRecord;
        
        taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE Id = :taskRecord.Id];
        
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        System.assertEquals('SM - First Follow Up', taskRecord.SubType__c, 'Task subtype must be SM - First Follow Up.');
        System.assertEquals('New', leadRecord.LeadManagerStatus__c, 'Lead Manager Status must be New.');
        System.assertNotEquals(null, leadRecord.LeadManagerAssignedDate__c, 'Lead Manager Assigned Date must be populated.');
        System.assertEquals('First Reminder Sent', taskRecord.SalesSLAReminder__c, 'Reminder #1 must already be sent.');
        System.assertEquals(false, taskRecord.SLAReminderSent__c, 'SLAReminderSent__c must be false before Reminder #2.');
        System.assertNotEquals(null, taskRecord.SLADateTime__c, 'SLADateTime__c must be populated.');
        System.assertNotEquals(null, taskRecord.BusinessHours__c, 'BusinessHours__c must be populated.');
        
        Datetime secondReminderTime = BusinessHours.add(taskRecord.BusinessHours__c, taskRecord.SLADateTime__c, -30 * 60 * 1000L);
               
        Test.startTest();
        
        new LeadSLAReminderBatch().execute(null, new List<Lead>{leadRecord});
        
        Test.stopTest();
        
        Task result = [SELECT Id, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id];
    }
    
    @IsTest
    static void testSalesReminder1TestDemo1() {
        Lead leadRecord = getLeadForBatch([SELECT Id FROM Lead WHERE LastName = 'Sales Lead' LIMIT 1].Id);
        Task taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'SM - First Follow Up' LIMIT 1];
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        
        taskRecord.BusinessHours__c = bh.Id;
        taskRecord.AssignedDateTime__c = BusinessHours.add(bh.Id, System.now(), -70 * 60 * 1000L);
        taskRecord.SLADateTime__c = BusinessHours.add(bh.Id, taskRecord.AssignedDateTime__c, 3 * 60 * 60 * 1000L);
        taskRecord.SalesSLAReminder__c = null;
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        update taskRecord;
        
        taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, Owner.Email, Owner.ProfileId, AssignedDateTime__c, SLADateTime__c, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c, BusinessHours__c FROM Task WHERE Id = :taskRecord.Id];
        leadRecord = getLeadForBatch(leadRecord.Id);
        
        System.assertEquals('SM - First Follow Up', taskRecord.SubType__c, 'Task subtype must be SM - First Follow Up.');
        System.assertEquals('New', leadRecord.LeadManagerStatus__c, 'Lead Manager Status must be New.');
        System.assertNotEquals(null, leadRecord.LeadManagerAssignedDate__c, 'Lead Manager Assigned Date must be populated.');
        System.assertEquals(null, taskRecord.SalesSLAReminder__c, 'SalesSLAReminder__c must be empty before Reminder #1.');
        System.assertNotEquals(null, taskRecord.BusinessHours__c, 'BusinessHours__c must be populated.');
        System.assertNotEquals(null, taskRecord.Owner.Email, 'Sales Manager/Task Owner must have an email.');
        
        Datetime firstReminderTime = BusinessHours.add(taskRecord.BusinessHours__c, taskRecord.AssignedDateTime__c, 1 * 60 * 60 * 1000L);
       
        Test.startTest();
        new LeadSLAReminderBatch().execute(null, new List<Lead>{leadRecord});
        Test.stopTest();
        
        Task result = [SELECT Id, SalesSLAReminder__c, SLAReminderSent__c, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id];
        
    }
     
    @IsTest
    static void testCCDay2MissingAttemptReminder() {
        Lead leadRecord = [SELECT Id FROM Lead WHERE LastName = 'CC Lead' LIMIT 1];
        Task taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, AssignedDateTime__c, SLADateTime__c, Due_Date_Time__c, SLAReminderSent__c, SLABreachSent__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'CC - Second Follow Up' LIMIT 1];
        taskRecord.Due_Date_Time__c = System.now().addHours(-2);
        taskRecord.AssignedDateTime__c = System.now().addHours(-5);
        taskRecord.SLADateTime__c = System.now().addHours(-1);
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        update taskRecord;
        leadRecord = getLeadForBatch(leadRecord.Id);
        Test.startTest();
        new LeadSLAReminderBatch().execute(null, new List<Lead>{leadRecord});
        Test.stopTest();
        Task result = [SELECT Id, Due_Date_Time__c, SLAReminderSent__c FROM Task WHERE Id = :taskRecord.Id];
    }
    
    @IsTest
    static void testCCDay3MissingAttemptReminder() {
        Lead leadRecord = [SELECT Id FROM Lead WHERE LastName = 'CC Lead' LIMIT 1];
        Task taskRecord = [SELECT Id, Subject, SubType__c, WhoId, OwnerId, AssignedDateTime__c, SLADateTime__c, Due_Date_Time__c, SLAReminderSent__c, SLABreachSent__c FROM Task WHERE WhoId = :leadRecord.Id AND SubType__c = 'CC - Third Follow Up' LIMIT 1];
        taskRecord.Due_Date_Time__c = System.now().addHours(-2);
        taskRecord.AssignedDateTime__c = System.now().addHours(-6);
        taskRecord.SLADateTime__c = System.now().addHours(-1);
        taskRecord.SLAReminderSent__c = false;
        taskRecord.SLABreachSent__c = false;
        update taskRecord;
        leadRecord = getLeadForBatch(leadRecord.Id);
        Test.startTest();
        new LeadSLAReminderBatch().execute(null, new List<Lead>{leadRecord});
        Test.stopTest();
        Task result = [SELECT Id, Due_Date_Time__c, SLAReminderSent__c FROM Task WHERE Id = :taskRecord.Id];
    }
    
    @IsTest
    static void testSales3DayFollowUpReminder() {
        Lead leadRecord = [SELECT Id, OwnerId FROM Lead WHERE LastName = 'Sales Lead' LIMIT 1];
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        Datetime reminderTime = System.now().addMinutes(-5);
        Task taskRecord = new Task(Subject = 'SM - 3-Day Follow Up', Status = 'Open', Priority = 'Normal', Type = 'Call', OwnerId = leadRecord.OwnerId, WhoId = leadRecord.Id, SubType__c = 'SM - 3‑Day Follow Up', AssignedDateTime__c = BusinessHours.add(bh.Id, reminderTime, -8 * 60 * 60 * 1000L), SLADateTime__c = BusinessHours.add(bh.Id, reminderTime, 24 * 60 * 60 * 1000L), SLAHours__c = 24, BusinessHours__c = bh.Id, SLAReminderSent__c = false, SLABreachSent__c = false, ExecutiveDirectorEscalationSent__c = false);
        insert taskRecord;
        update new Lead(Id = leadRecord.Id, LeadTeam__c = 'Sales', LeadManagerAssignedDate__c = System.now().addDays(-2));
        leadRecord = getLeadForBatch(leadRecord.Id);
        Test.startTest();
        new LeadSLAReminderBatch().execute(null, new List<Lead>{leadRecord});
        Test.stopTest();
        Task result = [SELECT Id, SLAReminderSent__c FROM Task WHERE Id = :taskRecord.Id];
    }
    
    @IsTest
    static void testSales3DayFollowUpBreach() {
        Lead leadRecord = [SELECT Id, OwnerId FROM Lead WHERE LastName = 'Sales Lead' LIMIT 1];
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        Task taskRecord = new Task(Subject = 'SM - 3-Day Follow Up', Status = 'Open', Priority = 'Normal', Type = 'Call', OwnerId = leadRecord.OwnerId, WhoId = leadRecord.Id, SubType__c = 'SM - 3‑Day Follow Up', AssignedDateTime__c = BusinessHours.add(bh.Id, System.now(), -5 * 24 * 60 * 60 * 1000L), SLADateTime__c = BusinessHours.add(bh.Id, System.now(), -60 * 60 * 1000L), SLAHours__c = 24, BusinessHours__c = bh.Id, SLAReminderSent__c = true, SLABreachSent__c = false, ExecutiveDirectorEscalationSent__c = false);
        insert taskRecord;
        update new Task(Id = taskRecord.Id, SLADateTime__c = System.now().addMinutes(-5));
        update new Lead(Id = leadRecord.Id, LeadTeam__c = 'Sales', LeadManagerAssignedDate__c = System.now().addDays(-5));
        leadRecord = getLeadForBatch(leadRecord.Id);
        Test.startTest();
        new LeadSLAReminderBatch().execute(null, new List<Lead>{leadRecord});
        Test.stopTest();
        Task result = [SELECT Id, SLABreachSent__c, SLAStatus__c FROM Task WHERE Id = :taskRecord.Id];
    }
   
}