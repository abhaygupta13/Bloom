/*****************************************************************************************
* Class         : LeadSLAReminderBatch
* Author        : Prashant Sahu
* Created Date  : 07/06/2026
*
* Description   : Lead SLA Reminder & Notification Batch
* This batch is responsible for processing all SLA reminder and breach
* notifications for Lead-related activities as per the Bloom Holding BRD.
* ---------------------------------------------------------------
* 1   : Contact Center SLA - Reminder, Breach, Day 2 Reminder, Day 3 Reminder

* 2  : Leasing SLA   - Reminder, Breach

* 3 : Sales SLA (3-Hour Lead Action / Reshuffling)
*          - Reminder #1, Reminder #2, Breach,
*            Head of Sales Escalation,
*            Executive Director Escalation

* 4: Sales SLA (3-Day Lead Follow-up)
*          - Reminder, Breach,
*            Head of Sales Escalation,
*            Executive Director Escalation
*****************************************************************************************/
/* Note: This batch sends reminder and escalation emails only.
*****************************************************************************************/
public without sharing class LeadSLAReminderBatch implements Database.Batchable<SObject>, Schedulable {
    
    private static final string LEAD_TEAM_SALES { get { return 'Sales'; } }
   
    private static final String TASK_SUBTYPE_CC_FIRST_FOLLOW_UP {get { return 'CC - First Follow Up'; }} 
    private static final String TASK_SUBTYPE_SM_SECOND_FOLLOW_UP {get { return 'SM - Second Follow Up'; }}    
    private static final String TASK_SUBTYPE_SM_THIRD_FOLLOW_UP {get { return 'SM - Third Follow Up'; }}     

    private static final Integer TIME_WINDOW_MINUTES = 15;
  
    private static final String TASK_SECOND_REMINDER_SENT = 'Second Reminder Sent';
    
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([SELECT Id, Status, IsConverted, OwnerId, Owner.Email, LeadTeam__c, LeadManagerStatus__c, BusinessHour__c, ReshuffleCount__c, FollowUpDate__c, Owner.ProfileId, ContactCentreLeadStatus__c, LeadManagerAssignedDate__c,
                                         WaitingListDate__c FROM Lead WHERE Status = 'In Progress' AND IsConverted = FALSE AND IsDraftLead__c = FALSE]);
    }
    
    public void execute(Database.BatchableContext bc, List<Lead> scope) {
        ActivityService objActivityService = ActivityService.getInstance();
        MetadataService objMetadataService = MetadataService.getInstance();
        EmailService objEmailService = EmailService.getInstance();
        BusinessHoursService objBHService = BusinessHoursService.getInstance();
        UserService objUserService = UserService.getInstance();
        
        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
        List<Task> updateTasks = new List<Task>();
        
        String contactCentreProfileIds = objMetadataService.getAppSettingTextValue('ContactCentreProfileId');
        String cxManagerEmail = objMetadataService.getAppSettingTextValue('CXManagerEmail');
        String leadManagementEmailId = objMetadataService.getAppSettingTextValue('LeadManagementEmail');
        String headOfSalesEmailId = objMetadataService.getAppSettingTextValue('headOfSalesEmail');
        String executiveDirectorEmailId = objMetadataService.getAppSettingTextValue('executiveDirectorEmail');
        List<String> leasingBreachCCEmails = new List<String>();
        String leasingBreachCCEmailIds = objMetadataService.getAppSettingTextValue('LeasingBreachCCEmails');
        if(String.isNotBlank(leasingBreachCCEmailIds)){
            for(String emailId : leasingBreachCCEmailIds.split(',')){
                if(String.isNotBlank(emailId)){
                    leasingBreachCCEmails.add(emailId.trim());
                }
            }
        }
        List<Id> contactCentreProfileIdList = new List<Id>();
        for(String profileId : contactCentreProfileIds.split(',')){
            contactCentreProfileIdList.add((Id)profileId.trim());
        }
        
        Id ccFirstContactReminderEmailTemplateId =objMetadataService.getAppSettingTextValue('CCFirstContactReminderEmailTemplate');
        Id noReplyOWDId = objMetadataService.getAppSettingTextValue('BloomNoReplyOWEmailId');
        Id ccFirstContactBreachEmailTemplateId =objMetadataService.getAppSettingTextValue('CCFirstContactBreachEmailTemplate');
        Id ccSecondAttemptDay2EmailTemplateId = objMetadataService.getAppSettingTextValue('CCSecondAttemptDay2EmailTemplate'); 
        Id ccThirdAttemptDay3EmailTemplateId = objMetadataService.getAppSettingTextValue('CCThirdAttemptDay3EmailTemplate');
        Id sales3HourSLABreachEmailTemplateId =objMetadataService.getAppSettingTextValue('Sales3HourSLABreachEmailTemplate');  
        Id salesFirstContactReminderEmailTemplateId = objMetadataService.getAppSettingTextValue('SalesFirstContactReminderEmailTemplate'); 
        Id salesSecondReminderEmailTemplateId =objMetadataService.getAppSettingTextValue('SalesSecondReminderEmailTemplate'); 
        Id executiveDirectorEscalationEmailTemplateId =objMetadataService.getAppSettingTextValue('ExecutiveDirectorEscalationEmailTemplate');  
        Id executiveDirector3DayEscalationEmailTemplateId = objMetadataService.getAppSettingTextValue('ED3DayEscalationEmailTemplate');
        Id sales1WorkingDayReminderEmailTemplateId =objMetadataService.getAppSettingTextValue('Sales1WorkingDayReminderEmailTemplate');
        Id sales3WorkingDayBreachEmailTemplateId =objMetadataService.getAppSettingTextValue('Sales3WorkingDayBreachEmailTemplate'); 
        Id leasingFirstContactReminderEmailTemplateId =objMetadataService.getAppSettingTextValue('LeasingFirstContactReminderEmailTemplate');
        Id leasingFirstContactBreachEmailTemplateId =objMetadataService.getAppSettingTextValue('LeasingFirstContactBreachEmailTemplate');
        Id leasingFirstContactReminder16HoursEmailTemplateId = objMetadataService.getAppSettingTextValue('LeasingFirstContactReminder16HrTemplate');
        Id HeadOfSalesUserId = objMetadataService.getAppSettingTextValue('HeadOfSalesUserId');
        
        Set<Id> ownerIds = new Set<Id>();
        Set<Id> leadIds = new Set<Id>();
        
        for(Lead objLead : scope) {
            if (objLead.OwnerId != null && objLead.OwnerId.getSObjectType() == User.SObjectType) {
                ownerIds.add(objLead.OwnerId);
            }
            leadIds.add(objLead.Id);
        }

        Map<Id, List<Task>> leadTaskMap = new Map<Id, List<Task>>();
        if (!leadIds.isEmpty()) {
            for (Task taskRecord : objActivityService.getOpenSLATasksByWhoIds(leadIds)) {
                if (!leadTaskMap.containsKey(taskRecord.WhoId)) {
                    leadTaskMap.put(taskRecord.WhoId, new List<Task>());
                }
                leadTaskMap.get(taskRecord.WhoId).add(taskRecord);
            }
        }

        Map<Id, User> ownerUserMap = new Map<Id, User>();
        if(!ownerIds.isEmpty()) {
            ownerUserMap = new Map<Id, User>(objUserService.getUsersByIds(ownerIds));
        }
        
        Map<Id, Lead> leadsToUpdate = new Map<Id, Lead>();
        for(Lead objLead : scope) {
            List<Task> taskList = leadTaskMap.containsKey(objLead.Id) ? leadTaskMap.get(objLead.Id) : new List<Task>();
            User ownerUser = ownerUserMap.get(objLead.OwnerId);

            if(!taskList.isEmpty()) {
                for(Task taskRecord : taskList){ 
                    // CONTACT CENTER SLA (BRD Section 5)
                    if(objLead.Owner.profileId != null && objLead.Status == 'In Progress' && contactCentreProfileIdList.contains(objLead.Owner.profileId) ){
                        List<String> ownerEmails = new List<String>();   
                        List<String> ccManagerEmails = new List<String>();
                        List<String> agentManagerEmails = new List<String>();

                        if(objLead.Owner.Email != null){
                            ownerEmails.add(objLead.Owner.Email);
                        }

                        // NEW ADDED - Manager Email from Owner's Manager
                        if(objLead.Owner != null && ownerUser.Manager != null && ownerUser.Manager.Email != null){
                            ccManagerEmails.add(ownerUser.Manager.Email);
                            agentManagerEmails.add(ownerUser.Manager.Email);
                        }
                        
                        // NEW ADDED - CX Manager Email from Custom Metadata
                        if(String.isNotBlank(cxManagerEmail)){
                            ccManagerEmails.add(cxManagerEmail);
                        }
                        if(taskRecord.SLADateTime__c != null){
                            // BRD 5.4 - First Contact Reminder    (1 hour before SLA breach)
                            Datetime reminderTime = taskRecord.SLADateTime__c.addHours(-1);
                            if(!taskRecord.SLAReminderSent__c && taskRecord.SubType__c == TASK_SUBTYPE_CC_FIRST_FOLLOW_UP && System.now() >= reminderTime && System.now() <= reminderTime.addMinutes(TIME_WINDOW_MINUTES) && !ownerEmails.isEmpty()){
                                Messaging.SingleEmailMessage ccReminderMail = objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(ccFirstContactReminderEmailTemplateId, noReplyOWDId, null, taskRecord.WhoId, ownerEmails, agentManagerEmails, null);
                                ccReminderMail.setTreatTargetObjectAsRecipient(false);
                                emailList.add(ccReminderMail);
                                taskRecord.SLAReminderSent__c = true;
                                taskRecord.SLAReminderSentAt__c = System.now();
                                updateTasks.add(taskRecord);
                                
                            }
                            // BRD 5.4 - First Contact Breach    (SLA expiry) 
                            if(!taskRecord.SLABreachSent__c && taskRecord.SubType__c == TASK_SUBTYPE_CC_FIRST_FOLLOW_UP && System.now() > taskRecord.SLADateTime__c && System.now() <= taskRecord.SLADateTime__c.addMinutes(TIME_WINDOW_MINUTES) && !ccManagerEmails.isEmpty() && taskRecord.SLAStatus__c.contains('Breached')){
                                emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(ccFirstContactBreachEmailTemplateId, noReplyOWDId, null, taskRecord.WhoId, ccManagerEmails, ownerEmails, null))); 
                                
                                taskRecord.SLABreachSent__c = true;
                                taskRecord.SLABreachSentAt__c = System.now();
                                updateTasks.add(taskRecord);
                            }
                        }
                        if(taskRecord.Due_Date_Time__c != null){
                            // BRD 5.4 - Second Attempt Missing   (End of Day 2) 
                            if(!taskRecord.SLAReminderSent__c && taskRecord.SubType__c == 'CC - Second Follow Up' && System.now() > taskRecord.Due_Date_Time__c && !ccManagerEmails.isEmpty()){       
                                emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(ccSecondAttemptDay2EmailTemplateId, noReplyOWDId, null, taskRecord.WhoId, new List<String>{ownerUser.Manager.Email}, null, null))); 
                                taskRecord.SLAReminderSent__c = true;
                                taskRecord.SLAReminderSentAt__c = System.now();
                                updateTasks.add(taskRecord);
                            }
                            
                            // BRD 5.4 - Third Attempt Missing    (End of Day 3)   
                            if(!taskRecord.SLAReminderSent__c && taskRecord.SubType__c == 'CC - Third Follow Up' && System.now() > taskRecord.Due_Date_Time__c && !ccManagerEmails.isEmpty() ){     
                                emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(ccThirdAttemptDay3EmailTemplateId, noReplyOWDId, null, taskRecord.WhoId,new List<String>{ownerUser.Manager.Email}, null, null))); 
                                taskRecord.SLAReminderSent__c = true;
                                taskRecord.SLAReminderSentAt__c = System.now();
                                updateTasks.add(taskRecord);
                            }
                        }
                    }
                    
                    // (BRD Section 6)  (LEASING SLA) 
                    if(objLead.LeadTeam__c != null && objLead.LeadTeam__c != LEAD_TEAM_SALES && objLead.ContactCentreLeadStatus__c == 'Qualified') {
                        if(taskRecord.SubType__c == 'LO - First Follow Up') {
                            // BRD 6.2 - Reminders     // Trigger : 8 and 16 Working Hours after assignment        // To : Leasing Agent
                            if(objLead.LeadManagerAssignedDate__c != null && objLead.Owner.Email != null) {
                                List<String> ownerEmails = new List<String>{ objLead.Owner.Email };
                                Datetime reminderTime = objBHService.getBusinessReminderTime(taskRecord.BusinessHours__c, taskRecord.AssignedDateTime__c, 8);
                                Datetime secondReminderTime = objBHService.getBusinessReminderTime(taskRecord.BusinessHours__c, taskRecord.AssignedDateTime__c, 16);
                                
                                if(System.now() >= reminderTime && System.now() <= reminderTime.addMinutes(TIME_WINDOW_MINUTES) && !taskRecord.SLAReminderSent__c) {
                                    emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(leasingFirstContactReminderEmailTemplateId,noReplyOWDId,null,taskRecord.WhoId,ownerEmails,null,null)));
                                    taskRecord.SLAReminderSent__c = true;
                                    taskRecord.SLAReminderSentAt__c = System.now();
                                    taskRecord.SalesSLAReminder__c = 'First Reminder Sent';
                                    updateTasks.add(taskRecord);
                                }
                                
                                if(System.now() >= secondReminderTime && System.now() <= secondReminderTime.addMinutes(TIME_WINDOW_MINUTES) && taskRecord.SalesSLAReminder__c != TASK_SECOND_REMINDER_SENT) {
                                    emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(leasingFirstContactReminder16HoursEmailTemplateId,noReplyOWDId,null,taskRecord.WhoId,ownerEmails,null,null)));
                                    taskRecord.SalesSLAReminder__c = TASK_SECOND_REMINDER_SENT;
                                    updateTasks.add(taskRecord);
                                }
                            }
                            // BRD 6.2 - Breach     // Trigger : 24 Working Hours      // To : Leasing Manager
                            if(taskRecord.SLADateTime__c != null && !taskRecord.SLABreachSent__c && System.now() >= taskRecord.SLADateTime__c && System.now() <= taskRecord.SLADateTime__c.addMinutes(TIME_WINDOW_MINUTES) && taskRecord.SLAStatus__c.contains('Breached')){  
                                emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(leasingFirstContactBreachEmailTemplateId,noReplyOWDId,null,taskRecord.WhoId,new List<String>{ownerUser.Manager.Email},leasingBreachCCEmails,null)));
                                taskRecord.SLABreachSent__c = true;
                                taskRecord.SLABreachSentAt__c = System.now();
                                updateTasks.add(taskRecord);
                            }
                        }  
                    }
                    
                    //(BRD Section 7) (SALES SLA) 
                    if(objLead.LeadTeam__c != null && objLead.LeadTeam__c == LEAD_TEAM_SALES && taskRecord.SubType__c == 'SM - First Follow Up'){
                        // BRD 7.1 - Reminder #1     //Trigger : 1 Hour After Assignment     //To : Sales Manager // CC : Head of Sales, Lead Management
                        if(objLead.LeadManagerAssignedDate__c != null && objLead.LeadManagerStatus__c == 'New' && String.isEmpty(taskRecord.SalesSLAReminder__c)){
                            
                            Datetime firstReminderTime = objBHService.getBusinessReminderTime( taskRecord.BusinessHours__c, taskRecord.AssignedDateTime__c, 1 );   
                            if( String.isBlank(taskRecord.SalesSLAReminder__c) && System.now() >= firstReminderTime && System.now() <= firstReminderTime.addMinutes(TIME_WINDOW_MINUTES)){
                                List<String> ccManagerEmails = new List<String>();
                                List<String> ownerEmails = new List<String>(); 
                                
                                if(objLead.Owner.Email != null){
                                    ownerEmails.add(objLead.Owner.Email);
                                }
                                ccManagerEmails.add(leadManagementEmailId);
                                ccManagerEmails.add(headOfSalesEmailId);
                                if(!ownerEmails.isEmpty()){
                                    emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(salesFirstContactReminderEmailTemplateId,noReplyOWDId,null,taskRecord.WhoId,ownerEmails,ccManagerEmails,null))); 
                                    taskRecord.SalesSLAReminder__c = 'First Reminder Sent';   
                                    updateTasks.add(taskRecord);
                                }
                            }
                        }
                        
                        
                        // BRD 7.1 - Reminder #2     // Trigger : 30 Minutes Before Breach       // To : Head of Sales 
                        if(objLead.LeadManagerStatus__c == 'New' && !taskRecord.SLAReminderSent__c && taskRecord.SalesSLAReminder__c == 'First Reminder Sent'){
                            Datetime secondReminderTime = objBHService.getBusinessReminderTime( taskRecord.BusinessHours__c, taskRecord.SLADateTime__c, -0.5 );     
                            if(System.now() >= secondReminderTime && System.now() <= secondReminderTime.addMinutes(TIME_WINDOW_MINUTES)){
                                emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(salesSecondReminderEmailTemplateId,noReplyOWDId,null,taskRecord.WhoId,new List<String>{headOfSalesEmailId},null,null)));
                                taskRecord.SalesSLAReminder__c = 'Second Reminder Sent';   
                                taskRecord.SLAReminderSent__c = true;
                                taskRecord.SLAReminderSentAt__c = System.now();
                                updateTasks.add(taskRecord);
                            }
                        }
                        
                        // BRD 7.1 - SLA Breach     // Trigger : 3 Working Hours      // To : Sales Manager     // CC : Head of Sales, Lead Management
                        if(objLead.LeadManagerStatus__c == 'New' && !taskRecord.SLABreachSent__c  && taskRecord.SLADateTime__c != null  && System.now() > taskRecord.SLADateTime__c && System.now() <= taskRecord.SLADateTime__c.addMinutes(TIME_WINDOW_MINUTES) && taskRecord.SLAStatus__c.contains('Breached')){
                            List<String> ccManagerEmails = new List<String>();
                            List<String> ownerEmails = new List<String>(); 
                            if(objLead.Owner.Email != null){
                                ownerEmails.add(objLead.Owner.Email);
                            }
                            ccManagerEmails.add(leadManagementEmailId);
                            if(!ownerEmails.isEmpty()) {
                                emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(sales3HourSLABreachEmailTemplateId,noReplyOWDId,null,taskRecord.WhoId,ownerEmails,ccManagerEmails,null))); 
                                taskRecord.SLABreachSent__c = true; 
                                taskRecord.SLABreachSentAt__c = System.now();
                                if(objLead.ReshuffleCount__c == null || objLead.ReshuffleCount__c < 2) {
                                    taskRecord.Status = 'Completed';
                                }
                                updateTasks.add(taskRecord);  
                            }
                        }
                    	
                        // BRD 7.1 / 7.2 - Executive Director Escalation // Trigger : 1 Working Hour after Head of Sales Escalation // To      : Executive Director
                        if (objLead.OwnerId == HeadOfSalesUserId && !taskRecord.ExecutiveDirectorEscalationSent__c && taskRecord.SLABreachSent__c && taskRecord.SLADateTime__c != null && objLead.LeadManagerAssignedDate__c != null && String.isNotBlank(executiveDirectorEmailId)) {
                            Datetime executiveDirectorEscalationTime = objBHService.getBusinessReminderTime(taskRecord.BusinessHours__c, objLead.LeadManagerAssignedDate__c, 1);
                            if (System.now() >= executiveDirectorEscalationTime && System.now() <= executiveDirectorEscalationTime.addMinutes(TIME_WINDOW_MINUTES)) {
                                emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient( executiveDirectorEscalationEmailTemplateId, noReplyOWDId, null, taskRecord.WhoId, new List<String>{ executiveDirectorEmailId }, null, null ) ));
                                taskRecord.ExecutiveDirectorEscalationSent__c = true;
                                updateTasks.add(taskRecord);
                            }
                        }
                    }
                    
                    if(objLead.LeadTeam__c != null && objLead.LeadTeam__c == LEAD_TEAM_SALES && taskRecord.SubType__c == 'SM - 3‑Day Follow Up') {
                        // BRD 7.2 - 1 day Reminder
                        if(!taskRecord.SLAReminderSent__c && (objLead.LeadManagerStatus__c == 'In Progress' || objLead.LeadManagerStatus__c == 'New') && objLead.LeadManagerAssignedDate__c != null){
                            Datetime reminderTime = objBHService.getBusinessReminderTime( taskRecord.BusinessHours__c, taskRecord.AssignedDateTime__c, 8 );
                            if(System.now() >= reminderTime && System.now() <= reminderTime.addMinutes(TIME_WINDOW_MINUTES)){
                                List<String> ccManagerEmails = new List<String>();
                                List<String> ownerEmails = new List<String>(); 
                                
                                if(objLead.Owner.Email != null){
                                    ownerEmails.add(objLead.Owner.Email);
                                }
                                if(String.isNotBlank(headOfSalesEmailId)){
                                    ccManagerEmails.add(headOfSalesEmailId);
                                }
                                if(String.isNotBlank(leadManagementEmailId)){
                                    ccManagerEmails.add(leadManagementEmailId);
                                } 
                                if(!ownerEmails.isEmpty()){
                                    emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(sales1WorkingDayReminderEmailTemplateId,noReplyOWDId,null,taskRecord.WhoId,ownerEmails,ccManagerEmails,null)));
                                    taskRecord.SLAReminderSent__c = true;
                                    taskRecord.SLAReminderSentAt__c = System.now();
                                    updateTasks.add(taskRecord);
                                }
                            }
                        }
                        
                        // BRD 7.2 - Breach
                        if(taskRecord.SLADateTime__c != null && (objLead.LeadManagerStatus__c == 'In Progress' || objLead.LeadManagerStatus__c == 'New') && !taskRecord.SLABreachSent__c && System.now() > taskRecord.SLADateTime__c && System.now() <= taskRecord.SLADateTime__c.addMinutes(TIME_WINDOW_MINUTES) && taskRecord.SLAStatus__c.contains('Breached')){
                            List<String> ccManagerEmails = new List<String>();
                            List<String> ownerEmails = new List<String>(); 
                            
                            if(objLead.Owner.Email != null){
                                ownerEmails.add(objLead.Owner.Email);
                            }
                            if(String.isNotBlank(leadManagementEmailId)){
                                ccManagerEmails.add(leadManagementEmailId);
                            } 
                            if(!ownerEmails.isEmpty()){
                                emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient(sales3WorkingDayBreachEmailTemplateId,noReplyOWDId,null,taskRecord.WhoId,ownerEmails,ccManagerEmails,null)));
                                taskRecord.SLABreachSent__c = true;
                                taskRecord.SLABreachSentAt__c = System.now();
                                updateTasks.add(taskRecord);
                                if(HeadOfSalesUserId != null && objLead.OwnerId != HeadOfSalesUserId){
                                    leadsToUpdate.put(objLead.Id, new Lead(Id = objLead.Id, OwnerId = HeadOfSalesUserId));
                                }
                            }
                        }
                        // BRD 7.1 / 7.2 - Executive Director Escalation // Trigger : 1 Working Hour after Head of Sales Escalation // To      : Executive Director
                        if (objLead.OwnerId == HeadOfSalesUserId && !taskRecord.ExecutiveDirectorEscalationSent__c && taskRecord.SLABreachSent__c && taskRecord.SLADateTime__c != null && String.isNotBlank(executiveDirectorEmailId)) {
                            Datetime executiveDirectorEscalationTime = objBHService.getBusinessReminderTime( taskRecord.BusinessHours__c, taskRecord.SLADateTime__c, 1 );
                            if (System.now() >= executiveDirectorEscalationTime && System.now() <= executiveDirectorEscalationTime.addMinutes(TIME_WINDOW_MINUTES)) {
                                emailList.add(excludeLeadAsRecipient(objEmailService.getSingleEmailMessageWithTargetObjectAsRecipient( executiveDirector3DayEscalationEmailTemplateId, noReplyOWDId, null, taskRecord.WhoId, new List<String>{ executiveDirectorEmailId }, null, null ) ));
                                taskRecord.ExecutiveDirectorEscalationSent__c = true;
                                updateTasks.add(taskRecord);
                            }
                        }
                        
                    }
                }
            }
        }
        objEmailService.sendEmail(emailList);
        objActivityService.updateTasksWithoutTrigger(new List<Task>(new Set<Task>(updateTasks)));
        LeadService.getInstance().updateLeads(leadsToUpdate.values());
    }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new LeadSLAReminderBatch(), 50);
    }

    // SLA emails are internal - keep the Lead as template target but do not send to the customer
    private static Messaging.SingleEmailMessage excludeLeadAsRecipient(Messaging.SingleEmailMessage mail) {
        mail.setTreatTargetObjectAsRecipient(false);
        return mail;
    }

    public void finish(Database.BatchableContext bc) {
    }
}