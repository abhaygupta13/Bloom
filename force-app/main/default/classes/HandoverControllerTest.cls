@IsTest
public class HandoverControllerTest {
    @IsTest
    static void HandoverControllerTestMethod() {
        
        User testUser = [SELECT Id FROM User WHERE IsActive = true LIMIT 1];
      EmailTemplate emailTemplate;
      EmailTemplate nocEmailTemplate;
      
   System.runAs(testUser) {
            emailTemplate = TestDataFactory.createEmailTemplate('templateName');
            emailTemplate.DeveloperName = 'templateName_' + DateTime.now().getTime(); 
            emailTemplate.Subject = 'BCC Announcement';
            emailTemplate.HtmlValue = 'Hello {{{Handover__c.Customer_Name__c}}}, your unit {{{Handover__c.Unit_Code__c}}} is ready.';
            emailTemplate.Body = 'Hello {{{Handover__c.Customer_Name__c}}}, your unit {{{Handover__c.Unit_Code__c}}} is ready.';
            // -----------------------------------------------
            
            insert emailTemplate;
       
         nocEmailTemplate = TestDataFactory.createEmailTemplate('nocEmailTemplate');
            nocEmailTemplate.DeveloperName = 'templateName_noc' + DateTime.now().getTime(); 
            nocEmailTemplate.Subject = 'nocEmailTemplate';
            nocEmailTemplate.HtmlValue = 'Hellonoc {{{Handover__c.Customer_Name__c}}}, your unit {{{Handover__c.Unit_Code__c}}} is ready.';
            nocEmailTemplate.Body = 'Hello {{{Handover__c.Customer_Name__c}}}, your unit {{{Handover__c.Unit_Code__c}}} is ready.';
            // -----------------------------------------------
            
            insert nocEmailTemplate;
        }
        
        User u = new User();
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
            Profile p = [SELECT Id FROM Profile WHERE Name='HO Agent'];
            PermissionSet ps = [SELECT Id,Name FROM PermissionSet WHERE Name = 'Handover_HO_Agent'];
            
            u = new User(FirstName = 'Ho Agent', LastName='User', Alias = 'op', Email='hoagent@bloom.com', EmailEncodingKey='UTF-8',ProfileId = p.Id, 
                         LocaleSidKey = 'en_US', LanguageLocaleKey='en_US', TimeZoneSidKey='America/Los_Angeles', UserName='hoagent@bloom.com.u1');
            insert u;
            
            insert new PermissionSetAssignment(AssigneeId = u.Id,PermissionSetId = ps.Id);

        User crmUser = new User();
        System.runAs ( new User(Id = UserInfo.getUserId()) ) {
            Profile pr = [SELECT Id FROM Profile WHERE Name='CRM Operations'];
            PermissionSet psi = [SELECT Id,Name FROM PermissionSet WHERE Name = 'Handover_CRM_Team'];
           
            
            crmUser = new User(FirstName = 'CRM', LastName='User', Alias = 'op', Email='crmUser@bloom.com', EmailEncodingKey='UTF-8',ProfileId = pr.Id, 
                               LocaleSidKey = 'en_US', LanguageLocaleKey='en_US', TimeZoneSidKey='America/Los_Angeles', UserName='crmUser@bloom.com.u1');
            insert crmUser;
            
            insert new PermissionSetAssignment(AssigneeId = crmUser.Id,PermissionSetId = psi.Id);
        }
        
      
        
        Project__c project = new Project__c(
            Name = 'Test Project',
            Office_Location__c = 'Test Location',
            isHandoverAvailable__c=true
        );
        insert project;
        
       //   EmailTemplate emailTemplate  = TestDataFactory.createEmailTemplate('templateName');
       //     insert emailTemplate;
           
        
        
        HandoverPhase__c  hphase = new HandoverPhase__c();
        hphase.Project__c = project.id;
        hphase.NOCCHOEmailtemplateId__c = nocEmailTemplate.id;
        hphase.DoorNumberClarificationrequired__c= true;
        hphase.Name = 'Test';
        hphase.BCCRequired__c= true;
        hphase.BCCEmailTemplateId__c = emailTemplate.id;
        insert hphase;
        
        // Create a Unit
        Unit__c unit = new Unit__c(
            Name = 'Unit Test A1435',
            SAP_Unit_Number__c = 'SAP12345',
            Project__c= project.id,
            Status__c = 'Available',
            handoverPhase__c = hphase.Id
        );
        insert unit;
            
             PaymentPlan__c  pp = new PaymentPlan__c();
        pp.Name ='July Plan';
        pp.Unit__c= unit.id;
        pp.Description__c ='Test Description';
        pp.Description__c = 'Test';
        pp.IsActive__c = 'NO';
        pp.BrokerPortalFlag__c = True;
        pp.Classification__c = Constants.PAYMENT_PLAN_TYPE_STANDARD;
        
        insert pp;
         Unit__c unit1 = new Unit__c(
            Name = 'Unit Test A14354',
            SAP_Unit_Number__c = 'SAP123455',
            Project__c= project.id,
             handoverPhase__c = hphase.Id,
            Status__c = 'Available'
        );
        insert unit1;
        
        
        Schema.RecordTypeInfo recordTypeInfo = Schema.getGlobalDescribe().get('Account').getDescribe().getRecordTypeInfosByDeveloperName().get('PersonAccount');
        
        Account acc = new Account();
        acc.LastName = 'Test Acc';
        acc.RecordTypeId = recordTypeInfo.getRecordTypeId();
        acc.PersonEmail = 'test@gmail.com';
        acc.PersonMailingStreet = 'Al Reem Island';
        acc.PersonMailingCity = 'Abu Dhabi';
        acc.PersonMailingState = 'Abu Dhabi';
        acc.PersonMailingPostalCode = '00000';
        acc.PersonMailingCountry = 'United Arab Emirates';
        insert acc;
            
         PaymentInstallments__c ppi = new PaymentInstallments__c();
        ppi.BrokerPayoutPercentage__c =100;
        ppi.Description__c = 'test description';
        ppi.InstallmentNumber__c = 1;
        ppi.InstallmentPercentage__c=100;
        ppi.PaymentPlan__c = pp.id;
        ppi.InstallmentPercentage__c=100;
        ppi.Condition_Type__c='P012';
        insert ppi;
        
        pp.IsActive__c = 'Yes';
        Update pp;
        
        
        
        SalesOrder__c sc = new SalesOrder__c();
        sc.Name ='Test sales order';
        sc.Unit__c = unit.Id;
        sc.Account__c = acc.Id;
        insert sc;
            
             InstallmentLines__c installmentLines = new InstallmentLines__c();
        installmentLines.PaymentPlan__c = pp.id;
        installmentLines.PaymentInstallments__c =ppi.Id;
        installmentLines.SalesOrder__c = sc.id;
        installmentLines.Description__c='4th Installment';
        installmentLines.InstallmentAmount__c = 100000;
        installmentLines.LPCCutOffAmt__c =0;
        installmentLines.MinInvAmtrem__c =100;
        installmentLines.LPCRate__c =12;
        installmentLines.InstallmentPercentage__c = 25;
        installmentLines.BrokerPayoutPercentage__c = 20;
        installmentLines.Description__c = 'Description';
        installmentLines.RevisedDate__c=null;
        installmentLines.Send_to_SAP__c = true;
        installmentLines.GracePeriod__c=1;
        installmentLines.InstallmentAmount__c =70000;
        installmentLines.Inst_inc_tax_in_words__c  = '';
        installmentLines.InstallmentDate__c= Date.today() - 12;
        installmentLines.AmountReceived__c=1500;
        installmentLines.Installment_Type__c='Installment';
        installmentLines.Type__c='Handover';
        
        insert installmentLines;
        
        
        unit.Active_Sales_Order__c = sc.Id;
        unit.RelatedSalesOrder__c = sc.Id;
        unit.Status__c = 'Sold';
        update unit;
        
        unit1.Status__c = 'Sold';
        update unit1;
        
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
        
        Group hoQueue;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            hoQueue = new Group(Name = 'HO Test Queue', DeveloperName = 'HO_Test_Queue_' + DateTime.now().getTime(), Type = 'Queue');
            insert hoQueue;
            insert new QueueSobject(QueueId = hoQueue.Id, SobjectType = 'Handover__c');
            insert new GroupMember(GroupId = hoQueue.Id, UserOrGroupId = crmUser.Id);
        }
        
