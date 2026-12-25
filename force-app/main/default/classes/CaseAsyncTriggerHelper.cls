/***
Class       : CaseAsyncTriggerHelper
Author      : Samiksha Mahajan
Description : 
TestClass   : CaseAsyncTriggerHelperTest
----------------------------------------------------------------------------------------------------------------
-- History --
----------------------------------------------------------------------------------------------------------------
Sr.No.     version              Date                Details
1.          V1.0                                Initial Version 
****************************************************************************************************************/
public without sharing class CaseAsyncTriggerHelper {
    
    private static final String MTD_OWE_NO_REPLY_BLOOM_SALES_ID { get { return 'BloomNoReplySalesOWEmailId'; } }
    private static final String TEMPLATE_VAT_DETAILS_UPDATED { get { return 'VAT Details Updated'; }}
    private static final String TEMPLATE_VAT_UPDATE_REJECTED {get { return 'VAT Update Rejected'; }}
    private static final String TEMPLATE_LEGAL_DOCUMENTS_UPDATED {get { return 'Legal Documents Updated'; }}
    private static final String TEMPLATE_LEGAL_DOCUMENTS_UPDATE_REJECTED {get { return 'Legal Documents Update Rejected'; }}
    private static final String TEMPLATE_TRADE_LICENSE_UPDATED {get { return 'Trade License Updated'; }}
    private static final String TEMPLATE_TRADE_LICENSE_UPDATE_REJECTED {get { return 'Trade License Update Rejected'; }}
    private static final String TEMPLATE_USER_APPROVED_SUCCESSFULLY {get { return 'User Approved Successfully'; }}
    private static final String TEMPLATE_USER_APPROVAL_REJECTED {get { return 'User Approval Rejected'; }}
    private static final String TEMPLATE_SERVICE_REQUEST_RESOLVED {get { return 'Service Request Resolved'; }}
    
    public static void processApprovedCustomerTypeUpdateCases(Set<Id> caseIds) {       
        List<Case> caseList = CaseService.getInstance().getCaseByIds(caseIds);
        List<Case> caseToUpdateList = new List<Case>();
        List<Account> accountsToUpdate = new List<Account>();
        List<Case> customerTypeUpdateCases = new List<Case>();
        
        for (Case cs : caseList) {     
            if (cs.SubType__c == 'Customer Type Update') {                    
                cs.Status = 'Closed';
                caseToUpdateList.add(cs);
            }
            
            if (cs.AccountId != null && cs.SubType__c == 'Customer Type Update') {
                accountsToUpdate.add(new Account(Id = cs.AccountId,
                                                 CustomerType__c = cs.Customer_Type__c,
                                                 CustomerSubType__c = cs.Customer_Sub_Type__c,
                                                 CorporateWealthName__c = cs.NameofCorporate__c
                                                )
                                    );
                
                if (cs.Customer_Sub_Type__c == 'Suqur Al Watan') {
                    customerTypeUpdateCases.add(cs);
                }
            }
        }
        
        if (!caseToUpdateList.isEmpty()) {   
            CaseService.getInstance().updateCases(caseToUpdateList);    
            ServiceRequestTaskHandler.getInstance().closeAllOpenTasksOnCancel(new Set<Id>(new Map<Id, Case>(caseToUpdateList).keySet()));
        }
        
        AccountService.getInstance().updateAccounts(accountsToUpdate);
        
        if (!customerTypeUpdateCases.isEmpty()) {
            GeneralEnquirySRHandler.getInstance().syncCaseDocumentsToAccount(customerTypeUpdateCases);
        }
    }
    
    public static void handlePushNotifications(Set<Id> caseIds){
        List<Case> caseList = CaseService.getInstance().getCaseByIds(caseIds);
        
        Set<Id> accountIds = new Set<Id>();
        Set<Id> agentIds = new Set<Id>();
        Map<Id, Contact> adminContactByAccountId = new Map<Id, Contact>();
        Map<Id, Contact> superAdminContactByAccountId = new Map<Id, Contact>();
        
        for (Case cs : caseList) {
            if (cs.AccountId != null) {
                accountIds.add(cs.AccountId);
            }
        }
        
        for (Contact contact : ContactService.getInstance().getAdminContactsByAccountIds(accountIds)){
            adminContactByAccountId.put(contact.AccountId, contact);
        }
        
        for (Contact contact : ContactService.getInstance().getSuperAdminContactsByAccountIds(accountIds)){
            superAdminContactByAccountId.put(contact.AccountId, contact);
        }
        
        PushNotificationService objPushNotificationService = PushNotificationService.getInstance();
        List<PushNotification__c> pushNotificationRecords = new List<PushNotification__c>();
        
        NotificationService objNotificationService = NotificationService.getInstance();
        Set<String> templateNames = new Set<String>{
            TEMPLATE_VAT_DETAILS_UPDATED,
                TEMPLATE_VAT_UPDATE_REJECTED,
                TEMPLATE_LEGAL_DOCUMENTS_UPDATED,
                TEMPLATE_LEGAL_DOCUMENTS_UPDATE_REJECTED,
                TEMPLATE_TRADE_LICENSE_UPDATED,
                TEMPLATE_TRADE_LICENSE_UPDATE_REJECTED,
                TEMPLATE_USER_APPROVED_SUCCESSFULLY,
                TEMPLATE_USER_APPROVAL_REJECTED,
                TEMPLATE_SERVICE_REQUEST_RESOLVED
                }; 
                    
                    Map<String, PushNotificationTemplate__c> templateMap = objNotificationService.getPushNotificationTemplates(templateNames);
        
        for (Case cs : caseList) {
            if (cs.SubType__c == 'VAT Details Update' && cs.ApprovalStatus__c == 'Approved') {
                Contact superAdminContact = superAdminContactByAccountId.get(cs.AccountId);
                if(superAdminContact!=null){
                    PushNotification__c  pushNotification = objPushNotificationService.getPushNotificationRecord(cs, templateMap.get(TEMPLATE_VAT_DETAILS_UPDATED),new List<String>{});
                    pushNotification.Contact__c = superAdminContact.Id;
                    pushNotificationRecords.add(pushNotification);
                }
            }
            if (cs.SubType__c == 'VAT Details Update' && cs.ApprovalStatus__c == 'Rejected') {
                Contact superAdminContact = superAdminContactByAccountId.get(cs.AccountId);
                if(superAdminContact!=null){
                    PushNotification__c  pushNotification = objPushNotificationService.getPushNotificationRecord(cs, templateMap.get(TEMPLATE_VAT_UPDATE_REJECTED),new List<String>{});
                    pushNotification.Contact__c = superAdminContact.Id;
                    pushNotificationRecords.add(pushNotification);
                }
            }
            if (cs.SubType__c == 'Legal Documents Update' && cs.ApprovalStatus__c == 'Approved') {
                Contact superAdminContact = superAdminContactByAccountId.get(cs.AccountId);
                if(superAdminContact!=null){
                    PushNotification__c  pushNotification = objPushNotificationService.getPushNotificationRecord(cs, templateMap.get(TEMPLATE_LEGAL_DOCUMENTS_UPDATED),new List<String>{});
                    pushNotification.Contact__c = superAdminContact.Id;
                    pushNotificationRecords.add(pushNotification);
                }
            }
            if (cs.SubType__c == 'Legal Documents Update' && cs.ApprovalStatus__c == 'Rejected') {
                Contact superAdminContact = superAdminContactByAccountId.get(cs.AccountId);
                if(superAdminContact!=null){
                    PushNotification__c  pushNotification = objPushNotificationService.getPushNotificationRecord(cs, templateMap.get(TEMPLATE_LEGAL_DOCUMENTS_UPDATE_REJECTED),new List<String>{});
                    pushNotification.Contact__c = superAdminContact.Id;
                    pushNotificationRecords.add(pushNotification);
                }
            }
            if (cs.SubType__c == 'Trade License Expiry Update' && cs.ApprovalStatus__c == 'Approved') {
                Contact superAdminContact = superAdminContactByAccountId.get(cs.AccountId);
                if(superAdminContact!=null){
                    PushNotification__c  pushNotification = objPushNotificationService.getPushNotificationRecord(cs, templateMap.get(TEMPLATE_TRADE_LICENSE_UPDATED),new List<String>{});
                    pushNotification.Contact__c = superAdminContact.Id;
                    pushNotificationRecords.add(pushNotification);
                }
            }
            if (cs.SubType__c == 'Trade License Expiry Update' && cs.ApprovalStatus__c == 'Rejected') {
                Contact superAdminContact = superAdminContactByAccountId.get(cs.AccountId);
                if(superAdminContact!=null){
                    PushNotification__c  pushNotification = objPushNotificationService.getPushNotificationRecord(cs, templateMap.get(TEMPLATE_TRADE_LICENSE_UPDATE_REJECTED),new List<String>{});
                    pushNotification.Contact__c = superAdminContact.Id;
                    pushNotificationRecords.add(pushNotification);
                }
            }
            if (cs.SubType__c == 'Broker New Agent Registration' && cs.ApprovalStatus__c == 'Approved') {
                Contact adminContact = adminContactByAccountId.get(cs.AccountId);
                if(adminContact!=null){
                    List<String> values = new List<String>{cs.FullName__c};
                        PushNotification__c  pushNotification = objPushNotificationService.getPushNotificationRecord(cs, templateMap.get(TEMPLATE_USER_APPROVED_SUCCESSFULLY),values);
                    pushNotification.Contact__c = adminContact.Id;
                    pushNotificationRecords.add(pushNotification);
                }
            }
            if (cs.SubType__c == 'Broker New Agent Registration' && cs.ApprovalStatus__c == 'Rejected') {
                Contact adminContact = adminContactByAccountId.get(cs.AccountId);
                if(adminContact!=null){
                    List<String> values = new List<String>{cs.FullName__c};
                        PushNotification__c  pushNotification = objPushNotificationService.getPushNotificationRecord(cs, templateMap.get(TEMPLATE_USER_APPROVAL_REJECTED),values);
                    pushNotification.Contact__c = adminContact.Id;
                    pushNotificationRecords.add(pushNotification);
                }
            }
            if ((cs.SubType__c == 'Delayed Commission Payment' || cs.SubType__c == 'Incorrect Commission Amount'|| cs.SubType__c == 'Other Service Request') 
                && cs.ApprovalStatus__c == 'Approved') {
                    pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get(TEMPLATE_SERVICE_REQUEST_RESOLVED),new List<String>{}));
                }
            
        }
        objPushNotificationService.insertPushNotifications(pushNotificationRecords);
    }
    
}