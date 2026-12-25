/***
Class       : OpportunityTriggerHelper
Author      : Smaartt
Description : Helper class for Opportunity Trigger Handler
TestClass   : OpportunityTriggerHelperTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.  version_DevInitials     Date                Details
1.          V1.0              09/08/23           Initial Version 
****************************************************************************************************************/
public without sharing class OpportunityTriggerHelper {

    private static final String MTD_OPPORTUNITY_CLOSURE_SLA_DAYS { get { return 'OpportunityAutoCloseDays'; } }
    private static final String MTD_BUSINESS_HOURS_PER_WORKING_DAY { get { return 'BusinessHoursPerWorkingDay'; } }
    private static final String MTD_DEFAULT_BUSINESS_HOURS_ID { get { return 'DefaultBusinessHoursId'; } }
    private static final String TASK_SUBJECT_OPPORTUNITY_CLOSURE { get { return 'SM - Opportunity Closure Follow Up'; } }
    private static final String TASK_DESCRIPTION_OPPORTUNITY_CLOSURE { get { return 'Follow up with the customer to close this opportunity.'; } }
    private static final String TASK_COMPLETED_DESCRIPTION { get { return 'Completed Task by automation'; } }
    private static final String TASK_OPEN_STATUS { get { return 'Open'; } }
    private static final String TASK_COMPLETED_STATUS { get { return 'Completed'; } }
    private static final String TASK_TYPE { get { return 'Call'; } }
    private static final String TASK_PRIORITY { get { return 'Normal'; } }
    private static final String OPPORTUNITY_TYPE_LEASING { get { return 'Leasing'; } }

    public static void createOpportunityClosureSLATask(List<Opportunity> newList) {
        ActivityService objActivityService = ActivityService.getInstance();
        MetadataService objMetadataService = MetadataService.getInstance();
        Integer slaDays = objMetadataService.getAppSettingNumberValue(MTD_OPPORTUNITY_CLOSURE_SLA_DAYS);
        String hoursPerWorkingDay = objMetadataService.getAppSettingTextValue(MTD_BUSINESS_HOURS_PER_WORKING_DAY);
        Id defaultBHId = objMetadataService.getAppSettingTextValue(MTD_DEFAULT_BUSINESS_HOURS_ID);
        List<Task> taskList = new List<Task>();
        if(slaDays == null || String.isBlank(hoursPerWorkingDay) || defaultBHId == null) {
            return;
        }
        Datetime assignedDateTime = Datetime.now();
        Decimal slaHours = slaDays * Decimal.valueOf(hoursPerWorkingDay);
        Datetime slaDateTime = Utility.calculateSLAEndDate(defaultBHId, assignedDateTime, slaHours);
        for(Opportunity opp: newList) {
            if(opp.OpportunityType__c != OPPORTUNITY_TYPE_LEASING && !opp.IsClosed){
                Task objTask = objActivityService.getActivityWithSLA(TASK_SUBJECT_OPPORTUNITY_CLOSURE, slaDateTime.date(), slaDateTime, TASK_DESCRIPTION_OPPORTUNITY_CLOSURE,
                                                                     TASK_OPEN_STATUS, TASK_TYPE, TASK_PRIORITY, 1, opp.OwnerId, null, slaDateTime, defaultBHId, slaHours, null);
                objTask.WhatId = opp.Id;
                objTask.AssignedDateTime__c = assignedDateTime;
                taskList.add(objTask);
            }
        }
        ActivityService.getInstance().insertTasks(taskList);
    }

    public static void completeOpportunityClosureSLATask(List<Opportunity> newList, Map<Id, Opportunity> oldMap){
        Set<Id> closedOppIds = new Set<Id>();
        for(Opportunity opp : newList){
            if(opp.IsClosed && !oldMap.get(opp.Id).IsClosed){
                closedOppIds.add(opp.Id);
            }
        }
        if(closedOppIds.isEmpty()){
            return;
        }
        ActivityService objActivityService = ActivityService.getInstance();
        List<Task> taskList = new List<Task>();
        for(Task objTask : objActivityService.getOpenTasksBywhatIds(closedOppIds)){
            if(objTask.Subject == TASK_SUBJECT_OPPORTUNITY_CLOSURE){
                objTask.Description = TASK_COMPLETED_DESCRIPTION;
                objTask.Status = TASK_COMPLETED_STATUS;
                taskList.add(objTask);
            }
        }
        objActivityService.updateTasks(taskList);
    }

    public static void createDocuments(List<Opportunity> newList){
        DocumentService objDocumentService = DocumentService.getInstance();
        List<DocumentType__c> accountDocTypeList = objDocumentService.getDocTypes('Opportunity');
        List<Document__c> documentList = new List<Document__c>();
        List<Opportunity> oppList = OpportunityService.getInstance().getOpportunitiesWithAccountRecordType(newList);
        for(Opportunity opp : oppList){
            if(opp.OpportunityType__c == 'Leasing'){
                for(DocumentType__c objDocumentType :accountDocTypeList){
                    if(opp.Account.Recordtype.Developername == 'PersonAccount' &&
                       objDocumentType.Customer_Type__c == 'Individual' )
                    {
                        documentList.add(new Document__c(Opportunity__c = opp.Id, DocumentType__c = objDocumentType.Id, Document_Name__c = objDocumentType.Type__c));
                    }else if (opp.Account.Recordtype.Developername == 'OrganizationAccount' &&
                              objDocumentType.Customer_Type__c == 'Organization')
                    {
                        documentList.add(new Document__c(Opportunity__c = opp.Id, DocumentType__c = objDocumentType.Id, Document_Name__c = objDocumentType.Type__c));
                    }
                }                
            }
        }
        objDocumentService.insertDocuments(documentList);   
    }
     //Helps to update the Salesorder ADHA Status to prior ADHA Status, 
    //It invokes when ADHA sends Cancellation Application
    public static void updateSalesOrdersADHAStatus(List<Opportunity> newList , Map<Id,Opportunity> oldMap){
        List<SalesOrder__c> salesOrderUpdList = new List<SalesOrder__c>();
        Set<Id> oppIdSet = new Set<Id>();
        SalesOrderService objSalesOrderservice = SalesOrderService.getInstance();
        for(Opportunity opp : newList){
            if(oldMap.get(opp.id).ADHAStatus__c != opp.ADHAStatus__c &&
               opp.ADHAStatus__c == 'Cancel_Rejected'){
                   oppIdSet.add(opp.Id);
             }  
        } 
        for(SalesOrder__c so : objSalesOrderservice.getSalesOrdersByOppIds(oppIdSet)){
            SalesOrder__c soUpd = new SalesOrder__c(id=so.id,ADHAStatus__c = so.PriorADHAStatus__c);
            salesOrderUpdList.add(soUpd); 
        }
         objSalesOrderservice.updateSalesOrdersWithoutTrigger(salesOrderUpdList);
    }
}