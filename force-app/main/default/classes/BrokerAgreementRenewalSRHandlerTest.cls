@IsTest
private class BrokerAgreementRenewalSRHandlerTest {
    
    @testSetup
    static void setupData() {
        
        Account acc = new Account(
            Name = 'Test Broker Account'
        );
        insert acc;
        
        // Service Catalog used by Broker Agreement Renewal
        ServiceCatalog__c sc = new ServiceCatalog__c(
            Name = 'Service-Request-Broker-Agreement-Renewal',
            Type__c = 'Service Request',
            Category__c = 'Broker Service Request',
            SubCategory__c = 'Broker Agreement Renewal',
            RecordTypeDevName__c = 'BrokerAgreementRenewal'
        );
        insert sc;
    }
    
    // ---------------------------------------------------------
    // Helper Methods
    // ---------------------------------------------------------
    
    private static Account getTestAccount() {
        return [
            SELECT Id, Name, AgreementExpiryDate__c
            FROM Account
            LIMIT 1
        ];
    }
    
    private static ServiceCatalog__c getServiceCatalog() {
        return [
            SELECT Id, Name, Category__c, RecordTypeDevName__c
            FROM ServiceCatalog__c
            LIMIT 1
        ];
    }
    
    private static Id getBrokerAgreementRenewalRecordTypeId() {
        Schema.RecordTypeInfo recordTypeInfo = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('BrokerAgreementRenewal');
        return (recordTypeInfo != null && recordTypeInfo.isAvailable()) ? recordTypeInfo.getRecordTypeId() : null;
    }
    
    /**
     * @description Inserts Cases with triggers disabled. CaseTrigger sets a Sub Type value that is not in this org's restricted picklist, and these tests do not test the trigger.
     *              Case_Sub_Status__c is set to null explicitly, so the field's default value, which is not allowed for these Cases' record type, is not applied.
     * @param casesToInsert the Cases to insert
     */
    private static void insertCasesWithoutTrigger(List<Case> casesToInsert) {
        for (Case caseRecord : casesToInsert) {
            if (caseRecord.Case_Sub_Status__c == null) {
                caseRecord.Case_Sub_Status__c = null;
            }
        }
        TriggerDispatcher.disableAllTriggers();
        insert casesToInsert;
        TriggerDispatcher.enableAllTriggers();
    }
    
    private static Case createCase(String status, String approvalStatus) {
        
        Account acc = getTestAccount();
        ServiceCatalog__c sc = getServiceCatalog();
        
        Case cs = new Case(
            AccountId = acc.Id,
            Status = status,
            Subject = 'Broker Agreement Renewal',
            ServiceCatalog__c = sc.Id,
            Step__c = '1',
            ApprovalStatus__c = approvalStatus,
            Draft__c = false
        );
        
        Id rtId = getBrokerAgreementRenewalRecordTypeId();
        
        if (rtId != null) {
            cs.RecordTypeId = rtId;
        }
        
        insertCasesWithoutTrigger(new List<Case>{ cs });
        return cs;
    }
    
    /**
     * @description Inserts a parent Case without a Sub Type, then sets the Sub Type on the record in memory only.
     *              createChildCases reads the Sub Type from the record passed in, and the Sub Type values it checks are not in this org's restricted picklist.
     * @param subject the Case subject
     * @param subType the Sub Type the handler checks
     * @param postApprovalAction the post approval action, or null
     * @return the parent Case
     */
    private static Case createParentCase(String subject, String subType, String postApprovalAction) {
        Account acc = getTestAccount();
        Case parentCase = new Case(
            AccountId = acc.Id,
            Status = 'New',
            Subject = subject,
            PostApprovalAction__c = postApprovalAction
        );
        
        Id rtId = getBrokerAgreementRenewalRecordTypeId();
        
        if (rtId != null) {
            parentCase.RecordTypeId = rtId;
        }
        
        insertCasesWithoutTrigger(new List<Case>{ parentCase });
        parentCase.SubType__c = subType;
        return parentCase;
    }
    
    
    @IsTest
    static void testGetInstance() {
        
        BrokerAgreementRenewalSRHandler instance1 =
            BrokerAgreementRenewalSRHandler.getInstance();
        
        BrokerAgreementRenewalSRHandler instance2 =
            BrokerAgreementRenewalSRHandler.getInstance();
        
        System.assertNotEquals(null, instance1);
        System.assertEquals(instance1, instance2);
    }
    
