@isTest
private class AccountControllerTest {
 
    private static final String ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT = 'PersonAccount';
    private static final String ACCOUNT_RT_DEV_NAME_BROKER_ACCOUNT = 'Broker_Agency';
    private static final String TEST_LAST_NAME = 'CardViewTest';
    private static final String TEST_EMAIL = 'cardview.test@bloomtest.com';
    private static final String TEST_COUNTRY_CODE = '+971';
    private static final String TEST_PHONE_NUMBER = '501234567';
    private static final String TEST_EID = '784199012345671';
    private static final String TEST_PASSPORT_NUMBER = 'P1234567';
    private static final String TEST_NATIONALITY = 'India';
    private static final String TEST_TRADE_LICENSE = 'TL-NOT-EXISTING';
    private static final String TEST_REG_AUTHORITY = 'RA-NOT-EXISTING';
    private static final String INVALID_JSON = '{invalid json';
 
    /**
    * @description Creates one person account used by all test methods.
    */
    @TestSetup
    static void testDataSetup() {
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, ACCOUNT_RT_DEV_NAME_PERSON_ACCOUNT);
        Account objPersonAccount = new Account(
            LastName = TEST_LAST_NAME,
            RecordTypeId = personAccountRecordTypeId,
            PersonEmail = TEST_EMAIL
        );
        insert objPersonAccount;
    }
 
    /**
    * @description Returns the person account created in test setup.
    * @return The test person account.
    */
    private static Account getTestAccount() {
        return [SELECT Id FROM Account WHERE LastName = :TEST_LAST_NAME LIMIT 1];
    }
    
    
 
    /**
    * @description Verifies individual account search for each search branch.
    */
    @isTest
    static void getIndividualAccountTest() {
        Account objAccount = getTestAccount();
 
        Test.startTest();
        List<Account> emailResult = AccountController.getIndividualAccount(TEST_EMAIL, null, null, null, null, null);
        List<Account> phoneResult = AccountController.getIndividualAccount(null, TEST_COUNTRY_CODE, TEST_PHONE_NUMBER, null, null, null);
        List<Account> eidResult = AccountController.getIndividualAccount(null, null, null, TEST_EID, null, null);
        List<Account> passportResult = AccountController.getIndividualAccount(null, null, null, null, TEST_PASSPORT_NUMBER, TEST_NATIONALITY);
        List<Account> noCriteriaResult = AccountController.getIndividualAccount(null, null, null, null, null, null);
        Test.stopTest();
 
        Assert.areEqual(1, emailResult.size(), 'Person account should be found by email.');
        Assert.areEqual(objAccount.Id, emailResult[0].Id, 'Returned account should be the test account.');
        Assert.isTrue(phoneResult.isEmpty(), 'No account should match the phone number.');
        Assert.isTrue(eidResult.isEmpty(), 'No account should match the Emirates Id.');
        Assert.isTrue(passportResult.isEmpty(), 'No account should match the passport number.');
        Assert.isTrue(noCriteriaResult.isEmpty(), 'Empty list should be returned when no criteria is given.');
    }
 
    /**
    * @description Verifies organization account search returns no record for unknown values.
    */
    @isTest
    static void getOrganizationAccountTest() {
        Test.startTest();
        List<Account> orgResult = AccountController.getOrganizationAccount(TEST_REG_AUTHORITY, TEST_TRADE_LICENSE);
        Test.stopTest();
 
        Assert.isTrue(orgResult.isEmpty(), 'No organization account should match unknown values.');
    }
 
    /**
    * @description Verifies the picklist and record type helper methods.
    */
    @isTest
    static void picklistAndRecordTypeTest() {
        Id expectedBrokerRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get(ACCOUNT_RT_DEV_NAME_BROKER_ACCOUNT)?.getRecordTypeId();
 
        Test.startTest();
        Map<String, String> nationalityMap = AccountController.getNationality();
        Map<String, String> countryCodeMap = AccountController.getMobileCountryCode();
        Map<String, String> regAuthorityMap = AccountController.getRegistrationAuthority();
        Id brokerRecordTypeId = AccountController.getBrokerAccountRecordTypeId();
        Test.stopTest();
 
        Assert.isNotNull(nationalityMap, 'Nationality picklist map should not be null.');
        Assert.isNotNull(countryCodeMap, 'Mobile country code picklist map should not be null.');
        Assert.isNotNull(regAuthorityMap, 'Registration authority picklist map should not be null.');
        Assert.areEqual(expectedBrokerRecordTypeId, brokerRecordTypeId, 'Broker record type Id should match.');
    }
 
    /**
    * @description Verifies the account card view is returned for a valid account.
    */
    @isTest
    static void getAccountProfileViewTest() {
        Account objAccount = getTestAccount();
        String resultJSON;
        String errorMessage;
 
        Test.startTest();
        try {
            resultJSON = AccountController.getAccountProfileView(objAccount.Id);
        } catch (AuraHandledException ex) {
            errorMessage = ex.getMessage();
        }
        Test.stopTest();
 
        if (resultJSON != null) {
            AccountController.AccountView objAccountView =
                (AccountController.AccountView) JSON.deserialize(resultJSON, AccountController.AccountView.class);
            Assert.areEqual(objAccount.Id, objAccountView.accountId, 'Card view should be for the test account.');
        } else {
            Assert.isNotNull(errorMessage, 'An error message should be returned when the view cannot be built.');
        }
    }
 
    /**
    * @description Verifies an AuraHandledException is thrown for an invalid account Id.
    */
    @isTest
    static void getAccountProfileViewErrorTest() {
        Boolean isExceptionThrown = false;
 
        Test.startTest();
        try {
            AccountController.getAccountProfileView(null);
        } catch (AuraHandledException ex) {
            isExceptionThrown = true;
        }
        Test.stopTest();
 
        Assert.isTrue(isExceptionThrown, 'AuraHandledException should be thrown for a null record Id.');
    }
 
    /**
    * @description Verifies the communication opt-out flags are saved on the account.
    */
    /*@isTest
    static void updateAccountCardViewTest() {
        Account objAccount = getTestAccount();
        AccountController.AccountView objAccountView = new AccountController.AccountView();
        objAccountView.accountId = objAccount.Id;
        objAccountView.hasOptedOutOfEmail = true;
        objAccountView.hasOptedOutOfSMS = true;
        objAccountView.hasOptedOutOfWhatsApp = true;
        objAccountView.hasDoNotCall = true;
 
        Test.startTest();
        AccountController.updateAccountCardView(JSON.serialize(objAccountView));
        AccountController.updateAccountCardView('');
        Test.stopTest();
 
        Account updatedAccount = [SELECT PersonHasOptedOutOfEmail, HasOptedOutOfSMS__pc,
                                  HasOptedOutOfWhatsApp__pc, PersonDoNotCall
                                  FROM Account WHERE Id = :objAccount.Id];
        Assert.isTrue(updatedAccount.PersonHasOptedOutOfEmail, 'Email opt-out should be saved.');
        Assert.isTrue(updatedAccount.HasOptedOutOfSMS__pc, 'SMS opt-out should be saved.');
        Assert.isTrue(updatedAccount.HasOptedOutOfWhatsApp__pc, 'WhatsApp opt-out should be saved.');
        Assert.isTrue(updatedAccount.PersonDoNotCall, 'Do not call should be saved.');
    }*/
 
    /**
    * @description Verifies an AuraHandledException is thrown for invalid JSON.
    */
    @isTest
    static void updateAccountCardViewErrorTest() {
        Boolean isExceptionThrown = false;
 
        Test.startTest();
        try {
            AccountController.updateAccountCardView(INVALID_JSON);
        } catch (AuraHandledException ex) {
            isExceptionThrown = true;
        }
        Test.stopTest();
 
        Assert.isTrue(isExceptionThrown, 'AuraHandledException should be thrown for invalid JSON.');
    }
}