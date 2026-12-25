/*
*********************************************************************
Apex Class Name    : LeadTriggerHelper
Created Date       : Aug 29, 2024
@description       : This class is helper class for Lead Trigger.
Modification Log   :
Ver   	Date         		 Author                     Modification
1.0   	29-08-2024    	 	 Biswajeet Samal            Initial Draft
2.0   	26-11-2026      	 Abhay Gupta				Optimized the code		
**********************************************************************
*/
public without sharing class LeadTriggerHelper {
    private static final string MARKETING_LEAD_CREATED_BY_IDS { get { return 'MarketingLeadCreatedByIds'; } }
    private static final string CONTACT_CENTER_LEAD_QUEUE_ID { get { return 'ContactCenterLeadQueueId'; } }
    private static final string CONTACT_CENTER_PROFILE_ID { get { return 'ContactCentreProfileId'; } }
    private static final string LEASING_TEAM_PROFILE_ID { get { return 'LeasingTeamProfileIds'; } }
    private static final string SALES_MANAGER_PROFILE_ID { get { return 'SalesManagerProfileIds'; } }
    
    private static final string LEAD_CC_STATUS_QUALIFIED { get { return 'Qualified'; } }
    private static final string LEAD_CC_STATUS_DISQUALIFIED { get { return 'Disqualified'; } }
    private static final string LEAD_LM_STATUS_CONVERTED { get { return 'Converted'; } }
    private static final string LEAD_LM_STATUS_RETIRED { get { return 'Retired'; } }
    private static final string LEAD_LM_STATUS_NEW { get { return 'New'; } }
    private static final string LEAD_LM_STATUS_IN_PROGRESS { get { return 'In Progress'; } }
    private static final string SALES_DAY_TASK_SUBJECT_PREFIX { get { return 'SM - Day 1'; } }
    private static final Set<String> SALES_TASK_CLOSING_LM_STATUSES = new Set<String>{ 'Converted', 'Retired', 'Waiting Customer Feedback', 'Waiting Next Launch' };
    private static final string TASK_COMPLETED_DESCRIPTION { get { return 'Completed Task'; } }
    private static final string TASK_COMPLETED_STATUS { get { return 'Completed'; } }
    private static final string LEAD_TEAM { get { return 'Sales'; } }
    private static final string SALES_TASK_SUBJECT { get { return 'SM'; } }
    private static final string EXCLUDE_DUPLICATE_LEAD_STATUS { get { return 'ExcludeDuplicateLeadStatusValue'; } }
    private static final String TEMPLATE_LEAD_DISQUALIFIED {get { return 'Lead Disqualified'; }}
    private static final String TEMPLATE_LEAD_CONFIRMATION {get { return 'Lead Confirmation'; }}
    private static final string LEAD_BOOKING_STATUS_OPPORTUNITY_CREATED { get { return 'Opportunity Created'; } }
    
    public static DateTime getduedateTime;
    
    public static void handleBeforeInsert(List<Lead> newList) {
        MetadataService objMetadataService = MetadataService.getInstance();
        String marketingLeadCreatedByIds = objMetadataService.getAppSettingTextValue(MARKETING_LEAD_CREATED_BY_IDS);
        Id contactCenterLeadQueueId = objMetadataService.getAppSettingTextValue(CONTACT_CENTER_LEAD_QUEUE_ID);
        String contactCentreProfileIds = objMetadataService.getAppSettingTextValue(CONTACT_CENTER_PROFILE_ID);
        String leasingTeamProfileIds = objMetadataService.getAppSettingTextValue(LEASING_TEAM_PROFILE_ID);
        String salesManagerProfileIds = objMetadataService.getAppSettingTextValue(SALES_MANAGER_PROFILE_ID);
        
        List<Id> marketingLeadCreatedByUserIds = marketingLeadCreatedByIds.split(',');
        List<Id> contactCentreProfileIdsList = contactCentreProfileIds.split(',');
        List<Id> leasingTeamProfileIdsList = leasingTeamProfileIds.split(',');
        List<Id> salesmanagerProfileIdsList = salesManagerProfileIds.split(',');
        Map<String, LeadCategoryMapping__mdt> mappingData = objMetadataService.getLeadCategoryMapping();
        Id currentUserId = UserInfo.getUserId();
        String currentUserProfileId = UserInfo.getProfileId().substring(0,15);
        
        for(Lead objLead: newList) {
            objLead.Emirates_Id__c = Utility.formatEmiratesId(objLead.Emirates_Id__c);
            Boolean isADHALead = objLead.Lead_Channel__c == 'API Integration' && objLead.LeadSource == 'Government Entity' && objLead.leadsubsource__c == 'ADHA' && objLead.ApplicationNumber__c != null;
            if(marketingLeadCreatedByUserIds.contains(currentUserId) && objLead.lead_channel__c != 'Broker Portal' && !isADHALead) {
                objLead.OwnerId = contactCenterLeadQueueId;
            }
            if(marketingLeadCreatedByUserIds.contains(currentUserId) && String.IsBlank(objLead.leadTeam__c)) {
                objLead.LeadTeam__c = 'Sales';
            }
            if(String.isNotEmpty(objLead.Email) || String.isNotEmpty(objLead.MobilePhone)) {
                objLead.Sync_With_Marketing__c = true;
            }
             if(String.isEmpty(objLead.FirstName) && String.isNotEmpty(objLead.LastName)) {
                objLead.FirstName = objLead.LastName;
            }
             if(String.isNotEmpty(objLead.FirstName)) {
                objLead.FirstName = Utility.doStandardizeText(objLead.FirstName);
            }
            if(String.isNotEmpty(objLead.MiddleName)) {
                objLead.MiddleName = Utility.doStandardizeText(objLead.MiddleName);
            }
            if(String.isNotEmpty(objLead.LastName)) {
                objLead.LastName = Utility.doStandardizeText(objLead.LastName);
            }
            if(String.isNotBlank(objLead.MobilePhoneNumber__c)) {
                objLead.MobilePhoneNumber__c = Utility.doStandardizePhoneNumber(objLead.MobilePhoneNumber__c);
            }
            if(String.isNotBlank(objLead.MobilePhone)) {
                objLead.MobilePhone = Utility.doStandardizePhoneNumber(objLead.MobilePhone);
            }
            if(String.isNotBlank(objLead.mobile_country_code__c)) {
                objLead.MobilePhone = Utility.formatPhoneNumber(objLead.mobile_country_code__c, objLead.MobilePhone);
                objLead.MobileCountryCode__c = objLead.mobile_country_code__c;
            }
            if(String.isNotBlank(objLead.MobilePhone)) {
                objLead.MobilePhoneNumber__c = objLead.MobilePhone;
                
            } else if(String.isNotBlank(objLead.MobilePhoneNumber__c)) {
                objLead.MobilePhone = Utility.formatPhoneNumber(objLead.MobileCountryCode__c, objLead.MobilePhoneNumber__c);
            }
            if(leasingTeamProfileIdsList.contains(currentUserProfileId)) {
                objLead.LeadTeam__c = 'Leasing'; 
            } else if(salesmanagerProfileIdsList.contains(currentUserProfileId)) {
                objLead.LeadTeam__c = 'Sales'; 
            }
            if(contactCentreProfileIdsList.contains(currentUserProfileId)) {
                objLead.Status = 'In Progress';
                objLead.ContactCentreLeadStatus__c = 'In Progress';
                objLead.ContactCenterAssignedDate__c = System.now();
            }else if(leasingTeamProfileIdsList.contains(currentUserProfileId) || salesmanagerProfileIdsList.contains(currentUserProfileId)){
                objLead.Status = 'In Progress';
                objLead.LeadManagerStatus__c = 'In Progress';
                objLead.LeadManagerAssignedDate__c = System.now();
            }
            objLead.Phone = Utility.formatPhoneNumber(objLead.PhoneCountryCode__c, objLead.PhoneNumber__c);
            
            if(String.isNotBlank(objLead.sm_campaign_name__c)) {
                if(objLead.sm_campaign_name__c.contains('Leasing')) {
                    objLead.LeadTeam__c = 'Leasing';
                }
            }
            
            if(String.isNotBlank(objLead.LeadTeam__c) && String.isNotBlank(objLead.LeadSource)){
                if(!mappingData.isEmpty() && mappingData.containsKey(objLead.LeadTeam__c + '|' + objLead.LeadSource)){
                    LeadCategoryMapping__mdt objLeadCategoryMapping = mappingData.get(objLead.LeadTeam__c + '|' + objLead.LeadSource);
                    objLead.LeadCategory__c = objLeadCategoryMapping.LeadCategory__c;
                    objLead.Lead_Type__c = objLeadCategoryMapping.LeadType__c;
                } else {
                    objLead.LeadCategory__c = 'Direct';
                    objLead.Lead_Type__c = 'Company Lead';
                }
            }
        }
    }
    
	public static void handleBeforeUpdate(List<Lead> newList, Map<Id, Lead> oldMap) {
        MetadataService objMetadataService = MetadataService.getInstance();
        String excludeDuplicateLeadStatus = objMetadataService.getAppSettingTextValue(EXCLUDE_DUPLICATE_LEAD_STATUS);
        
        List<String> excludeDuplicateLeadStatusList = excludeDuplicateLeadStatus.split(',');
        Set<Id> userOwnerIds = new Set<Id>();
        Map<String, LeadCategoryMapping__mdt> mappingData = objMetadataService.getLeadCategoryMapping();
        
        for(Lead objLead:newList) {
            if(objLead.Emirates_Id__c != oldMap.get(objLead.Id).Emirates_Id__c) {
                objLead.Emirates_Id__c = Utility.formatEmiratesId(objLead.Emirates_Id__c);
            }
            if(String.isNotEmpty(objLead.FirstName) && objLead.FirstName != oldMap.get(objLead.Id).FirstName) {
                objLead.FirstName = Utility.doStandardizeText(objLead.FirstName);
            }
            if(String.isNotEmpty(objLead.MiddleName) && objLead.MiddleName != oldMap.get(objLead.Id).MiddleName) {
                objLead.MiddleName = Utility.doStandardizeText(objLead.MiddleName);
            }
            if(String.isNotEmpty(objLead.LastName) && objLead.LastName != oldMap.get(objLead.Id).LastName) {
                objLead.LastName = Utility.doStandardizeText(objLead.LastName);
            }
            if(String.isNotBlank(objLead.MobilePhoneNumber__c) && objLead.MobilePhoneNumber__c != oldMap.get(objLead.Id).MobilePhoneNumber__c) {
                objLead.MobilePhoneNumber__c = Utility.doStandardizePhoneNumber(objLead.MobilePhoneNumber__c);
            }
            if(String.isNotBlank(objLead.MobilePhone) && objLead.MobilePhone != oldMap.get(objLead.Id).MobilePhone) {
                objLead.MobilePhone = Utility.doStandardizePhoneNumber(objLead.MobilePhone);
            }
            if((objLead.MobilePhoneNumber__c != oldMap.get(objLead.Id).MobilePhoneNumber__c) || (objLead.MobileCountryCode__c != oldMap.get(objLead.Id).MobileCountryCode__c)) {
                objLead.MobilePhone = Utility.formatPhoneNumber(objLead.MobileCountryCode__c, objLead.MobilePhoneNumber__c);
            }
            if((objLead.PhoneNumber__c != oldMap.get(objLead.Id).PhoneNumber__c) || (objLead.PhoneCountryCode__c != oldMap.get(objLead.Id).PhoneCountryCode__c)) {
                objLead.Phone = Utility.formatPhoneNumber(objLead.PhoneCountryCode__c, objLead.PhoneNumber__c);
            }
            if(objLead.Status != oldMap.get(objLead.Id).Status && objLead.Status == 'Retired') {
                objLead.Retried_Date__c = Date.today();
            }
            
            if(objLead.Status != oldMap.get(objLead.Id).Status && excludeDuplicateLeadStatusList.contains(objLead.Status)) {
                objLead.ExcludeDuplicateCheck__c = 'Yes';
                
            } else if(objLead.Status != oldMap.get(objLead.Id).Status && !excludeDuplicateLeadStatusList.contains(objLead.Status)) {
                objLead.ExcludeDuplicateCheck__c = 'No';
            }
            
            if(objLead.LeadTeam__c == LEAD_TEAM && objLead.LeadManagerStatus__c == LEAD_LM_STATUS_NEW
               && String.isBlank(oldMap.get(objLead.Id).SalesManagerComments__c) && String.isNotBlank(objLead.SalesManagerComments__c)) {
                objLead.LeadManagerStatus__c = LEAD_LM_STATUS_IN_PROGRESS;
            }

            if(objLead.IsConverted && !oldMap.get(objLead.Id).IsConverted) {
                objLead.LeadManagerStatus__c = LEAD_LM_STATUS_CONVERTED;
                objLead.Sync_With_Marketing__c = false;
            }
            if(objLead.IsConverted && !oldMap.get(objLead.Id).IsConverted && String.isNotBlank(objLead.ApplicationNumber__c)) {
                objLead.BookingStatus__c = LEAD_BOOKING_STATUS_OPPORTUNITY_CREATED;
            }
            
            if(String.isNotBlank(objLead.LeadTeam__c) && String.isNotBlank(objLead.LeadSource) && (objLead.LeadSource != oldMap.get(objLead.Id).LeadSource || objLead.LeadTeam__c != oldMap.get(objLead.Id).LeadTeam__c)) {
                if(!mappingData.isEmpty() && mappingData.containsKey(objLead.LeadTeam__c + '|' + objLead.LeadSource)) {
                    LeadCategoryMapping__mdt objLeadCategoryMapping = mappingData.get(objLead.LeadTeam__c + '|' + objLead.LeadSource);
                    objLead.LeadCategory__c = objLeadCategoryMapping.LeadCategory__c;
                    objLead.Lead_Type__c = objLeadCategoryMapping.LeadType__c;
                } else {
                    objLead.LeadCategory__c = 'Direct';
                    objLead.Lead_Type__c = 'Company Lead';
                }
            }

            if(objLead.Unit__c != oldMap.get(objLead.Id).Unit__c) {
                if(objLead.Unit__c != null) {
                    objLead.LastUnitBookedDate__c = System.now();
                }
                objLead.BookingStatus__c = objLead.Unit__c != null ? 'Booked' : null;
            }
        }
    }

    public static void handleAfterUpdate(List<Lead> newList, Map<Id, Lead> oldMap) {
        Map<String, PushNotificationTemplate__c> templateMap = NotificationService.getInstance().getPushNotificationTemplates(new Set<String>{ TEMPLATE_LEAD_DISQUALIFIED, TEMPLATE_LEAD_CONFIRMATION });
        
        PushNotificationService objPushNotificationService = PushNotificationService.getInstance();
        List<PushNotification__c> toBeInsertedPushNotificationRecords = new List<PushNotification__c>();
        List<Unit__c> toBeUpdatedUnits = new List<Unit__c>();

        for(Lead objLead: newList) {
            if(objLead.IsConverted && !oldMap.get(objLead.Id).IsConverted && objLead.Lead_Channel__c == 'Broker Portal') {
                toBeInsertedPushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(objLead, templateMap.get(TEMPLATE_LEAD_CONFIRMATION), new List<String>{ objLead.LeadCustomerName__c }));
            }

            if(objLead.ContactCentreLeadStatus__c == LEAD_CC_STATUS_DISQUALIFIED && oldMap.get(objLead.Id).ContactCentreLeadStatus__c != LEAD_CC_STATUS_DISQUALIFIED && objLead.Lead_Channel__c == 'Broker Portal') {
                toBeInsertedPushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(objLead, templateMap.get(TEMPLATE_LEAD_DISQUALIFIED), new List<String>{ objLead.LeadCustomerName__c }));
            }
            
            if(objLead.Unit__c != oldMap.get(objLead.Id).Unit__c) {
                if(objLead.Unit__c != null) {
                    Unit__c unitObj = new Unit__c(Id = objLead.Unit__c, Status__c = 'Blocked', BlockedForLead__c = objLead.Id, BlockedReason__c = 'ADHA Customer', BlockedDate__c = System.now());
                    unitObj.Block_Till__c = System.now().addDays(30);
                    unitObj.BlockedBy__c = (objLead.OwnerId != null && objLead.OwnerId.getSObjectType() == User.SObjectType) ? objLead.OwnerId : null;
                    toBeUpdatedUnits.add(unitObj);
                }

                if(oldMap.get(objLead.Id).Unit__c != null) {
                    toBeUpdatedUnits.add(new Unit__c(Id = oldMap.get(objLead.Id).Unit__c, Status__c = 'Available', BlockedForLead__c = null, BlockedReason__c = null, BlockedDate__c = null, Block_Till__c = null, BlockedBy__c = null));
                }
            }
        }
        
        objPushNotificationService.insertPushNotifications(toBeInsertedPushNotificationRecords);
        UnitService.getInstance().updateUnits(toBeUpdatedUnits);
    }
    
    public static void markTaskComplete(Map<Id, Lead> oldMap) {
        List<Task> toBeUpdatedTaskList = new List<Task>();
        
        List<Lead> leadsWithTasks = LeadService.getInstance().getLeadWithOpenActivity(oldMap.keySet());
        for(Lead objLead : leadsWithTasks) {
            for(Task objTask: objLead.Tasks) {
                if(objTask != null) {
                    if(objTask.Subject != null && objTask.Subject.contains('CC - Day') && (objLead.ContactCentreLeadStatus__c == LEAD_CC_STATUS_QUALIFIED || objLead.ContactCentreLeadStatus__c == LEAD_CC_STATUS_DISQUALIFIED)) {
                        objTask.Description = TASK_COMPLETED_DESCRIPTION;
                        objTask.Status = TASK_COMPLETED_STATUS;
                        toBeUpdatedTaskList.add(objTask);
                        
                    } else if (objTask.Subject != null && ((objTask.Subject.contains('LO - Day') && (objLead.LeadManagerStatus__c == LEAD_LM_STATUS_CONVERTED || objLead.LeadManagerStatus__c == LEAD_LM_STATUS_RETIRED))
                               || (objTask.Subject.startsWith(SALES_TASK_SUBJECT + ' - ') && SALES_TASK_CLOSING_LM_STATUSES.contains(objLead.LeadManagerStatus__c))
                               || (objTask.Subject.startsWith(SALES_DAY_TASK_SUBJECT_PREFIX) && objLead.LeadManagerStatus__c == LEAD_LM_STATUS_IN_PROGRESS
                                   && oldMap.get(objLead.Id).LeadManagerStatus__c == LEAD_LM_STATUS_NEW))) {
                        objTask.Description = TASK_COMPLETED_DESCRIPTION;
                        objTask.Status = TASK_COMPLETED_STATUS;
                        toBeUpdatedTaskList.add(objTask);    
                    }
                }
            }
        }
        ActivityService.getInstance().updateTasks(toBeUpdatedTaskList);
    } 
    
}