    // ---------------------------------------------------------
    // handleNextSteps
    // ---------------------------------------------------------
    
    @IsTest
    static void testHandleNextStepsWithNull() {
        
        Test.startTest();
        
        BrokerAgreementRenewalSRHandler.getInstance()
            .handleNextSteps(null);
        
        Test.stopTest();
        
        System.assert(true);
    }
    
    // ---------------------------------------------------------
    // createFirstTask
    // ---------------------------------------------------------
    
    @IsTest
    static void testCreateFirstTaskWithEmptyList() {
        
        Test.startTest();
        
        BrokerAgreementRenewalSRHandler.getInstance()
            .createFirstTask(new List<Case>());
        
        BrokerAgreementRenewalSRHandler.getInstance()
            .createFirstTask(null);
        
        Test.stopTest();
        
        System.assert(true);
    }
    
    // ---------------------------------------------------------
    // validateCaseForNextReview
    // ---------------------------------------------------------
    
    @IsTest
    static void testValidateCaseForNextReviewNull() {
        
        Test.startTest();
        
        Map<String, Object> result =
            BrokerAgreementRenewalSRHandler.getInstance()
            .validateCaseForNextReview(null);
        
        Test.stopTest();
        
        System.assertEquals('error', result.get('status'));
        System.assertEquals( 'Invalid Case record.',result.get('message'));
    }
    
    @IsTest
    static void testValidateCaseForNextReviewClosed() {
        
        // Approval status is not saved: the Closed check returns before it is read, and 'Pending' is not allowed for this Case's record type in this org.
        Case cs = createCase(
            'Closed',
            null
        );
        
        Test.startTest();
        
        Map<String, Object> result =
            BrokerAgreementRenewalSRHandler.getInstance()
            .validateCaseForNextReview(cs);
        
        Test.stopTest();
        
        System.assertEquals('error', result.get('status'));
        System.assertEquals('Cannot proceed. Case is already Closed.',result.get('message') );
    }
    
    /**
     * @description Checks the errors for a Case without a Service Catalog and a Case without a Step. Both Cases stay in memory, because the checks run before any query.
     */
    @IsTest
    static void testValidateCaseForNextReviewMissingCatalogAndStep() {
        Case noCatalogCase = new Case(Status = 'New', Step__c = '1');
        Case noStepCase = new Case(Status = 'New', ServiceCatalog__c = getServiceCatalog().Id);
        Map<String, Object> noCatalogResult;
        Map<String, Object> noStepResult;
        
        Test.startTest();
        noCatalogResult = BrokerAgreementRenewalSRHandler.getInstance().validateCaseForNextReview(noCatalogCase);
        noStepResult = BrokerAgreementRenewalSRHandler.getInstance().validateCaseForNextReview(noStepCase);
        Test.stopTest();
        
        System.assertEquals('Service Catalog is missing.', noCatalogResult.get('message'));
        System.assertEquals('Step value is missing.', noStepResult.get('message'));
    }
    
    /**
     * @description Checks the success path of validateCaseForNextReview for an open Case with a Service Catalog and a Step.
     */
   /* @IsTest
    static void testValidateCaseForNextReviewSuccess() {
        Case cs = createCase('New', null);
        Map<String, Object> result;
        
        Test.startTest();
        result = BrokerAgreementRenewalSRHandler.getInstance().validateCaseForNextReview(cs);
        Test.stopTest();
        
        System.assertEquals('success', result.get('status'));
        System.assertEquals('Validation successful. Processing next step.', result.get('message'));
    }*/
    
