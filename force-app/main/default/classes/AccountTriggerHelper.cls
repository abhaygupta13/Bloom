/*
* @Author : Biswajeet Samal
* @CreatedDate : 7th AUG 2024
* @Description : AccountTriggerHelper
*/
/*****************************************************************************************************
* Version       Author      Date             Comment                                                                       
* 1.0           Biswajeet   07AUG2024        Initial draft 
* 1.1           Anjaneya    21April2025      added Category Update
* 1.2           Kalpana   	22May2025        Added handleAfterUpdateFieldUpdates
* 1.3           Swapnil   	15April2026      Move the BAPP after-insert logic to the before-insert context
*****************************************************************************************************/
public class AccountTriggerHelper {
    
    private static final Set<String> royalSalutations = new Set<String>{'Her Royal Highness','His Royal Highness','Her Excellency','His Highness','His Excellency','Sheikh/Sheikah'};
        private static final string CUSTOMER_CATEGORY_DIAMOND { get { return 'Diamond'; } }
    private static final string ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT { get { return 'PersonAccount'; } }
    private static final string ACCOUNT_RT_DEV_NAME_ORGANIZATION_ACCOUNT { get { return 'OrganizationAccount'; } }
    private static final string ACCOUNT_RT_DEV_NAME_BROKER_AGENCY_ACCOUNT { get { return 'Broker_Agency'; } }
    private static final String LINE_MANAGER_USER_ID { get { return 'LineManagerUserId'; } } //BAPP
    private static final String EXEC_SALES_DIR_USER_ID { get { return 'ExecutiveSalesDirectorUserId'; } }//BAPP
    public static final String SUQUR_AL_WATAN = 'Suqur Al Watan';
    private static final String TEMPLATE_ACCOUNT_TERMINATED {get { return 'Account Terminated'; }}
    private static final String TEMPLATE_ACCOUNT_SUSPENDED {get { return 'Account Suspended'; }}
    