         ServiceCatalog__c  servicecatalog = new ServiceCatalog__c();
        servicecatalog.ProcessFlowType__c= 'Handover';
        servicecatalog.ProcessType__c = 'Sales';
        servicecatalog.Active__c= true;
        servicecatalog.RecordTypeDevName__c = 'Non PHPP';
        insert servicecatalog;
        
        
       
        
        // Create a Handover record
        Handover__c handover1 = new Handover__c(
            Name = 'Test Handover',
            Customer_Email__c = 'test@example.com',
            OwnerId = crmUser.id,
            ServiceCatalog__c = servicecatalog.Id,
            Is_Orientation_Letter_Sent__c = false,
            Is_BCC_Announcement_Sent__c =false,
            Unit__c = unit.Id,
            CRM_Team_Assigned_User__c= crmUser.id,
            HO_Agent_Assigned_User__c= u.id,
            Project__c = project.Id,
            Customer_Availability_for_CHO__c = 'Customer Available',
            Unit_is_Ready__c=false,
            UnitCategory__c='Registered Unit',
            Is_Notice_of_Completion_Sent__c=false,
            Handover_Phase__c=hphase.id,
            Sub_Status__c= 'QA Snagging'
        );
        insert handover1;
        
        Handover__c handover2 = new Handover__c(
            Name = 'Test Handover 2',
            Customer_Email__c = 'test2@example.com',
            OwnerId = hoQueue.Id,
            ServiceCatalog__c = servicecatalog.Id,
            Is_Orientation_Letter_Sent__c = false,
            Is_BCC_Announcement_Sent__c = true,
            Unit__c = unit1.Id,
            CRM_Team_Assigned_User__c = crmUser.id,
            HO_Agent_Assigned_User__c = u.id,
            Project__c = project.Id,
            Customer_Availability_for_CHO__c = 'Customer Available',
            Unit_is_Ready__c = false,
            UnitCategory__c = 'Registered Unit',
            Is_Notice_of_Completion_Sent__c = false,
            Handover_Phase__c = hphase.id,
            Sub_Status__c = 'QA Snagging'
        );
        insert handover2;
        