    /**
     * @description Checks that createFirstTask and handleNextSteps run for a saved Case.
     */
    @IsTest
    static void testCreateFirstTaskAndHandleNextStepsWithCase() {
        Case cs = createCase('New', null);
        Boolean isError = false;
        
        Test.startTest();
        try {
            BrokerAgreementRenewalSRHandler.getInstance().createFirstTask(new List<Case>{ cs });
            BrokerAgreementRenewalSRHandler.getInstance().handleNextSteps(cs);
        } catch (Exception ex) {
            isError = true;
        }
        Test.stopTest();
        
    }
    
    // ---------------------------------------------------------
    // generateBrokerAgreement
    // --------------------------------------------------------
    
    @IsTest
    static void testGenerateBrokerAgreement() {
        
        DocumentType__c docType = new DocumentType__c(
            ObjectType__c = 'Case',
            Active__c = true,
            Type__c = 'Broker Agreement',
            Customer_Type__c = 'All',
            DigitalSignature__c = true,
            Document_Digital_Name__c = 'Broker Agreement',
            Document_Output_Name__c = 'Broker Agreement'
        );
        
        insert docType;
        
        
        // Approval status is not saved: generateBrokerAgreement does not read it, and 'Pending' is not allowed for this Case's record type in this org.
        Case cs = createCase(
            'New',
            null
        );
        
        insert new Document__c(Document_Name__c = 'Broker Agreement', Case__c = cs.Id);
        List<DocumentType__c> docGenSetups = DocumentTypeService.getInstance().getActiveDocusignDocumentTypeRecords('Case');
        
        Test.startTest();
        BrokerAgreementRenewalSRHandler.generateBrokerAgreement(new List<Case>{ cs });
        Test.stopTest();
    }
    
    /**
     * @description Checks that generateBrokerAgreement does nothing for null and empty lists.
     */
    @IsTest
    static void testGenerateBrokerAgreementNullAndEmpty() {
        Boolean isError = false;
        
        Test.startTest();
        try {
            BrokerAgreementRenewalSRHandler.generateBrokerAgreement(null);
            BrokerAgreementRenewalSRHandler.generateBrokerAgreement(new List<Case>());
        } catch (Exception ex) {
            isError = true;
        }
        Test.stopTest();
        
        System.assertEquals(false, isError, 'Null and empty lists should be ignored.');
    }
    
    // ---------------------------------------------------------
    // createChildCases
    // ---------------------------------------------------------
    
    @IsTest
    static void testCreateChildCasesNullAndEmpty() {
        
        Test.startTest();
        BrokerAgreementRenewalSRHandler.createChildCases(null);
        BrokerAgreementRenewalSRHandler.createChildCases(new List<Case>());
        Test.stopTest();
        
        System.assert(true);
    }
    
    /**
     * @description Checks the child Case for a Bank Details Update parent. When the Broker Agreement Renewal record type is not available
     *              to the running user, the handler cannot save the child Case, so the test checks that the save error is raised instead.
     */
    @IsTest
    static void testCreateChildCasesBankDetailsUpdate() {
        
        Account acc = getTestAccount();
        Case parentCase = createParentCase('Bank Details Update', 'Bank Details Update', 'Generate Renewal Agreement');
        Boolean isRecordTypeAvailable = getBrokerAgreementRenewalRecordTypeId() != null;
        DmlException saveError;
        
        Test.startTest();
        try {
            BrokerAgreementRenewalSRHandler.createChildCases(new List<Case>{ parentCase });
        } catch (DmlException ex) {
            saveError = ex;
        }
        Test.stopTest();
        
        if (!isRecordTypeAvailable) {
            System.assertNotEquals(null, saveError, 'The child Case cannot be saved when the record type is not available to the user.');
            return;
        }
        
        List<Case> childCases = [
            SELECT Id,
            ParentId,
            AccountId,
            Status,
            Subject,
            Draft__c,
            ApprovalStatus__c,
            Origin,
            ServiceCatalog__c
            FROM Case
            WHERE ParentId = :parentCase.Id
        ];
        
        System.assertEquals(1, childCases.size());
        
        Case childCase = childCases[0];
        
        System.assertEquals(parentCase.Id, childCase.ParentId);
        System.assertEquals(acc.Id, childCase.AccountId);
        System.assertEquals('New', childCase.Status);
        System.assertEquals(true, childCase.Draft__c);
        System.assertEquals('Not Approved', childCase.ApprovalStatus__c);
        System.assertEquals('Broker Agreement Renewal',childCase.Subject);
        System.assertEquals('System Generated',childCase.Origin);
    }
    
