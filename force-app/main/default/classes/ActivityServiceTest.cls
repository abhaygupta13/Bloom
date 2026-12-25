@isTest
public class ActivityServiceTest {
    @testSetup
    static void setupTestData() {
        
        SMSTemplate__c sm = new SMSTemplate__c(SenderNumber__c = '12233', Body__c = 'Test', Name = 'ADHA Lead Appointment Confirmation SMS');
      	insert sm;
        // Create test Account and Contact as WhatId-related objects for the Event
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create Contact with Email
        Contact testContact = new Contact(LastName = 'Test Contact', Email = 'sonali.sengar@test.com');
        insert testContact;

        Project__c project = new Project__c(
            Name = 'Test Project',
            Office_Location__c = 'Test Location',
            isHandoverAvailable__c = true
        );
        insert project;

        //   EmailTemplate emailTemplate  = TestDataFactory.createEmailTemplate('templateName');
        //     insert emailTemplate;

        // Create a Unit
        Unit__c unit = new Unit__c(
            Name = 'Unit Test A1435',
            SAP_Unit_Number__c = 'SAP12345',
            Project__c = project.id,
            Status__c = 'Available'
        );
        insert unit;

        SalesOrder__c sc = new SalesOrder__c();
        sc.Name = 'Test sales order';
        sc.Unit__c = unit.Id;
        sc.Account__c = testAccount.Id;
        insert sc;

        unit.Active_Sales_Order__c = sc.Id;
        unit.RelatedSalesOrder__c = sc.Id;
        update unit;

        Profile profileCRM = [SELECT Id FROM Profile WHERE Name = 'CRM Operations'];

        User userRecord = new User(
            Alias = 'zaki',
            Email = 'zakial@gmail.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Zaki Al Bakri',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = profileCRM.Id,
            TimeZoneSidKey = 'Asia/Dubai',
            UserName = 'zaki.al.bakri@example.com'
        );
        insert userRecord;

        ServiceCatalog__c servicecatalog = new ServiceCatalog__c();
        servicecatalog.ProcessFlowType__c = 'Handover';
        servicecatalog.ProcessType__c = 'Sales';
        servicecatalog.Active__c = true;
        servicecatalog.RecordTypeDevName__c = 'Handover';
        insert servicecatalog;

        ServiceCatalog__c servicecatalog2 = new ServiceCatalog__c();
        servicecatalog2.ProcessFlowType__c = 'Handover';
        servicecatalog2.ProcessType__c = 'Sales';
        servicecatalog2.Active__c = true;
        servicecatalog2.RecordTypeDevName__c = 'Non PHPP';
        insert servicecatalog2;

        // Create a Handover record
        Handover__c handover1 = new Handover__c(
            Name = 'Test Handover',
            Customer_Email__c = 'test@example.com',
            ServiceCatalog__c = servicecatalog.Id,
            Is_Orientation_Letter_Sent__c = false,
            Is_BCC_Announcement_Sent__c = false,
            Unit__c = unit.Id,
            Project__c = project.Id,
            Customer_Availability_for_CHO__c = 'Customer Available',
            Unit_is_Ready__c = false,
            UnitCategory__c = 'Registered Unit',
            Is_Notice_of_Completion_Sent__c = false,
            Sub_Status__c = 'QA Snagging'
        );
        insert handover1;

        // Create test Events related to the test Account
        Event event1 = new Event(
            WhatId = testAccount.Id,
            Subject = 'Test Event 1',
            StartDateTime = DateTime.now(),
            EndDateTime = DateTime.now().addHours(2)
        );
        Event event2 = new Event(
            WhatId = testAccount.Id,
            Subject = 'Test Event 2',
            StartDateTime = DateTime.now().addDays(1),
            EndDateTime = DateTime.now().addDays(1).addHours(2)
        );
        insert new List<Event>{ event1, event2 };

        Lead testLead = TestDataFactory.createLead('Test', '9843216782', 'test@gmail.com');
        insert testLead;

        Task testTask = new Task(
            Subject = 'Day 1 Call 1 - Follow Up',
            Status = 'Open',
            OwnerId = UserInfo.getUserId(),
            WhoId = testLead.Id
        );
        insert testTask;

        Task HandovertestTask = new Task(
            Subject = 'Day 1 Call 1 - Follow Up',
            Status = 'Open',
            OwnerId = UserInfo.getUserId(),
            WhatId = handover1.Id
        );
        insert HandovertestTask;

        Id caseRecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
            .get('Post_Sale_Payment_Deferral')
            .getRecordTypeId();
        SalesOrder__c testSalesOrder1 = new SalesOrder__c(
            Name = 'Test Sales Order1',
            Status__c = 'Sold',
            //Offer__c = testOfferPromotion.Id,
            Account__c = testAccount.Id,
            IsDefaulted__c = true
        );
        insert testSalesOrder1;
        // Create test ServiceCatalog record
        ServiceCatalog__c testServiceCatalog = new ServiceCatalog__c(
            Name = 'Test Service Catalog',
            Type__c = 'Service Request',
            Category__c = 'Financial - Payment Service',
            SubCategory__c = 'Postpone/Defer payment',
            RecordTypeDevName__c = 'Post_Sale_Payment_Deferral'
        );
        insert testServiceCatalog;
        Case testCase = new Case(
            CurrencyIsoCode = 'AED',
            Origin = 'Walk-In',
            RecordTypeId = caseRecordTypeId,
            Sales_Order__c = testSalesOrder1.Id,
            CaseType__c = 'Service Request',
            ServiceCatalog__c = testServiceCatalog.Id,
            Case_Contact_Name__c = testContact.Id,
            ContactId = testContact.Id
        );
        insert testCase;
        // Create test ServiceAction record
        ServiceAction__c testServiceAction = new ServiceAction__c(
            ServiceCatalog__c = testServiceCatalog.Id,
            TaskType__c = 'Post Sale Payment Deferral',
            TaskSubType__c = 'CRM Team Task',
            TaskSubject__c = 'Test Task Subject',
            Department__c = 'CRM',
            Due_in_days__c = 2,
            Order__c = 1
        );
        insert testServiceAction;
    }

