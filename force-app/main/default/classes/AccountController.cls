/*****************************************************************************************
Class       : AccountController
Author      : Jay
Description : Account Controller class
Test class  : AccountControllerTest
Created Date: 29 AUG 2024
------------------------------------------------------------------------------------------
-- History --
------------------------------------------------------------------------------------------
Sr.No.  version              Date                Details
1.          V1.0             29AUG2024           Initial Version 
*****************************************************************************************/
public without sharing class AccountController {
    
    private static final string ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT { get { return 'PersonAccount'; } }
    private static final string ACCOUNT_RT_DEV_NAME_ORGANIZATION_ACCOUNT { get { return 'OrganizationAccount'; } }
    private static final string ACCOUNT_RT_DEV_NAME_BROKER_ACCOUNT { get { return 'Broker_Agency'; } }
    private static final String CP_COMMUNICATION_PREFERNCE = 'Customer_Communication_Preferences_Edit_Access';
    private static final String COMMUNICATION_OPT_OUT_NO_ACCESS_MESSAGE = 'You do not have permission to update communication preferences.';
    
    @AuraEnabled
    public static List<Account> getIndividualAccount(String email, String countryCode, String phoneNumber, String eid, String passportNumber, String nationality) {
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT);
        List<Account> accList = new List<Account>();
        if(String.isNotBlank(eid)){
            eid = Utility.formatEmiratesId(eid);
            accList = [SELECT Id, Name, NameinArabic__c FROM Account WHERE Emirates_Id__pc = :eid AND RecordTypeId = :personAccountRecordTypeId];
        }else if(String.isNotBlank(email)){
            accList = [SELECT Id, Name, NameinArabic__c FROM Account WHERE PersonEmail = :email AND RecordTypeId = :personAccountRecordTypeId];
        }else if(String.isNotBlank(phoneNumber) && String.isNotBlank(countryCode)){
            accList = [SELECT Id, Name, NameinArabic__c FROM Account WHERE MobileCountryCode__c = :countryCode AND PersonMobilePhone = :phoneNumber AND RecordTypeId = :personAccountRecordTypeId];
        }else if(String.isNotBlank(nationality) && String.isNotBlank(passportNumber) ){
            accList = [SELECT Id, Name, NameinArabic__c FROM Account WHERE Nationality__c = :nationality AND PassportNumber__pc = :passportNumber AND RecordTypeId = :personAccountRecordTypeId];
        }
        return accList;
    }
    
    @AuraEnabled
    public static List<Account> getOrganizationAccount(String registrationAuthority, String tradeLicenseNumber) {
        Id organizationAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_ORGANIZATION_ACCOUNT);
        List<Account> accList = new List<Account>();
        accList = [SELECT Id, Name, NameinArabic__c FROM Account 
                   WHERE Trade_License_No__c = :tradeLicenseNumber
                   AND Registration_Authority__c = :registrationAuthority 
                   AND RecordTypeId = :organizationAccountRecordTypeId];
        return accList;
    }
    
    @AuraEnabled
    public static Map<String,String> getNationality(){
        return Utility.getPicklistValues(Account.SObjectType, 'Nationality__c');
    }
    
    @AuraEnabled
    public static Map<String,String> getMobileCountryCode(){
        return Utility.getPicklistValues(Contact.SObjectType, 'MobileCountryCode__c');
    }
    
    @AuraEnabled
    public static Map<String,String> getRegistrationAuthority(){
        return Utility.getPicklistValues(Lead.SObjectType, 'RegistrationAuthority__c');
    }
    
    @AuraEnabled
    public static Id getBrokerAccountRecordTypeId(){
        return Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_BROKER_ACCOUNT);
    }
    
    /**
    * @description Checks if the running user can edit communication opt-out preferences.
    * @return True when the user has the Communication_Opt_In_Opt_Out custom permission.
    */
    private static Boolean hasCommunicationPermission(){
        return FeatureManagement.checkPermission(CP_COMMUNICATION_PREFERNCE);
    }
    
    //added by Ranjan
	@AuraEnabled
	public static string getAccountProfileView(Id recordId){
    try{
        AccountView objAccountView = new AccountView();
        AccountService objAccountService = AccountService.getInstance();
        Account objAccount = objAccountService.getAccountById(recordId);
        Map<String, Decimal> primarySummary = objAccountService.getPrimaryBuyerSalesOrderSummary(recordId);
        Map<String, Decimal> jointSummary   = objAccountService.getJointBuyerSalesOrderSummary(recordId);
        
        objAccountView.accountId = objAccount.Id;
        objAccountView.name = objAccount.Name;
        objAccountView.email = objAccount.Email__c;
        objAccountView.mobile = objAccount.Mobile__c;
        objAccountView.segment = objAccount.Segment__c;
        objAccountView.totalActiveProperties = (primarySummary.get('orderCount') + jointSummary.get('orderCount')).intValue();
		objAccountView.totalActivePropertyValue = primarySummary.get('totalValue') + jointSummary.get('totalValue');
        objAccountView.hasOptedOutOfEmail = objAccount.PersonHasOptedOutOfEmail;
        objAccountView.hasOptedOutOfSMS = objAccount.HasOptedOutOfSMS__pc;
        objAccountView.hasOptedOutOfWhatsApp = objAccount.HasOptedOutOfWhatsApp__pc;
        objAccountView.hasDoNotCall = objAccount.PersonDoNotCall;
        objAccountView.canEditPreferences = hasCommunicationPermission();
        return JSON.serialize(objAccountView);
    }catch(System.exception ex){
        throw new AuraHandledException('Error: '+ ex.getMessage());   
    }
  }
    
    //added by ranjan
    @AuraEnabled
    public static void updateAccountCardView(String accountViewJSON){
        if(!hasCommunicationPermission()){
            AuraHandledException noAccessException = new AuraHandledException(COMMUNICATION_OPT_OUT_NO_ACCESS_MESSAGE);
            noAccessException.setMessage(COMMUNICATION_OPT_OUT_NO_ACCESS_MESSAGE);
            throw noAccessException;
        }
        try{
            if(String.isNotEmpty(accountViewJSON)){
                AccountService objAccountService = AccountService.getInstance();
                AccountView objAccountView = (AccountView) JSON.deserialize(accountViewJSON, AccountView.class);
                Account objAccount = new Account(Id = objAccountView.accountId);
                objAccount.PersonHasOptedOutOfEmail = objAccountView.hasOptedOutOfEmail;
                objAccount.HasOptedOutOfSMS__pc = objAccountView.hasOptedOutOfSMS;
                objAccount.HasOptedOutOfWhatsApp__pc = objAccountView.hasOptedOutOfWhatsApp;
                objAccount.PersonDoNotCall = objAccountView.hasDoNotCall;
                objAccountService.updateAccount(objAccount);
            }
        }catch(System.exception ex){
            throw new AuraHandledException('Error: '+ ex.getMessage());   
        }
    }
    
    //added by ranjan
    public class AccountView{
        public Id accountId {get;set;}
        public string name {get;set;}
        public string email {get;set;}
        public string mobile {get;set;}
        public string segment {get;set;}
        public integer totalActiveProperties {get;set;}
        public decimal totalActivePropertyValue {get;set;}
        public Boolean hasOptedOutOfEmail {get;set;}
        public Boolean hasOptedOutOfSMS {get;set;}
        public Boolean hasOptedOutOfWhatsApp {get;set;}
        public Boolean hasDoNotCall {get;set;}
        public Boolean canEditPreferences {get;set;}

    }
}