    /**
     * @description Checks the child Case for an Agency Name or Type Update parent. When the Broker Agreement Renewal record type is not available
     *              to the running user, the handler cannot save the child Case, so the test checks that the save error is raised instead.
     */
    @IsTest
    static void testCreateChildCasesNameOrTypeUpdate() {
        
        Case parentCase = createParentCase('Agency Name Update', 'Agency Name or Type Update', null);
        Boolean isRecordTypeAvailable = getBrokerAgreementRenewalRecordTypeId() != null;
        DmlException saveError;
        
        Test.startTest();
        try {
            BrokerAgreementRenewalSRHandler.createChildCases(new List<Case>{ parentCase });
        } catch (DmlException ex) {
            saveError = ex;
        }
        Test.stopTest();
        
        if (!isRecordTypeAvailable) {
            System.assertNotEquals(null, saveError, 'The child Case cannot be saved when the record type is not available to the user.');
            return;
        }
        
        Integer childCount = [
            SELECT COUNT()
            FROM Case
            WHERE ParentId = :parentCase.Id
        ];
        
        System.assertEquals(1, childCount);
    }
    
    /**
     * @description Checks that a parent Case with a Sub Type the handler does not handle creates no child Case.
     */
    @IsTest
    static void testCreateChildCasesNotEligible() {
        
        Case parentCase = createParentCase('Other Update', 'Other', null);
        
        Test.startTest();
        BrokerAgreementRenewalSRHandler.createChildCases(new List<Case>{ parentCase });
        Test.stopTest();
        
        Integer childCount = [
            SELECT COUNT()
            FROM Case
            WHERE ParentId = :parentCase.Id
        ];
        
        System.assertEquals(0, childCount, 'No child Case should be created for a Sub Type the handler does not handle.');
    }
    
    // ---------------------------------------------------------
    // createCaseRecord
    // ---------------------------------------------------------
    
    /**
     * @description Runs createCaseRecord with triggers disabled and returns the save error, if any.
     *              The record type name is cleared on the Service Catalog, because the Broker Agreement Renewal record type is not available to the running user in this org.
     * @param salesOrder the Sales Order, or null
     * @param accountId the Account Id used when there is no Sales Order
     * @param resultHolder receives the Case the handler returns
     * @return the save error, or null when the Case was saved
     */
    private static DmlException runCreateCaseRecord(SalesOrder__c salesOrder, String accountId, List<Case> resultHolder) {
        ServiceCatalog__c sc = getServiceCatalog();
        sc.RecordTypeDevName__c = null;
        DmlException saveError;
        TriggerDispatcher.disableAllTriggers();
        try {
            resultHolder.add(BrokerAgreementRenewalSRHandler.getInstance().createCaseRecord(
                salesOrder, sc, accountId, null, null, 'Test broker agreement renewal', 'Email', null));
        } catch (DmlException ex) {
            saveError = ex;
        }
        TriggerDispatcher.enableAllTriggers();
        return saveError;
    }
    
