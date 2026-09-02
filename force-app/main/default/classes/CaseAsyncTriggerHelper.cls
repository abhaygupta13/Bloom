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
        PushNotificationService objPushNotificationService = PushNotificationService.getInstance();
        List<Push_Notification__c> pushNotificationRecords = new List<Push_Notification__c>();
        
        NotificationService objNotificationService = NotificationService.getInstance();
        Set<String> templateNames = new Set<String>{'VAT Details Updated','VAT Update Rejected','Legal Documents Updated','Legal Documents Update Rejected',
            'Trade License Updated','Trade License Update Rejected','Trade License Update Rejected','User Approved Successfully','User Approval Rejected','Service Request Resolved'};
                Map<String, PushNotificationTemplate__c> templateMap = objNotificationService.getPushNotificationTemplates(templateNames);
        
        for (Case cs : caseList) {
            if (cs.SubType__c == 'VAT Details Update' && cs.ApprovalStatus__c == 'Approved') {
                pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get('VAT Details Updated'),new List<String>{}));
            }
            if (cs.SubType__c == 'VAT Details Update' && cs.ApprovalStatus__c == 'Rejected') {
                pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get('VAT Update Rejected'),new List<String>{}));
            }
            if (cs.SubType__c == 'Legal Documents Update' && cs.ApprovalStatus__c == 'Approved') {
                pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get('Legal Documents Updated'),new List<String>{}));
            }
            if (cs.SubType__c == 'Legal Documents Update' && cs.ApprovalStatus__c == 'Rejected') {
                pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get('Legal Documents Update Rejected'),new List<String>{}));
            }
            if (cs.SubType__c == 'Trade License Expiry Update' && cs.ApprovalStatus__c == 'Approved') {
                pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get('Trade License Updated'),new List<String>{}));
            }
            if (cs.SubType__c == 'Trade License Expiry Update' && cs.ApprovalStatus__c == 'Rejected') {
                pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get('Trade License Update Rejected'),new List<String>{}));
            }
            if (cs.SubType__c == 'Broker New Agent Registration' && cs.ApprovalStatus__c == 'Approved') {
                List<String> values = new List<String>{cs.FullName__c};
                    pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get('User Approved Successfully'),values));
            }
            if (cs.SubType__c == 'Broker New Agent Registration' && cs.ApprovalStatus__c == 'Rejected') {
                List<String> values = new List<String>{cs.FullName__c};
                    pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get('User Approval Rejected'),values));
            }
            if ((cs.SubType__c == 'Delayed Commission Payment' || cs.SubType__c == 'Incorrect Commission Amount'|| cs.SubType__c == 'Other Service Request') 
                && cs.ApprovalStatus__c == 'Approved') {
                    pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord(cs, templateMap.get('Service Request Resolved'),new List<String>{}));
                }
            
        }
        if (!pushNotificationRecords.isEmpty()) {
            insert pushNotificationRecords;
            system.debug('pushNotificationRecords-->'+pushNotificationRecords);
        }
    }
    
}