    @isTest
    static void testGetEventByWhatId() {
        // Get the test Account ID
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Lead objlead = [SELECT Id FROM Lead LIMIT 1];
        Handover__c handover = [SELECT id FROM Handover__c LIMIT 1];
        ServiceAction__c ServiceAction = [
            SELECT id, TaskSubType__c
            FROM ServiceAction__c
            LIMIT 1
        ];
        Set<Id> setLeadId = new Set<Id>{ objLead.Id };
        Task objTask = [SELECT ID, WhoId FROM Task WHERE WhoId = :objlead.Id];
        Set<Id> setTaskId = new Set<Id>{ objTask.Id };

        Task testTask = new Task(
            Subject = 'Day 1 Call 1 - Follow Up',
            Status = 'Open',
            OwnerId = UserInfo.getUserId(),
            WhoId = objlead.Id
        );
        List<Task> lstTask = new List<Task>{ testTask };
        // Call the method to get events by WhatId
        Test.startTest();
        ActivityService service = ActivityService.getInstance();
        List<Event> events = service.getEventByWhatId(new Set<Id>{ testAccount.Id });
        Event event1 = new Event(
            WhatId = testAccount.Id,
            Subject = 'Test Event 1',
            StartDateTime = DateTime.now(),
            EndDateTime = DateTime.now().addHours(2)
        );
        List<Event> lstEvent = new List<Event>{ event1 };
        service.getTasksByWhoIds(setleadId);
        service.getTasksById(objTask.Id);
        service.getTasksByIds(setTaskId);
        service.updateTask(objTask);
        service.insertTasks(lstTask);
        //service.insertTasksWithoutTrigger(lstTask);
        service.upsertTasks(lstTask);
        service.getTasksBySubjectAndWhoId(setleadId, 'Test');
        service.insertEvents(lstEvent);
        service.fetchCompletedTaskFromServiceAction(ServiceAction, ServiceAction.Id);
        service.updateTasks(lstTask);
        service.upsertTasksWithoutTrigger(lstTask);
        Test.stopTest();
    }

    @isTest
    static void testDeleteEvents() {
        // Query test Events
        List<Event> events = [SELECT Id FROM Event LIMIT 2];

        // Call the method to delete the events
        Test.startTest();
        ActivityService service = ActivityService.getInstance();
        service.deleteEvents(events);
        Test.stopTest();

        // Verify that the events were deleted
        Integer eventCount = [SELECT COUNT() FROM Event WHERE Id IN :events];
        System.assertEquals(0, eventCount, 'All events should have been deleted.');
    }

