/*****************************************************************************************
Class       : ActivityController
Author      : Dhanraj Poojary
Description : ActivityController class
Created Date: 26 MAR 2025
*****************************************************************************************/
public class ActivityController {
    
    private static final string DEFAULT_BUSINESS_HOURS_ID { get { return 'DefaultBusinessHoursId'; } }
    private static final string TASK_SUBJECT_DAY_1_CALL_1 { get { return 'Day 1 Call 1 - Follow Up'; } }
    private static final string TASK_SUBJECT_DAY_2_CALL_1 { get { return 'Day 2 Call 1 - Follow Up'; } }
    private static final string TASK_SUBJECT_DAY_3_CALL_1 { get { return 'Day 3 Call 1 - Follow Up'; } }
    private static final string TASK_SUBTYPE_FIRST_FOLLOW_UP { get { return 'First Follow Up'; } }   //'CC - First Follow Up'
    private static final string TASK_SUBTYPE_SECOND_FOLLOW_UP {get { return 'Second Follow Up'; } }    //'CC - Second Follow Up'
    private static final string TASK_SUBTYPE_THIRD_FOLLOW_UP { get { return 'Third Follow Up'; } }   //'CC - Third Follow Up'
    private static final string LEAD_TEAM { get { return 'Sales'; } } 
    private static final string TASK_COMPLETED_DESCRIPTION { get { return 'Not Contactable'; } }
    private static final string TASK_OPEN_STATUS { get { return 'Open'; } }
    private static final string TASK_QUALIFIED_STATUS { get { return 'Qualified'; } }
    private static final string TASK_COMPLETED_STATUS { get { return 'Completed'; } }
    private static final string TASK_NOT_CONTACTABLE_STATUS { get { return 'Not Contactable'; } }
    private static final string TASK_TYPE { get { return 'Call'; } }
    private static final string TASK_PRIORITY { get { return 'Normal'; } }
    private static final string SALES_TASK_SUBJECT { get { return 'SM'; } }
    private static final string LEASING_TASK_SUBJECT { get { return 'LO'; } }
    private static final string CONTACT_CENTRE_TASK_SUBJECT { get { return 'CC'; } }
    private static final string RECORD_SUCCESS_MESSAGE { get { return 'Record has been updated successfully.'; } }
    private static final string MTD_NO_REPLY_OWEID_SETTING { get { return 'BloomNoReplyOWEmailId'; } }
    private static final string MTD_CONTACT_CENTER_DIGITAL_QUEUE_ID { get { return 'ContactCenterDigitalQueueId'; } }
    
    @AuraEnabled
    public static String markTaskComplete(Id recordId) {
        LeadService objLeadService = LeadService.getInstance();
        ActivityService objActivityService = ActivityService.getInstance();
        MetadataService objMetadataService = MetadataService.getInstance();
        String result;
        List<Task> taskList = new List<task>();
        Lead leadToUpdate;
        Task objTask = objActivityService.getTasksById(recordId);
        if(objTask != null && objTask.Status == TASK_OPEN_STATUS){
            Id contactCenterDigitalQueueId = objMetadataService.getAppSettingTextValue(MTD_CONTACT_CENTER_DIGITAL_QUEUE_ID);
            objTask.Description = TASK_COMPLETED_DESCRIPTION;
            objTask.Status = TASK_COMPLETED_STATUS;
            taskList.add(objTask);
            if(objTask.Subject.contains(TASK_SUBJECT_DAY_1_CALL_1) || objTask.Subject.contains(TASK_SUBJECT_DAY_2_CALL_1)){     
                lead objLead = objLeadService.getLeadById(objTask.WhoId);
                Task objNewTask = createNewFollowupTask(objTask,objLead);
                if(objTask.Subject.startsWith(CONTACT_CENTRE_TASK_SUBJECT)){
                    objNewTask.OwnerId = contactCenterDigitalQueueId;
                    leadToUpdate = new Lead(Id = objLead.Id, OwnerId = contactCenterDigitalQueueId);
                }
                taskList.add(objNewTask);
            }
            
            result = RECORD_SUCCESS_MESSAGE;
        }
        else if(objTask != null && (objTask.Status == TASK_COMPLETED_STATUS)){
            result = objTask.Status;
        }
        
        objActivityService.upsertTasks(taskList);
        objLeadService.updateLead(leadToUpdate);
        return result;
    }
    
