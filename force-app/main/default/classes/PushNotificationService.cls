public inherited sharing class PushNotificationService {
    private static PushNotificationService instance;
    
    private PushNotificationService() { }
    
    public static PushNotificationService getInstance() {
        if(instance == null) {
            instance = new PushNotificationService();
        }
        return instance;
        
    }
    
    public static String replaceTemplateParams(String template, List<String> values){
        
        if(String.isBlank(template) || values == null){
            return template;
        }
        
        List<Object> params = new List<Object>();
        for(String val : values){
            params.add(val);
        }
        
        return String.format(template, params);
    }
    public Push_Notification__c getPushNotificationRecord(sObject sObj, PushNotificationTemplate__c template,List<String> values){
        Push_Notification__c pushNotification = new Push_Notification__c();
        String objectApiName;
        pushNotification.Type__c = template.Name;   
        pushNotification.Title__c = replaceTemplateParams(template.Title__c.stripHtmlTags(), values);
        pushNotification.NotificationType__c  = template.NotificationType__c;
        pushNotification.SenderBloomPartnersID__c = template.SenderBloomPartnersID__c;
        
        
        List<String> recipients = new List<String>();
        
        if (sObj.getSObjectType() == Lead.getSObjectType()) {
            Lead leadObj = (Lead)sObj;
            pushNotification.Object_API_Name__c = 'Lead';
            pushNotification.RecordId__c = leadObj.Id;
            pushNotification.Body__c =  replaceTemplateParams(template.Body__c.stripHtmlTags(), values);
            
            if (leadObj.BrokerAgent__c != null) {
                pushNotification.Contact__c = leadObj.BrokerAgent__c;
            }
            
        } else if (sObj.getSObjectType() == Case.getSObjectType()) {
            Case caseObj = (Case)sObj;
            pushNotification.Object_API_Name__c = 'Case';
            pushNotification.RecordId__c = caseObj.Id;
            pushNotification.Body__c = replaceTemplateParams(template.Body__c.stripHtmlTags(), values);
            
            if(template.Name == 'Service Request Resolved'){
                if (caseObj.ContactId != null) {
                    pushNotification.Contact__c = caseObj.ContactId; /// send to Respective User
                } 
            }
            
            else if(template.Name == 'User Approved Successfully' || template.Name == 'User Approval Rejected'){
                List<Contact> brokerContacts = [SELECT Id FROM Contact WHERE AccountId = :caseObj.AccountId
                                                AND BrokerContactRole__c INCLUDES ('Admin') LIMIT 1];
                pushNotification.Contact__c = brokerContacts[0].Id; /// send to Admin User
            }
            
            else{
                List<Contact> brokerContacts = [SELECT Id FROM Contact WHERE AccountId = :caseObj.AccountId
                                                AND BrokerContactRole__c INCLUDES ('SuperAdmin') LIMIT 1];
                pushNotification.Contact__c = brokerContacts[0].Id; /// send to Super Admin
            }
            
        }
        else if (sObj.getSObjectType() == Account.getSObjectType()) {
            Account accountObj = (Account)sObj;
            pushNotification.Object_API_Name__c = 'Account';
            pushNotification.RecordId__c = accountObj.Id;
            pushNotification.Title__c = replaceTemplateParams(template.Title__c.stripHtmlTags(), values);
            pushNotification.Body__c = replaceTemplateParams(template.Body__c.stripHtmlTags(), values);
            
            if(template.Name == 'Account Suspended'){
                //pushNotification.Contact__c = accountObj.Age;
            }
            else{
                for (Contact con : accountObj.Contacts) {
                    if (con.BrokerContactRole__c != null &&
                        con.BrokerContactRole__c.contains('SuperAdmin')) {
                            pushNotification.Contact__c = con.Id;
                            break;
                        }
                }
            }
            
            
            
        }
        else if (sObj.getSObjectType() == Contact.getSObjectType()) {
            Contact contactObj = (Contact)sObj;
            pushNotification.Object_API_Name__c = 'Contact';
            pushNotification.RecordId__c = contactObj.Id;
            pushNotification.Body__c = replaceTemplateParams(template.Body__c.stripHtmlTags(), values);
            pushNotification.Contact__c = contactObj.Id;
        }
        else if(sObj.getSObjectType() == BrokerCommission__c.getSObjectType()){
            BrokerCommission__c brokerCommissionObj = (BrokerCommission__c)sObj;
            pushNotification.Object_API_Name__c = 'BrokerCommission__c';
            pushNotification.RecordId__c = brokerCommissionObj.Id;
            pushNotification.Body__c =  replaceTemplateParams(template.Body__c.stripHtmlTags(), values);
            
            if (brokerCommissionObj.Agent__c != null) {
                pushNotification.Contact__c = brokerCommissionObj.Agent__c;
            }
            
        }
        
        else if (sObj.getSObjectType() == SalesOrder__c.getSObjectType()) {
            SalesOrder__c salesOrderObj = (SalesOrder__c)sObj;
            pushNotification.Object_API_Name__c = 'SalesOrder__c';
            pushNotification.RecordId__c = salesOrderObj.Id;
            pushNotification.Body__c = replaceTemplateParams(template.Body__c.stripHtmlTags(), values);
            SalesOrder__c salesOrders = [SELECT Id, Opportunity__c, Opportunity__r.BrokerAgentContact__c FROM SalesOrder__c WHERE Id =:salesOrderObj.Id];
            if (salesOrders.Opportunity__c != null) {
                pushNotification.Contact__c = salesOrders.Opportunity__r.BrokerAgentContact__c;
            }
            
        }        
        return pushNotification;
        
    }
}