    @isTest
    static void testInsertEvents() {
        // Get the test Account ID for WhatId
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create new Event records
        List<Event> newEvents = new List<Event>{
            new Event(
                WhatId = testAccount.Id,
                Subject = 'Inserted Event 1',
                StartDateTime = DateTime.now().addDays(2),
                EndDateTime = DateTime.now().addDays(2).addHours(2)
            ),
            new Event(
                WhatId = testAccount.Id,
                Subject = 'Inserted Event 2',
                StartDateTime = DateTime.now().addDays(3),
                EndDateTime = DateTime.now().addDays(3).addHours(2)
            )
        };

        // Call the method to insert events
        Test.startTest();
        ActivityService service = ActivityService.getInstance();
        List<Event> insertedEvents = service.insertEvents(newEvents);
        Test.stopTest();

        // Verify that the events were inserted and have valid IDs
        System.assertEquals(2, insertedEvents.size(), 'There should be 2 inserted events.');
        for (Event evt : insertedEvents) {
            System.assertNotEquals(null, evt.Id, 'The inserted event should have an ID.');
        }
    }

    @isTest
    static void testgetOpenTasksBywhatIds() {
        Case caseObj = [SELECT Id, Status FROM Case LIMIT 1];
        Id caseId = caseObj.id;

        Task crmTask = new Task(
            Status = 'Completed',
            Type__c = 'Post Sale Payment Deferral',
            SubType__c = 'CRM Team Task',
            WhatId = caseId
        );
        insert crmTask;
        Task financeTask = new Task(
            Status = 'Open',
            Type__c = 'Post Sale Payment Deferral',
            SubType__c = 'Finance Team Task',
            WhatId = caseId
        );

        ServiceAction__c sa = [
            SELECT id, TaskSubject__c, Order__c, FinalTask__c, TaskType__c, TaskSubType__c
            FROM ServiceAction__c
        ];

        Id defaultBHId = MetadataService.getInstance().getAppSettingTextValue('DefaultBusinessHoursId');
        Date nextBusinessDate = BusinessHoursService.getInstance().getNextBusinessDate(defaultBHId, System.now());
        Date nextDate = Date.today().addDays(1);
        String subject = 'CC';
        Date dueDate;
        // Call method under test
        Test.startTest();
        ActivityService.getInstance().getOpenTasksBywhatIds(new Set<Id>{ caseId });
        ActivityService.getInstance().getTasksByCaseIds(new Set<Id>{ caseId });
        ActivityService.getInstance().getEventByWhatIdAndType(new Set<Id>{ caseId }, new Set<String>{ 'Appointment' });
        ActivityService.getInstance().createTaskFromServiceAction(sa);
        ActivityService.getInstance().fetchTaskFromServiceAction(sa, String.valueOf(caseId));
        ActivityService.getInstance().fetchOpenTaskFromServiceAction(sa, String.valueOf(caseId));
        ActivityService.getInstance().fetchOpenTaskByCaseList(new List<Case>{ caseObj });
        ActivityService.getInstance().closeTasks(new List<Task>{ crmTask });
        ActivityService.getInstance().insertTasksWithoutTrigger(new List<Task>{ financeTask });
        //ActivityService.getInstance().getOpenTasksByOwner(caseId);
        //ActivityService.getInstance().fetchTasksFromServiceAction(sa,caseId);
        ActivityService.getInstance()
            .getActivity(subject, System.today(), nextBusinessDate, 'test', 'Open', 'type', 'low', 1, null, caseObj.id);
        ActivityService.getInstance().getActivityWithSLA(subject,System.today(),nextBusinessDate,'test','Open', 'type', 'low', 1,null, caseObj.id,null,null,null,null);

        Test.stopTest();
    }

    @IsTest
    static void testFetchLatestAndOpenTaskForCase() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Contact con = [SELECT Id FROM Contact LIMIT 1];
        User usr = [SELECT Id FROM User LIMIT 1];
        SalesOrder__c so = [SELECT Id FROM SalesOrder__c LIMIT 1];
        ServiceCatalog__c sc = [SELECT Id FROM ServiceCatalog__c LIMIT 1];