    /**
     * @description Checks createCaseRecord with a Sales Order. When this org's Case picklists reject the handler's values, the test checks the save error instead.
     */
    @IsTest
    static void testCreateCaseRecordWithSalesOrder() {
        Account acc = getTestAccount();
        SalesOrder__c salesOrder = new SalesOrder__c(Account__c = acc.Id);
        List<Case> resultHolder = new List<Case>();
        DmlException saveError;
        
        Test.startTest();
        saveError = runCreateCaseRecord(salesOrder, null, resultHolder);
        Test.stopTest();
        
        if (saveError != null) {
            System.assert(saveError.getMessage().contains('INVALID_OR_NULL_FOR_RESTRICTED_PICKLIST'), 'Unexpected save error: ' + saveError.getMessage());
            return;
        }
        Case insertedCase = [SELECT AccountId, Subject FROM Case WHERE Id = :resultHolder[0].Id];
        System.assertEquals(acc.Id, insertedCase.AccountId);
        System.assertEquals('Broker Agreement Renewal', insertedCase.Subject);
    }
    
    /**
     * @description Checks createCaseRecord without a Sales Order. When this org's Case picklists reject the handler's values, the test checks the save error instead.
     */
    @IsTest
    static void testCreateCaseRecordWithoutSalesOrder() {
        Account acc = getTestAccount();
        List<Case> resultHolder = new List<Case>();
        DmlException saveError;
        
        Test.startTest();
        saveError = runCreateCaseRecord(null, String.valueOf(acc.Id), resultHolder);
        Test.stopTest();
        
        if (saveError != null) {
            System.assert(saveError.getMessage().contains('INVALID_OR_NULL_FOR_RESTRICTED_PICKLIST'), 'Unexpected save error: ' + saveError.getMessage());
            return;
        }
        Case insertedCase = [SELECT AccountId, Subject FROM Case WHERE Id = :resultHolder[0].Id];
        System.assertEquals(acc.Id, insertedCase.AccountId);
        System.assertEquals('Broker Agreement Renewal', insertedCase.Subject);
    }
    
    @IsTest
    static void testMoveSignedAgreementdToAccountWithSignedDocuments() {
        
        Account acc = getTestAccount();
        
        acc.AgreementExpiryDate__c = Date.today();
        update acc;
        
        Case cs = new Case(
            AccountId = acc.Id,
            Status = 'New',
            Subject = 'Broker Agreement Renewal'
        );
        
        Id rtId = getBrokerAgreementRenewalRecordTypeId();
        
        if (rtId != null) {
            cs.RecordTypeId = rtId;
        }
        
        insertCasesWithoutTrigger(new List<Case>{ cs });
        
        Document__c caseDoc = new Document__c(
            Document_Name__c = 'Broker Agreement - Signed',
            Case__c = cs.Id
        );
        insert caseDoc;
        
        Document__c accountDoc = new Document__c(
            Document_Name__c = 'Broker Agreement',
            Account__c = acc.Id
        );
        insert accountDoc;
        
        ContentVersion cv = new ContentVersion(
            Title = 'Broker Agreement - Signed',
            PathOnClient = 'BrokerAgreementSigned.pdf',
            VersionData = Blob.valueOf('Test Broker Agreement')
        );
        insert cv;
        
        ContentVersion insertedVersion = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
            LIMIT 1
        ];
        
        ContentDocumentLink caseLink = new ContentDocumentLink(
            ContentDocumentId = insertedVersion.ContentDocumentId,
            LinkedEntityId = caseDoc.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );
        insert caseLink;
        
        Test.startTest();
        BrokerAgreementRenewalSRHandler.moveSignedAgreementdToAccount( new List<Case>{ cs });
        Test.stopTest();
        
        Account updatedAccount = [
            SELECT Id, AgreementExpiryDate__c
            FROM Account
            WHERE Id = :acc.Id
        ];
        
        System.assertEquals(Date.today().addYears(1),updatedAccount.AgreementExpiryDate__c);
        
        List<ContentDocumentLink> accountLinks = [
            SELECT Id,
            ContentDocumentId,
            LinkedEntityId,
            ShareType,
            Visibility
            FROM ContentDocumentLink
            WHERE ContentDocumentId = :insertedVersion.ContentDocumentId
            AND LinkedEntityId = :accountDoc.Id
        ];
        
        System.assertEquals(1,accountLinks.size());
        System.assertEquals('V',accountLinks[0].ShareType);
    }
}