        Task hoTask = new Task(
            Subject = 'Handover Task',
            WhatId = handover1.Id,
            OwnerId = userRecord.Id,
            Status = 'Open'
        );
        insert hoTask;
         
         Survey__c survey = new Survey__c();
        survey.Handover__c = handover1.id;
        survey.SurveyType__c = 'Handover Survey';
        survey.Link__c ='';
        insert survey;
        
        
        // Create ContentVersion and associated Document__c record
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Full Guideline Document',
            PathOnClient = 'FullGuidelineDocument.pdf',
            VersionData = Blob.valueOf('Full Guideline Document')
        );
        insert contentVersion;
        
        ContentVersion con = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id];
        
        // Create ContentVersion and associated Document__c record
        ContentVersion contentVersion1 = new ContentVersion(
            Title = 'QA Desnagging Report',
            PathOnClient = 'QA Desnagging Report.pdf',
            VersionData = Blob.valueOf('QA Desnagging Report')
        );
        insert contentVersion1;
        
        
        ContentVersion con1 = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion1.Id];
        
        DocumentType__c SOAdoctype = new DocumentType__c();
        SOAdoctype.Type__c = 'SOA';
        
        SOAdoctype.ObjectType__c = 'Handover';
        insert SOAdoctype;
        
        DocumentType__c BCCdoctype = new DocumentType__c();
        BCCdoctype.Type__c = 'BCC Announcement';
      
        BCCdoctype.ObjectType__c = 'Handover Phase';
        
        insert BCCdoctype;
        
        
        
        Document__c document = new Document__c(
            Document_Name__c = 'Full Guideline Document',
            Handover__c = handover1.Id,
            ContentDocumentId__c = con.ContentDocumentId,
            Content_Version_Id__c = con.Id
        );
        insert document;
        Document__c document2 = new Document__c(
            Document_Name__c = 'Full Guideline Document',
            Handover__c = handover1.Id,
            ContentDocumentId__c = con.ContentDocumentId,
            Content_Version_Id__c = con.Id
        );
        insert document2;
        
        Document__c document3 = new Document__c(
            Document_Name__c = 'QA Desnagging Report',
            Handover__c = handover1.Id,
            ContentDocumentId__c = con1.ContentDocumentId,
            Content_Version_Id__c = con1.Id
        );
        insert document3;
        
        Document__c document4 = new Document__c(
            Document_Name__c = 'CHO Desnagging Report',
            Handover__c = handover1.Id,
            ContentDocumentId__c = con.ContentDocumentId,
            Content_Version_Id__c = con.Id
        );
        
        
        insert document4;
        Document__c document5 = new Document__c(
            Document_Name__c = 'SOA',
            DocumentType__c= SOAdoctype.id,
            Handover__c = handover1.Id,
            ContentDocumentId__c = con.ContentDocumentId,
            Content_Version_Id__c = con.Id
        );
        insert document5;
        
        insert new ContentDocumentLink(
            ContentDocumentId = con.ContentDocumentId,
            LinkedEntityId = document5.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        Document__c document6 = new Document__c(
            Document_Name__c = 'BCC Announcement',
            DocumentType__c= BCCdoctype.id,
            Project__c= project.id,
            HandoverPhase__c=hphase.id,
            ContentDocumentId__c = con.ContentDocumentId,
            Content_Version_Id__c = con.Id
        );
        insert document6;
        Test.startTest();  
        System.runAs(crmUser){
            
            try {
                HandoverController.sendNOCCHOEmail(new list<id>{handover1.id},project.id,new List<Id>{sc.id});
            } catch (AuraHandledException e) {
                System.debug(LoggingLevel.ERROR, e.getMessage());
            }
            HandoverController.getProjects();
            HandoverController.getHandoverPhase(project.Id);
            HandoverController.getHandoverData(project.Id,hphase.id,'BCC');
            HandoverController.getHandoverData(project.Id,hphase.id,'NOC-CHO');
             HandoverController.validateForNextReview(handover1.id);
             HandoverController.updateHandoverOwner(handover1.id);
            HandoverController.updateNoticeOfCompletionDate(new List<id>{handover1.id});
             HandoverController.updateHandoverOwner(handover2.id);
             
             Map<String, Object> invalidReviewResponse = HandoverController.validateForNextReview(null);
             System.assertEquals('error', invalidReviewResponse.get('status'));
             
             Map<String, Object> invalidOwnerResponse = HandoverController.updateHandoverOwner(null);
             System.assertEquals('error', invalidOwnerResponse.get('status'));
             
             String emptyData = HandoverController.getHandoverData(project.Id, hphase.id, 'Other');
             System.assertEquals('[]', emptyData);
             
             try {
                 HandoverController.sendNOCCHOEmail(new List<Id>(), project.id, new List<Id>{sc.id});
             } catch (AuraHandledException e) {
                 System.debug(LoggingLevel.ERROR, e.getMessage());
             }
             
             Handover__c inMemoryHandover = new Handover__c(
                 Name = 'In Memory Handover',
                 NOC_Date__c = Date.today(),
                 HomeOrientationInvitationDate__c = Date.today()
             );
             inMemoryHandover.Account__r = new Account(Name = 'Test Account');
             inMemoryHandover.Project__r = new Project__c(Name = 'Test Project');
             inMemoryHandover.Unit__r = new Unit__c(Name = 'Test Unit');
             String dynamicBody = HandoverController.getDynamicBody(
                 'Hello {{{Handover__c.Name}}} {{{Handover__c.NOC_Date__c}}} {{{Handover__c.HomeOrientationInvitationDate__c}}}',
                 inMemoryHandover, 1000, 50, 1050
             );
             String dynamicSubject = HandoverController.getDynamicSubject('Subject {{{Handover__c.Name}}}', inMemoryHandover);
             System.assert(dynamicBody.contains('In Memory Handover'));
             System.assert(dynamicSubject.contains('In Memory Handover'));
            try {
                HandoverController.sendBCCEmails(new list<id>{handover1.id});
            } catch (AuraHandledException e) {
                System.debug(LoggingLevel.ERROR, e.getMessage());
            }
            
         
           
           Test.stopTest();
            
            
        }
    }
    
    }}