        Id rtId = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName()
            .get('Post_Sale_Payment_Deferral')
            .getRecordTypeId();

        Case caseObj = new Case(
            RecordTypeId = rtId,
            Origin = 'Walk-In',
            Status = 'New',
            CaseType__c = 'Service Request',
            ContactId = con.Id,
            Case_Contact_Name__c = con.Id,
            AccountId = acc.Id,
            Sales_Order__c = so.Id,
            ServiceCatalog__c = sc.Id,
            OwnerId = usr.Id
        );

        // Insert Case without trigger
        CaseService.getInstance().insertCaseWithoutTrigger(new List<Case>{ caseObj });

        Task openTask1 = new Task(
            Subject = 'Open Task 1',
            Status = 'Open',
            WhatId = caseObj.Id,
            OwnerId = usr.Id,
            Department__c = 'CRM',
            Type__c = 'Poor Knowledge',
            SubType__c = 'CRM Team Task 1',
            FinalTask__c = false
        );

        Task openTask2 = new Task(
            Subject = 'Open Task 2',
            Status = 'Open',
            WhatId = caseObj.Id,
            OwnerId = usr.Id,
            Department__c = 'Finance',
            Type__c = 'Poor Knowledge',
            SubType__c = 'CRM Team Task',
            FinalTask__c = true
        );

        insert new List<Task>{ openTask1, openTask2 };

        Test.startTest();

        List<Task> latestTask = ActivityService.getInstance().fetchLatestOpenTaskOnCase(caseObj.Id);

        List<Task> openTasks = ActivityService.getInstance().fetchOpenTaskForCase(caseObj);
        List<Task> openTasks2 = ActivityService.getInstance().getCRMTasksByCaseIds(new Set<Id>{caseObj.id});
        ActivityService.getInstance().updateTasksWithoutTrigger(openTasks2);
        ActivityService.getInstance().getOpenTaskForCaseByOrder(caseObj,2);
        Lead testLead = TestDataFactory.createLead('Test Customer', '0501234567', 'test@example.com');
        insert testLead;
        
        
        Test.stopTest();

        System.assertEquals(1, latestTask.size());
        System.assertEquals(caseObj.Id, latestTask[0].WhatId);