    public static Task createNewFollowupTask(Task objTask, Lead objLead){
        ActivityService objActivityService = ActivityService.getInstance();
        MetadataService objMetadataService = MetadataService.getInstance();
        BusinessHoursService objBHService = BusinessHoursService.getInstance();
        Id defaultBHId = objMetadataService.getAppSettingTextValue(DEFAULT_BUSINESS_HOURS_ID);
        Date nextBusinessDate = objBHService.getNextBusinessDate(defaultBHId,System.now());
        Date nextDate = Date.today().addDays(1);
        String subject = '';
        String subType = '';
        Date dueDate;
        Datetime dueDateTime;

        Boolean isADHALead = objLead.Lead_Channel__c == 'API Integration' && objLead.LeadSource == 'Government Entity' && objLead.leadsubsource__c == 'ADHA' && objLead.ApplicationNumber__c != null;
        Map<String, String> followUpMapping = new Map<String, String>{TASK_SUBJECT_DAY_1_CALL_1 => TASK_SUBJECT_DAY_2_CALL_1,TASK_SUBJECT_DAY_2_CALL_1 => TASK_SUBJECT_DAY_3_CALL_1};
            Map<String, String> followUpSubTypeMapping = new Map<String, String>{TASK_SUBJECT_DAY_1_CALL_1 => TASK_SUBTYPE_SECOND_FOLLOW_UP, TASK_SUBJECT_DAY_2_CALL_1 => TASK_SUBTYPE_THIRD_FOLLOW_UP};
                
                for (String key : followUpMapping.keySet()) {
                    if (objTask.Subject.contains(key)) {
                        if (objLead.ContactCentreLeadStatus__c == TASK_QUALIFIED_STATUS && !isADHALead) {
                            subject = objTask.Subject.startsWith(SALES_TASK_SUBJECT) ? SALES_TASK_SUBJECT + ' - ' + followUpMapping.get(key) : LEASING_TASK_SUBJECT + + ' - ' + followUpMapping.get(key);
                            subType = objTask.Subject.startsWith(SALES_TASK_SUBJECT) ? SALES_TASK_SUBJECT + ' - ' + followUpSubTypeMapping.get(key) : LEASING_TASK_SUBJECT + + ' - ' + followUpSubTypeMapping.get(key);
                            dueDate = nextBusinessDate;
                        }
                        if(objLead.ContactCentreLeadStatus__c != TASK_QUALIFIED_STATUS  && !isADHALead){
                            subject = objTask.Subject.startsWith(CONTACT_CENTRE_TASK_SUBJECT) ? CONTACT_CENTRE_TASK_SUBJECT + ' - ' + followUpMapping.get(key) : '';
                            subType = objTask.Subject.startsWith(CONTACT_CENTRE_TASK_SUBJECT) ? CONTACT_CENTRE_TASK_SUBJECT + ' - ' + followUpSubTypeMapping.get(key) : '';
                            dueDate = nextDate;
                            // CC Day 2 / Day 3: due at end of CC lead process (9:00 PM Dubai) instead of midnight GMT
                            Timezone dubaiTz = Timezone.getTimeZone('Asia/Dubai');
                            Datetime dueLocal = Datetime.newInstanceGmt(dueDate, Time.newInstance(21, 0, 0, 0));
                            dueDateTime = dueLocal.addSeconds(-(dubaiTz.getOffset(dueLocal) / 1000));
                        }
                        
                    }
                }
        if(dueDateTime == null){
            dueDateTime = dueDate;
        }
        
        Task objNewTask = objActivityService.getActivityWithSLA(subject, dueDate, dueDateTime, '',
                                                                TASK_OPEN_STATUS, TASK_TYPE, TASK_PRIORITY, 1, objTask.OwnerId, objTask.WhoId, null, null, null, subType);   
        
        
        return objNewTask;
    }
    
    @AuraEnabled(cacheable=true)
    public static Decimal calculateSlaPercentage(Id taskId){
        Task tsk = ActivityService.getInstance().getTasksById(taskId);
        if(tsk.AssignedDateTime__c == null || tsk.SLAHours__c == null){
            return 0;
        }
        Id defaultBHId = MetadataService.getInstance().getAppSettingTextValue(DEFAULT_BUSINESS_HOURS_ID);
        Id businessHoursId = tsk.BusinessHours__c != null ? tsk.BusinessHours__c : defaultBHId;
        Datetime endTime = tsk.CompletedDateTime != null ? tsk.CompletedDateTime : System.now();
        Datetime slaEndTime = BusinessHours.add( businessHoursId, tsk.AssignedDateTime__c, (Long) (tsk.SLAHours__c * 60 * 60 * 1000) );
        Long usedMillis = BusinessHours.diff( businessHoursId, tsk.AssignedDateTime__c, endTime );
        Long totalMillis = BusinessHours.diff( businessHoursId, tsk.AssignedDateTime__c, slaEndTime );
        if(totalMillis <= 0){
            return 100;
        }
        Decimal percent = (totalMillis > 0) ? Math.min((Decimal.valueOf(usedMillis) / Decimal.valueOf(totalMillis)) * 100, 100): 0;
        return percent;
    }
}