    public static void createDocuments(List<Account> newList){
        
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT);
        Id organizationAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_ORGANIZATION_ACCOUNT);
        Id brokerAgencyAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_BROKER_AGENCY_ACCOUNT);
        
        DocumentService objDocumentService = DocumentService.getInstance();
        List<DocumentType__c> accountDocTypeList = objDocumentService.getDocTypes('Account');
        
        List<Document__c> documentList = new List<Document__c>();
        for(Account acc :newList){
            //fetch Suqur Al Watan doc types
            List<DocumentType__c> suqurDocTypeList = objDocumentService.getSuqurAlWatanDocumentTypes(acc.id);
            
            for(DocumentType__c objDocumentType :accountDocTypeList){
                if(objDocumentType.RecordTypeDevName__c == ACCOUNT_RT_DEV_NAME_BROKER_AGENCY_ACCOUNT && acc.RecordTypeId == brokerAgencyAccountRecordTypeId && objDocumentType.Active__c == true){
                    documentList.add(new Document__c(Account__c = acc.Id,DocumentType__c = objDocumentType.Id,Document_Name__c = objDocumentType.Type__c));
                }else if(objDocumentType.RecordTypeDevName__c == ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT && acc.RecordTypeId == personAccountRecordTypeId){
                    documentList.add(new Document__c(Account__c = acc.Id, DocumentType__c = objDocumentType.Id, Document_Name__c = objDocumentType.Type__c));
                }else if(objDocumentType.RecordTypeDevName__c == ACCOUNT_RT_DEV_NAME_ORGANIZATION_ACCOUNT && acc.RecordTypeId == organizationAccountRecordTypeId){
                    documentList.add(new Document__c(Account__c = acc.Id, DocumentType__c = objDocumentType.Id, Document_Name__c = objDocumentType.Type__c));
                }
            }
            // New Suqur Al Watan block(Added By ranjan)
            if(acc.CustomerSubType__c == SUQUR_AL_WATAN && !suqurDocTypeList.isEmpty()){
                for(DocumentType__c suqurDocType : suqurDocTypeList){
                    documentList.add(new Document__c(
                        Account__c       = acc.Id,
                        DocumentType__c  = suqurDocType.Id,
                        Document_Name__c = suqurDocType.Type__c
                    ));
                }
            }
        }
        objDocumentService.insertDocuments(documentList);   
    }
    
    public static void handleSuqurAlWatanDocumentOnUpdate(List<Account> newList, Map<Id, Account> oldMap) {
        DocumentService objDocumentService = DocumentService.getInstance();
        List<Document__c> documentList = new List<Document__c>();
        
        for (Account acc : newList) {
            Account oldAcc = oldMap.get(acc.Id);
            
            // Only proceed if CustomerSubType__c changed TO 'Suqur Al Watan'
            if (acc.CustomerSubType__c == SUQUR_AL_WATAN 
                && oldAcc.CustomerSubType__c != SUQUR_AL_WATAN) {
                    
                    List<DocumentType__c> suqurDocTypeList = 
                        objDocumentService.getSuqurAlWatanDocumentTypes(acc.Id);
                    
                    if (!suqurDocTypeList.isEmpty()) {
                        // Get existing documents to avoid duplicates
                        List<Document__c> existingDocs = 
                            objDocumentService.getDocumentsByParentIds(new Set<Id>{ acc.Id }, Account.SObjectType);
                        
                        Set<Id> existingDocTypeIds = new Set<Id>();
                        for (Document__c doc : existingDocs) {
                            if (doc.DocumentType__c != null) {
                                existingDocTypeIds.add(doc.DocumentType__c);
                            }
                        }
                        
                        for (DocumentType__c suqurDocType : suqurDocTypeList) {
                            if (!existingDocTypeIds.contains(suqurDocType.Id)) {
                                documentList.add(new Document__c(
                                    Account__c       = acc.Id,
                                    DocumentType__c  = suqurDocType.Id,
                                    Document_Name__c = suqurDocType.Type__c
                                ));
                            }
                        }
                    }
                }
        }
        
        if (!documentList.isEmpty()) {
            objDocumentService.insertDocuments(documentList);
        }
    }
    
    public static void handleBeforeInsertFieldUpdates(List<Account> newList) {
        MetadataService objMetadataService = MetadataService.getInstance();
        Id brokerAgencyRtId = Schema.SObjectType.Account.getRecordTypeInfosByName().get('Broker Agency').getRecordTypeId();
        String lineManagerUserId = objMetadataService.getAppSettingTextValue(LINE_MANAGER_USER_ID);//BAPP
        String executiveSalesDirectorUserId = objMetadataService.getAppSettingTextValue(EXEC_SALES_DIR_USER_ID);//BAPP
        for(Account objAccount :newList){
            if(objAccount.RecordTypeId == brokerAgencyRtId){
                objAccount.Send_To_SAP__c = true;
                // BAPP after-insert logic to the before-insert context
                if (String.isNotBlank(objAccount.TypeofEstablishment__c)){
                    objAccount.LineManager__c = lineManagerUserId;
                    objAccount.ExecutiveSalesDirector__c = executiveSalesDirectorUserId;
                }
            }
            if (objAccount.RecordTypeId == brokerAgencyRtId || objAccount.Send_To_SAP__c) {
                objAccount.Integration_Status__c = 'In Progress';
            }
            objAccount.Segment__c = royalSalutations.contains(objAccount.Salutation) ? CUSTOMER_CATEGORY_DIAMOND : '' ;
            if(objAccount.IsPersonAccount){
                objAccount.Emirates_Id__pc = Utility.formatEmiratesId(objAccount.Emirates_Id__pc);
            }
            
            if(String.isNotBlank(objAccount.Nationality__c)){
                objAccount.CountryCodeForSAP__c = objMetadataService.getCountryCodeByNationality(objAccount.Nationality__c);
                objAccount.NationalityInArabic__c = objMetadataService.getNationalityInArabic(objAccount.Nationality__c);
            }
            
            if(objAccount.IsPersonAccount){
                if(objAccount.PrimaryMobileCountryCode__pc != NULL && objAccount.PrimaryMobilePhone__pc != NULL){
                    objAccount.PersonMobilePhone = Utility.formatPhoneNumber(objAccount.PrimaryMobileCountryCode__pc, objAccount.PrimaryMobilePhone__pc);
                }
                if(objAccount.SecondaryMobileCountryCode__pc != NULL && objAccount.SecondaryMobilePhone__pc != NULL){
                    objAccount.PersonHomePhone = Utility.formatPhoneNumber(objAccount.SecondaryMobileCountryCode__pc, objAccount.SecondaryMobilePhone__pc);
                }
                if(objAccount.TertiaryMobileCountryCode__pc != NULL && objAccount.TertiaryMobilePhone__pc != NULL){
                    objAccount.PersonOtherPhone = Utility.formatPhoneNumber(objAccount.TertiaryMobileCountryCode__pc, objAccount.TertiaryMobilePhone__pc);
                }
            }else{
                objAccount.Phone = Utility.formatPhoneNumber(objAccount.PhoneCountryCode__c, objAccount.Phone__c);
            }
        }
    }
    
    public static void handleAfterInsertFieldUpdates(List<Account> newList) {
        
        Set<Id> accountIds = new Set<Id>();
        
        for (Account acc : newList) {
            if (acc.Send_To_SAP__c) {
                accountIds.add(acc.Id);
            }
        }
        
        if (!accountIds.isEmpty()) {
            AccountService accService = AccountService.getInstance();
            List<IntegrationRecord__c> integrationRecordsToInsert = new List<IntegrationRecord__c>();
            List<Account> accountList = accService.getAccountsWithPrimrayContact(accountIds);
            for(Account acc : accountList ){
                integrationRecordsToInsert.add(accService.getIntegrationRecord(acc));
            }
            IntegrationRecordService.getInstance().insertIntegrationRecords(integrationRecordsToInsert);
        }
    }
    
    public static void handleBeforeUpdateFieldUpdates(List<Account> newList, Map<Id, Account> oldMap) {
        MetadataService objMetadataService = MetadataService.getInstance();
        List<Schema.FieldSetMember> sapFieldSetFields = Schema.SObjectType.Account.fieldSets.getMap().get('SAP_Integration_Fields').getFields();
        Id brokerAgencyAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType,ACCOUNT_RT_DEV_NAME_BROKER_AGENCY_ACCOUNT);
        Date todayDate = System.today();
        
        for(Account objAccount :newList){
            Account oldAccount = oldMap.get(objAccount.Id);
            if( objAccount.Salutation != oldMap.get(objAccount.Id).Salutation && 
               royalSalutations.contains(objAccount.Salutation) ){
                   objAccount.Segment__c = CUSTOMER_CATEGORY_DIAMOND ;
               }
            if(objAccount.IsPersonAccount && objAccount.Emirates_Id__pc != oldMap.get(objAccount.Id).Emirates_Id__pc){
                objAccount.Emirates_Id__pc = Utility.formatEmiratesId(objAccount.Emirates_Id__pc);
            }
            
            if(String.isNotBlank(objAccount.Nationality__c) && objAccount.Nationality__c != oldMap.get(objAccount.Id).Nationality__c){
                objAccount.CountryCodeForSAP__c = objMetadataService.getCountryCodeByNationality(objAccount.Nationality__c);
                objAccount.NationalityInArabic__c = objMetadataService.getNationalityInArabic(objAccount.Nationality__c);
            }
            
            if(objAccount.IsPersonAccount){
                if((objAccount.PrimaryMobileCountryCode__pc != oldMap.get(objAccount.Id).PrimaryMobileCountryCode__pc)
                   || (objAccount.PrimaryMobilePhone__pc != oldMap.get(objAccount.Id).PrimaryMobilePhone__pc)){
                       objAccount.PersonMobilePhone = Utility.formatPhoneNumber(objAccount.PrimaryMobileCountryCode__pc, objAccount.PrimaryMobilePhone__pc);
                   }
                
                if((objAccount.SecondaryMobileCountryCode__pc != oldMap.get(objAccount.Id).SecondaryMobileCountryCode__pc)
                   || (objAccount.SecondaryMobilePhone__pc != oldMap.get(objAccount.Id).SecondaryMobilePhone__pc)){
                       objAccount.PersonHomePhone = Utility.formatPhoneNumber(objAccount.SecondaryMobileCountryCode__pc, objAccount.SecondaryMobilePhone__pc);
                   }
                
                if((objAccount.TertiaryMobileCountryCode__pc != oldMap.get(objAccount.Id).TertiaryMobileCountryCode__pc)
                   || (objAccount.TertiaryMobilePhone__pc != oldMap.get(objAccount.Id).TertiaryMobilePhone__pc)){
                       objAccount.PersonOtherPhone = Utility.formatPhoneNumber(objAccount.TertiaryMobileCountryCode__pc, objAccount.TertiaryMobilePhone__pc);
                   }
            }else{
                if((objAccount.PhoneCountryCode__c != oldMap.get(objAccount.Id).PhoneCountryCode__c)
                   || (objAccount.Phone__c != oldMap.get(objAccount.Id).Phone__c)){
                       objAccount.Phone = Utility.formatPhoneNumber(objAccount.PhoneCountryCode__c, objAccount.Phone__c);
                   }
            }
            if (objAccount.RecordTypeId == brokerAgencyAccountRecordTypeId){
                // Reactivation of agency when Trade License is Updated
                Boolean isTradeLicenseUpdated = objAccount.Trade_License_Expiry_Date__c != oldAccount.Trade_License_Expiry_Date__c;
                Boolean isValidFutureDate =  objAccount.Trade_License_Expiry_Date__c != null && objAccount.Trade_License_Expiry_Date__c > todayDate;
                if (isTradeLicenseUpdated && isValidFutureDate) {
                    objAccount.IsSuspended__c = false;
                }
                // Proceed only if ApprovalStatus__c has changed
                if (objAccount.ApprovalStatus__c != oldAccount.ApprovalStatus__c && string.isNotBlank(objAccount.TypeofEstablishment__c)) {
                    // Approved by Executive Sales Director + Suspend
                    if (objAccount.ApprovalStatus__c == 'Approved By Executive Sales Director' && objAccount.Scenarios__c == 'Suspend') {
                        objAccount.IsActive__c = false;
                        objAccount.IsSuspended__c = true;
                    }
                    // Approved by Executive Sales Director + Terminate
                    else if (objAccount.ApprovalStatus__c == 'Approved By Executive Sales Director' && objAccount.Scenarios__c == 'Terminate') {
                        objAccount.IsActive__c = false;
                        objAccount.Blacklisted__c = true;
                        objAccount.TerminationDate__c = System.today();
                    }
                }
            }
            // Set the Send_To_SAP__c field to true based on changes made in the FieldSet SAP_Integration_Fields.
            for (FieldSetMember member : sapFieldSetFields){
                String field = member.getFieldPath();
                if (objAccount.get(field) != oldMap.get(objAccount.Id).get(field)){
                    objAccount.Send_To_SAP__c = true;
                    break;
                }
            }
            if(!oldMap.get(objAccount.Id).Send_To_SAP__c && objAccount.Send_To_SAP__c){
                objAccount.Integration_Status__c = 'In Progress';
            }
        }
    }
    
    public static void handleAfterUpdateFieldUpdates(List<Account> newList, Map<Id, Account> oldMap) {
        List<Contact> contactsToUpdate = new List<Contact>();
        List<Id> accountIdsForEmail = new List<Id>();
        List<PushNotification__c> pushNotificationRecords = new List<PushNotification__c>();
        PushNotificationService objPushNotificationService = PushNotificationService.getInstance();
        NotificationService objNotificationService = NotificationService.getInstance();
        ContactService contactService = ContactService.getInstance();
        Set<String> templateNames = new Set<String>{TEMPLATE_ACCOUNT_TERMINATED,TEMPLATE_ACCOUNT_SUSPENDED};
            Map<String, PushNotificationTemplate__c> templateMap = objNotificationService.getPushNotificationTemplates(templateNames);
        Id brokerAgencyAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType,ACCOUNT_RT_DEV_NAME_BROKER_AGENCY_ACCOUNT);
        Date todayDate = System.today();
        Set<Id> accountIdsForReactivation = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        
        for (Account acc : newList) {
            Account oldAcc = oldMap.get(acc.Id);
            if (!oldMap.get(acc.Id).Send_To_SAP__c && acc.Send_To_SAP__c) {
                accountIds.add(acc.Id);
            }
            if (acc.RecordTypeId == brokerAgencyAccountRecordTypeId){
                // Reactivation of agent when Trade License is Updated
                Boolean isTradeLicenseUpdated = acc.Trade_License_Expiry_Date__c != oldAcc.Trade_License_Expiry_Date__c;
                Boolean isValidFutureDate =acc.Trade_License_Expiry_Date__c != null && acc.Trade_License_Expiry_Date__c > todayDate;
                if (isTradeLicenseUpdated && isValidFutureDate) {
                    accountIdsForReactivation.add(acc.Id);
                }
                // Proceed only if IsActive__c has changed
                if (acc.IsActive__c != oldAcc.IsActive__c) {
                    // Approved by Executive Sales Director + Suspend
                    if (acc.IsSuspended__c != oldAcc.IsSuspended__c && acc.ApprovalStatus__c == 'Approved By Executive Sales Director' && acc.Scenarios__c == 'Suspend') {
                        pushNotificationRecords.add(objPushNotificationService.getPushNotificationRecord( acc,templateMap.get(TEMPLATE_ACCOUNT_SUSPENDED),new List<String>()));
                        List<Contact> conSuspendList = contactService.getContactByAccountId(acc.Id);
                        for (Contact con : conSuspendList) {
                            contactsToUpdate.add(
                                new Contact(
                                    Id = con.Id,
                                    IsSuspended__c = true,
                                    SuspensionStartDate__c = acc.SuspensionStartDate__c,
                                    SuspensionEndDate__c = acc.SuspensionEndDate__c,
                                    Suspension_Reason__c =  acc.SuspensionReason__c
                                )
                            );
                        }
                        accountIdsForEmail.add(acc.Id);
                    }
                    // Approved by Executive Sales Director + Terminate
                    else if (acc.Blacklisted__c != oldAcc.Blacklisted__c && acc.ApprovalStatus__c == 'Approved By Executive Sales Director' && acc.Scenarios__c == 'Terminate') {
                        pushNotificationRecords.add( objPushNotificationService.getPushNotificationRecord(acc,templateMap.get(TEMPLATE_ACCOUNT_TERMINATED),new List<String>()));
                        List<Contact> conTerminateList = contactService.getContactByAccountId(acc.Id);
                        for (Contact con : conTerminateList) {
                            contactsToUpdate.add(
                                new Contact(
                                    Id = con.Id,
                                    Broker_Restriction_Type__c = 'Terminate',
                                    TerminationApprovalStatus__c = 'Approved',
                                    ApprovalStatus__c ='Approved By Executive Sales Director',
                                    BlacklistReason__c = acc.Blacklist_Reason__c
                                )
                            );
                        }
                        accountIdsForEmail.add(acc.Id);
                    }
                }
                if(acc.ApprovalStatus__c != oldAcc.ApprovalStatus__c){
                    // Approved by Line Manager + Suspend
                    if (acc.ApprovalStatus__c == 'Approved By Line Manager' && acc.Scenarios__c == 'Suspend' ) {
                        sendNotificationEmail( acc,'Line Manager Approved Suspend');
                    }
                    // Approved by Line Manager + Terminate
                    else if (acc.ApprovalStatus__c == 'Approved By Line Manager' && acc.Scenarios__c == 'Terminate') {
                        sendNotificationEmail( acc,'Line Manager Approved');
                    }
                }
            }
        }
        
        if (!accountIds.isEmpty()) {
            AccountService accService = AccountService.getInstance();
            List<IntegrationRecord__c> integrationRecordsToInsert = new List<IntegrationRecord__c>();
            List<Account> accountList = accService.getAccountsWithPrimrayContact(accountIds);
            for(Account acc : accountList ){
                integrationRecordsToInsert.add(accService.getIntegrationRecord(acc));
            }
            IntegrationRecordService integService = IntegrationRecordService.getInstance();
            integService.insertIntegrationRecords(integrationRecordsToInsert);
        }
        if (!accountIdsForReactivation.isEmpty()) {
            List<Contact> reactivationContacts = contactService.getContactByAccountIds(accountIdsForReactivation);
            for (Contact con : reactivationContacts) {
                con.IsActive__c = true;
                con.IsSuspended__c = false;
                con.SuspensionStartDate__c = null;
                con.SuspensionEndDate__c = null;
                con.Suspension_Reason__c = null;
            }
            contactsToUpdate.addAll(reactivationContacts);
        }
        // Insert Push Notifications
        objPushNotificationService.insertPushNotifications(pushNotificationRecords);
        // Update related Contacts
        contactService.updateContacts(contactsToUpdate);
        // Send Suspension/Termination emails
        BAPPSuspentionTerminationEmailHandler.sendWarningEmails(accountIdsForEmail);
        
    }
    
    public static void sendNotificationEmail(Account acc, String templateName) {
        //  Get Email Template by DeveloperName (using the variable, not string literal)
        EmailTemplate emailTemplate = EmailTemplateService.getEmailTemplateByName(templateName);
        
        if (emailTemplate == null) {
            System.debug(' No email template found with DeveloperName: ' + templateName);
            return;
        }
        
        //  Get Users (Line Manager + Executive Sales Director) assigned on Account
        Id lineManagerId = acc.LineManager__c;
        Id executiveSalesDirectorId = acc.ExecutiveSalesDirector__c;
        
        List<Id> toUserIds = new List<Id>();
        if (lineManagerId != null) toUserIds.add(lineManagerId);
        if (executiveSalesDirectorId != null) toUserIds.add(executiveSalesDirectorId);
        
        if (toUserIds.isEmpty()) {
            System.debug(' No recipients found for Account: ' + acc.Id);
            return;
        }
        
        //  Query user emails
        Map<Id, User> userMap = new Map<Id, User>([SELECT Id, Email FROM User WHERE Id IN :toUserIds]);
        
        //  Prepare list of emails to send
        List<Messaging.SingleEmailMessage> mails = new List<Messaging.SingleEmailMessage>();
        
        for (User u : userMap.values()) {
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setTemplateId(emailTemplate.Id);
            mail.setTargetObjectId(u.Id);
            //mail.setWhatId(acc.Id);
            mail.setSaveAsActivity(false);
            mails.add(mail);
        }             
        
        //  Send all emails in one call
        if (!mails.isEmpty()) {
            Messaging.sendEmail(mails);
            System.debug('Email sent using template: ' + templateName + ' for Account: ' + acc.Id);
        }
    }
}