        System.assertEquals(2, openTasks.size());
        System.assertEquals(caseObj.Id, openTasks[0].WhatId);
    }

    @IsTest
    static void testCreateEventObj() {
        // Create Lead
        Lead testLead = TestDataFactory.createLead('Test Customer', '0501234567', 'test@example.com');
        insert testLead;

        // Create Appointment Slot
        List<AppointmentSlot__c> slots = TestDataFactory.createAppointmentSlots(
            1,
            'Available',
            UserInfo.getUserId(),
            Date.today().addDays(1)
        );
        AppointmentSlot__c testSlot = slots[0];

        DateTime startDateTime = DateTime.newInstance(2026, 1, 15, 10, 0, 0);

        DateTime endDateTime = DateTime.newInstance(2026, 1, 15, 11, 0, 0);
        // Call the method we are testing
        Test.startTest();
        Event resultEvent = ActivityService.getInstance()
            .createEventObj(
                testLead.Id,
                testSlot.Id,
                'Scheduled',
                startDateTime,
                endDateTime,
                'Test Appointment',
                'Appointment','Online'
            );
        ActivityService.getInstance().getEventIntegrationRecord(resultEvent, 'abc@gmail.com','Asia');
        Test.stopTest();

        System.assertNotEquals(null, resultEvent, 'Event should not be null');
        System.assertEquals(testLead.Id, resultEvent.WhoId, 'WhoId should match the Lead');
        System.assertEquals(testSlot.Id, resultEvent.AppointmentSlot__c, 'Appointment Slot should match');
        System.assertEquals('Scheduled', resultEvent.AppointmentStatus__c, 'Appointment status should match');
        System.assertEquals(startDateTime, resultEvent.StartDateTime, 'Start date/time should match');
        System.assertEquals(endDateTime, resultEvent.EndDateTime, 'End date/time should match');
        System.assertEquals('Test Appointment', resultEvent.Subject, 'Subject should match');
        System.assertEquals('Appointment', resultEvent.Type, 'Type should match');
    }

   /* @IsTest
    static void testUpdateEvents() {
        Lead testLead = TestDataFactory.createLead('Test Customer', '0501234567', 'test@example.com');
        insert testLead;

        Event testEvent = TestDataFactory.createAppointmentEvent(
            testLead.Id,
            DateTime.newInstance(2026, 1, 15, 10, 0, 0),
            DateTime.newInstance(2026, 1, 15, 11, 0, 0),
            'Test Location'
        );
        insert testEvent;

        testEvent.Subject = 'Updated Appointment';

        Test.startTest();
        List<Event> resultEvents = ActivityService.getInstance().updateEvents(new List<Event>{ testEvent });
        Test.stopTest();

        System.assertNotEquals(null, resultEvents, 'Event list should not be null');
        System.assertEquals(1, resultEvents.size(), 'Event list should contain one Event');

        Event updatedEvent = [SELECT Id, Subject FROM Event WHERE Id = :testEvent.Id];
        System.assertEquals('Updated Appointment', updatedEvent.Subject, 'Event Subject should be updated');
    }*/

        @IsTest
    static void testCreateAppointmentNotificationEmail() {

        Contact testContact = [SELECT Id, Name, Email FROM Contact LIMIT 1];

        User accountManager = [SELECT Id, Name, Phone FROM User WHERE Username = 'zaki.al.bakri@example.com' LIMIT 1];
        accountManager.Phone = '0501234567';

        EmailTemplate emailTemplate = new EmailTemplate(
            Name = 'Test Appointment Notification',
            DeveloperName = 'Test_Appointment_Notification',
            FolderId = UserInfo.getUserId(),
            TemplateType = 'custom',
            IsActive = true,
            Subject = 'Appointment Confirmation',
            HtmlValue = '<html><body>[Customer_Name] [Customer_Name_Arabic] [Date] [Slot_Time] [Location] [Manager_Name] [Manager_Number] [Type] [Link]</body></html>',
            Body = 'Appointment Confirmation'
        );
        insert emailTemplate;

        Event objEvent = new Event(
            WhoId = testContact.Id,
            Subject = 'Test Appointment',
            StartDateTime = System.now().addDays(1),
            EndDateTime = System.now().addDays(1).addHours(1),
            Location = 'Bloom Living',
            AppointmentMode__c = 'Online',
            MeetingLink__c = 'https://example.com/meeting'
        );

        Test.startTest();
        Messaging.SingleEmailMessage result = ActivityService.getInstance().createAppointmentNotificationEmail(emailTemplate, objEvent, 'Test Customer', 'Test Customer Arabic', null, accountManager);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals('Appointment Confirmation', result.getSubject());
        System.assert(result.getHtmlBody().contains('Test Customer'));
    }

    @IsTest
    static void testTaskQueryMethods() {
        Case caseObj = [SELECT Id FROM Case LIMIT 1];
        Handover__c handover = [SELECT Id FROM Handover__c LIMIT 1];
        ServiceAction__c sa = [SELECT Id, TaskSubType__c FROM ServiceAction__c LIMIT 1];

        Test.startTest();
        ActivityService service = ActivityService.getInstance();
        List<Task> handoverTasks = service.getOpenTaskForHandoverTeam(handover);
        List<Task> closedByDept = service.fetchClosedTaskByDept('CRM', String.valueOf(caseObj.Id));
        List<Task> saTasks = service.fetchTasksFromServiceAction(sa, String.valueOf(caseObj.Id));
        List<Task> ownerTasks = service.getOpenTasksByOwner(handover.Id);
        Test.stopTest();

        System.assertNotEquals(null, handoverTasks, 'List should not be null');
        System.assertNotEquals(null, closedByDept, 'List should not be null');
        System.assertNotEquals(null, saTasks, 'List should not be null');
        System.assertNotEquals(null, ownerTasks, 'List should not be null');
    }

    @IsTest
    static void testEventMethods() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        List<Event> existingEvents = [SELECT Id, Subject FROM Event WHERE WhatId = :testAccount.Id];

        Event singleEvent = new Event(
            WhatId = testAccount.Id,
            Subject = 'Single Inserted Event',
            StartDateTime = DateTime.now().addDays(5),
            EndDateTime = DateTime.now().addDays(5).addHours(1)
        );

        Test.startTest();
        ActivityService service = ActivityService.getInstance();
        Event inserted = service.insertEvent(singleEvent);
        Event nullEvent = service.insertEvent(null);

        for (Event evt : existingEvents) {
            evt.Subject = 'Updated ' + evt.Subject;
        }
        List<Event> updated = service.updateEvents(existingEvents);

        Set<Id> existingWhoIds = service.getExistingAppointmentWhoIds(new Set<Id>{ testLead.Id });
        Set<Id> emptyWhoIds = service.getExistingAppointmentWhoIds(null);
        List<Event> activeAppointments = service.getActiveAppointmentsByOwnerIds(
            new Set<Id>{ UserInfo.getUserId() },
            new Set<Id>{ inserted.Id }
        );
        Test.stopTest();

        System.assertNotEquals(null, inserted.Id, 'Event should be inserted');
        System.assertEquals(null, nullEvent, 'Null event should be returned as null');
        System.assertEquals(existingEvents.size(), updated.size(), 'All events should be updated');
        System.assertNotEquals(null, existingWhoIds, 'Set should not be null');
        System.assert(emptyWhoIds.isEmpty(), 'Null input should return an empty set');
        System.assertNotEquals(null, activeAppointments, 'List should not be null');
    }

    @IsTest
    static void testGetEventIntegrationRecordCancelled() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Event objEvent = new Event(
            WhatId = testAccount.Id,
            Subject = 'Cancelled Appointment',
            StartDateTime = DateTime.now().addDays(1),
            EndDateTime = DateTime.now().addDays(1).addHours(1),
            AppointmentStatus__c = 'Cancelled',
            Description = 'Test description'
        );

        Test.startTest();
        IntegrationRecord__c rec = ActivityService.getInstance()
            .getEventIntegrationRecord(objEvent, 'lead@example.com', 'Asia/Dubai');
        Test.stopTest();

        System.assertNotEquals(null, rec, 'Integration record should be returned');
    }

    @IsTest
    static void testGetActivityWithSLADateTime() {
        Lead testLead = [SELECT Id FROM Lead LIMIT 1];
        DateTime slaDate = DateTime.now().addHours(5);

        Test.startTest();
        Task withSlaDate = ActivityService.getInstance().getActivityWithSLA(
            'SLA Task', Date.today(), DateTime.now(), 'desc', 'Open', 'Call', 'High',
            1, UserInfo.getUserId(), testLead.Id, slaDate, null, null, 'CRM Team Task'
        );
        Task withSlaHours = ActivityService.getInstance().getActivityWithSLA(
            null, null, null, null, null, null, null,
            null, null, null, null, null, 4, null
        );
        Task blankActivity = ActivityService.getInstance().getActivity(
            null, null, null, null, null, null, null, null, null, null
        );
        Test.stopTest();

        System.assertNotEquals(null, withSlaDate.SLAHours__c, 'SLA hours should be calculated from SLA date');
        System.assertEquals('CRM Team Task', withSlaDate.SubType__c);
        System.assertEquals(4, withSlaHours.SLAHours__c.intValue(), 'SLA hours should be taken as given');
        System.assertEquals(null, blankActivity.Subject, 'Blank subject should stay null');
    }

    @IsTest
    static void testNullAndEmptyInputs() {
        ActivityService service = ActivityService.getInstance();

        Test.startTest();
        System.assertEquals(null, service.updateTasks(null));
        System.assertEquals(0, service.updateTasksWithoutTrigger(new List<Task>()).size());
        System.assertEquals(null, service.insertEvents(null));
        System.assertEquals(null, service.insertTasks(null));
        System.assertEquals(null, service.insertTasksWithoutTrigger(null));
        System.assertEquals(null, service.upsertTasksWithoutTrigger(null));
        System.assertEquals(null, service.upsertTasks(null));
        System.assertEquals(null, service.updateEvents(null));
        System.assertEquals(null, service.closeTasks(null));
        service.deleteEvents(null);
        System.assert(service.fetchOpenTaskByCaseList(new List<Case>()).isEmpty());
        Test.stopTest();
    }
}