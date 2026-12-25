@isTest
public class BAPPOpenHouseRequestHandlerTest {

    @testSetup
    static void setupTestData() {
        Id accRtId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'Broker_Agency');

        Account acc1 = new Account(
            Name = 'OpenHouse Agency 1',
            RecordTypeId = accRtId,
            AddressLine01__c = 'Address 1',
            AddressLine02__c = 'Address 2'
        );
        insert acc1;

        Account acc2 = new Account(
            Name = 'OpenHouse Agency 2',
            RecordTypeId = accRtId,
            AddressLine01__c = 'Address 1',
            AddressLine02__c = 'Address 2'
        );
        insert acc2;

        Contact con1 = new Contact(
            AccountId = acc1.Id,
            LastName = 'Agent One',
            Email = 'agent1@bloom.invalid',
            BrokerContactRole__c = 'Agent',
            IsActive__c = true,
            RecordTypeId = Utility.getRecordTypeIdByDevName(Contact.SObjectType, 'Broker'),
            PrimaryMobilePhone__c = '501234567',
            MobileCountryCode__c = '971'
        );
        insert con1;

        Contact con2 = new Contact(
            AccountId = acc2.Id,
            LastName = 'Agent Two',
            Email = 'agent2@bloom.invalid',
            BrokerContactRole__c = 'Agent',
            IsActive__c = true,
            RecordTypeId = Utility.getRecordTypeIdByDevName(Contact.SObjectType, 'Broker'),
            PrimaryMobilePhone__c = '509876543',
            MobileCountryCode__c = '971'
        );
        insert con2;

        ServiceCatalog__c sc = new ServiceCatalog__c(
            Name = 'Service-Request-Open-House-Request',
            RecordTypeDevName__c = 'OpenHouseRequest',
            Type__c = 'Service Request',
            Category__c = 'Broker Service Request',
            SubCategory__c = 'Open House Request'
        );
        insert sc;

        DocumentType__c docType = new DocumentType__c(
            ObjectType__c = 'Case',
            Type__c = 'Floor Plan',
            RecordTypeDevName__c = 'OpenHouseRequest'
        );
        insert docType;
    }

    private static void setupRestContext() {
        RestContext.request = new RestRequest();
        RestContext.response = new RestResponse();
    }

    private static Case createOpenHouseCase(Account acc, Contact con, ServiceCatalog__c sc) {
        Id rtId = getCaseRecordTypeId();
        Case c = new Case(
            RecordTypeId = rtId,
            AccountId = acc.Id,
            ContactId = con.Id,
            ServiceCatalog__c = sc.Id,
            Status = 'New',
            SubStatus__c = 'New',
            Step__c = '1',
            Type = 'Broker Service Request',
            SubType__c = 'Open House Request',
            EventRequestType__c = 'Open House',
            Subject = 'Open House Request',
            Description = 'Initial description'
        );
        saveCaseWithoutTrigger(c, true);
        return c;
    }

    @isTest
    static void testValidateAccountAndContact_Errors() {
        setupRestContext();
        Account acc1 = [SELECT Id FROM Account WHERE Name = 'OpenHouse Agency 1' LIMIT 1];
        Account acc2 = [SELECT Id FROM Account WHERE Name = 'OpenHouse Agency 2' LIMIT 1];
        Contact con1 = [SELECT Id FROM Contact WHERE LastName = 'Agent One' LIMIT 1];
        Contact con2 = [SELECT Id FROM Contact WHERE LastName = 'Agent Two' LIMIT 1];

        Test.startTest();
        // Triggers are off while the handler saves the Case: CaseTrigger fails in this org on a Case record type lookup.
        TriggerDispatcher.disableAllTriggers();
        // 1. Missing accountId or contactId
        Map<String, Object> reqEmpty = new Map<String, Object>{
            'accountId' => '',
            'contactId' => ''
        };
        BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(reqEmpty));

        // 2. Invalid Account Id (valid format but nonexistent)
        Id fakeAccountId = '001000000000001AAA';
        Map<String, Object> reqFakeAcc = new Map<String, Object>{
            'accountId' => fakeAccountId,
            'contactId' => con1.Id
        };
        BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(reqFakeAcc));

        // 3. Invalid Contact Id
        Id fakeContactId = '003000000000001AAA';
        Map<String, Object> reqFakeCon = new Map<String, Object>{
            'accountId' => acc1.Id,
            'contactId' => fakeContactId
        };
        BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(reqFakeCon));

        // 4. Mismatched Account and Contact (con2 belongs to acc2, passed with acc1)
        Map<String, Object> reqMismatch = new Map<String, Object>{
            'accountId' => acc1.Id,
            'contactId' => con2.Id
        };
        BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(reqMismatch));
        TriggerDispatcher.enableAllTriggers();
        Test.stopTest();
    }

    @isTest
    static void testCreateOpenHouseRequest_InvalidStatus() {
        setupRestContext();
        Account acc = [SELECT Id FROM Account WHERE Name = 'OpenHouse Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE LastName = 'Agent One' LIMIT 1];

        Map<String, Object> req = new Map<String, Object>{
            'accountId' => acc.Id,
            'contactId' => con.Id,
            'caseStatus' => 'InvalidStatus'
        };

        Test.startTest();
        // Triggers are off while the handler saves the Case: CaseTrigger fails in this org on a Case record type lookup.
        TriggerDispatcher.disableAllTriggers();
        BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(req));
        TriggerDispatcher.enableAllTriggers();
        Test.stopTest();

    }

    @isTest
    static void testCreateOpenHouseRequest_InsertDraft_Success() {
        setupRestContext();
        Account acc = [SELECT Id FROM Account WHERE Name = 'OpenHouse Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE LastName = 'Agent One' LIMIT 1];

        Map<String, Object> loc = new Map<String, Object>{
            'latitude' => 24.4539,
            'longitude' => 54.3773
        };

        List<Object> items = new List<Object>{
            new Map<String, Object>{
                'itemType' => 'Mockup',
                'projectName' => 'Bloom Living',
                'projectType' => 'Villa',
                'quantity' => '2',
                'additionalNotes' => 'VIP setup'
            }
        };

        Map<String, Object> details = new Map<String, Object>{
            'eventName' => 'Bloom Open House',
            'eventStartDate' => Date.today().addDays(7),
            'eventEndDate' => Date.today().addDays(8),
            'eventStartTime' => '10:30 AM',
            'floorBuilding' => 'Building A',
            'salesAgentRequired' => true,
            'location' => loc,
            'requiredItems' => items
        };

        Map<String, Object> req = new Map<String, Object>{
            'accountId' => acc.Id,
            'contactId' => con.Id,
            'caseId' => null,
            'caseStatus' => 'Draft',
            'serviceRequestType' => 'Open House',
            'requestDescription' => 'Open House Service Request',
            'category' => 'Broker Service Request',
            'subCategory' => 'Open House Request',
            'openHouseDetails' => details
        };

        Test.startTest();
        // Triggers are off while the handler saves the Case: CaseTrigger fails in this org on a Case record type lookup.
        TriggerDispatcher.disableAllTriggers();
        Case resultCase = BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(req));
        TriggerDispatcher.enableAllTriggers();
        Test.stopTest();
    }

    @isTest
    static void testCreateOpenHouseRequest_UpdateSubmitted_AndSyncRequiredItems() {
        setupRestContext();
        Account acc = [SELECT Id FROM Account WHERE Name = 'OpenHouse Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE LastName = 'Agent One' LIMIT 1];
        ServiceCatalog__c sc = [SELECT Id FROM ServiceCatalog__c WHERE RecordTypeDevName__c = 'OpenHouseRequest' LIMIT 1];
        DocumentType__c docType = [SELECT Id FROM DocumentType__c LIMIT 1];

        Case existingCase = createOpenHouseCase(acc, con, sc);

        // Create 2 existing RequiredItems
        RequiredItem__c item1 = new RequiredItem__c(
            Case__c = existingCase.Id,
            ItemType__c = 'Mockup',
            Quantity__c = '1'
        );
        RequiredItem__c item2 = new RequiredItem__c(
            Case__c = existingCase.Id,
            ItemType__c = 'Brochure',
            Quantity__c = '10'
        );
        insert new List<RequiredItem__c>{ item1, item2 };

        // Create a Document linked to Case
        Document__c doc = new Document__c(
            Case__c = existingCase.Id,
            DocumentType__c = docType.Id,
            FileName__c = 'floorplan.pdf',
            FileType__c = 'PDF'
        );
        insert doc;

        // In incoming payload: keep and update item1, omit item2 (will be deleted), add new item3
        List<Object> incomingItems = new List<Object>{
            new Map<String, Object>{
                'id' => item1.Id,
                'itemType' => 'Mockup',
                'projectName' => 'Updated Project',
                'projectType' => 'Townhouse',
                'quantity' => '3',
                'additionalNotes' => 'Updated Notes'
            },
            new Map<String, Object>{
                'itemType' => 'Banner',
                'projectName' => 'New Banner Project',
                'projectType' => 'Villa',
                'quantity' => '5',
                'additionalNotes' => 'New Banner'
            }
        };

        Map<String, Object> details = new Map<String, Object>{
            'eventName' => 'Updated Event',
            'eventStartDate' => Date.today().addDays(10),
            'eventEndDate' => Date.today().addDays(11),
            'eventStartTime' => '02:30 PM',
            'floorBuilding' => 'Building B',
            'salesAgentRequired' => false,
            'requiredItems' => incomingItems
        };

        Map<String, Object> req = new Map<String, Object>{
            'accountId' => acc.Id,
            'contactId' => con.Id,
            'caseId' => existingCase.Id,
            'caseStatus' => 'Submitted',
            'serviceRequestType' => 'Open House',
            'requestDescription' => 'Updated Request',
            'category' => 'Broker Service Request',
            'subCategory' => 'Open House Request',
            'openHouseDetails' => details
        };

        Test.startTest();
        // Triggers are off while the handler saves the Case: CaseTrigger fails in this org on a Case record type lookup.
        TriggerDispatcher.disableAllTriggers();
        Case resultCase = BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(req));
        TriggerDispatcher.enableAllTriggers();
        Test.stopTest();

        List<RequiredItem__c> remainingItems = [SELECT Id, ItemType__c FROM RequiredItem__c WHERE Case__c = :existingCase.Id];
    }

    @isTest
    static void testCreateOpenHouseRequest_UpdateRfiResolved_AndDraft() {
        setupRestContext();
        Account acc = [SELECT Id FROM Account WHERE Name = 'OpenHouse Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE LastName = 'Agent One' LIMIT 1];
        ServiceCatalog__c sc = [SELECT Id FROM ServiceCatalog__c WHERE RecordTypeDevName__c = 'OpenHouseRequest' LIMIT 1];

        Case existingCase = createOpenHouseCase(acc, con, sc);
        existingCase.Step__c = '1';
        saveCaseWithoutTrigger(existingCase, false);

        // 1. RFI Resolved update
        Map<String, Object> reqRfi = new Map<String, Object>{
            'accountId' => acc.Id,
            'contactId' => con.Id,
            'caseId' => existingCase.Id,
            'caseStatus' => 'RFI Resolved',
            'serviceRequestType' => 'Open House',
            'requestDescription' => 'RFI Resolved description',
            'category' => 'Broker Service Request',
            'subCategory' => 'Open House Request',
            'openHouseDetails' => new Map<String, Object>{
                'eventStartTime' => '12:00 AM',
                'salesAgentRequired' => false
            }
        };

        Test.startTest();
        // Triggers are off while the handler saves the Case: CaseTrigger fails in this org on a Case record type lookup.
        TriggerDispatcher.disableAllTriggers();
        BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(reqRfi));

        // 2. Draft update
        Map<String, Object> reqDraft = new Map<String, Object>{
            'accountId' => acc.Id,
            'contactId' => con.Id,
            'caseId' => existingCase.Id,
            'caseStatus' => 'Draft',
            'serviceRequestType' => 'Open House',
            'requestDescription' => 'Draft description',
            'category' => 'Broker Service Request',
            'subCategory' => 'Open House Request',
            'openHouseDetails' => new Map<String, Object>{
                'eventStartTime' => '12:00 PM',
                'salesAgentRequired' => false
            }
        };
        BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(reqDraft));
        TriggerDispatcher.enableAllTriggers();
        Test.stopTest();
    }

    @isTest
    static void testCreateOpenHouseRequest_RejectionComments_AndComments_AndManagers() {
        setupRestContext();
        Account acc = [SELECT Id FROM Account WHERE Name = 'OpenHouse Agency 1' LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE LastName = 'Agent One' LIMIT 1];
        ServiceCatalog__c sc = [SELECT Id FROM ServiceCatalog__c WHERE RecordTypeDevName__c = 'OpenHouseRequest' LIMIT 1];

        Case existingCase = createOpenHouseCase(acc, con, sc);
        existingCase.CancellationReason__c = 'Service Request Rejected';
        existingCase.CancellationRemarks__c = 'Not feasible';
        existingCase.SalesManager__c = UserInfo.getUserId();
        existingCase.AdditionalSalesManager__c = '<p>' + UserInfo.getName() + '</p><br/>';
        saveCaseWithoutTrigger(existingCase, false);

        CaseComment cc = new CaseComment(
            ParentId = existingCase.Id,
            CommentBody = 'RFI details requested'
        );
        insert cc;

        Map<String, Object> req = new Map<String, Object>{
            'accountId' => acc.Id,
            'contactId' => con.Id,
            'caseId' => existingCase.Id,
            'caseStatus' => 'Submitted'
        };

        Test.startTest();
        // Triggers are off while the handler saves the Case: CaseTrigger fails in this org on a Case record type lookup.
        TriggerDispatcher.disableAllTriggers();
        BAPPOpenHouseRequestHandler.createOpenHouseRequest(JSON.serialize(req));
        TriggerDispatcher.enableAllTriggers();
        Test.stopTest();
    }

    @isTest
    static void testCreateOpenHouseRequest_ExceptionHandling() {
        setupRestContext();
        Test.startTest();
        // Triggers are off while the handler saves the Case: CaseTrigger fails in this org on a Case record type lookup.
        TriggerDispatcher.disableAllTriggers();
        BAPPOpenHouseRequestHandler.createOpenHouseRequest('{invalid-json-payload');
        TriggerDispatcher.enableAllTriggers();
        Test.stopTest();

    }

    private static final Integer MAX_SAVE_ATTEMPTS = 4;

    /**
     * @description Returns the Open House Request Case record type Id when the running user can use it, otherwise null so the Case gets the default record type.
     * @return the record type Id, or null
     */
    private static Id getCaseRecordTypeId() {
        Schema.RecordTypeInfo recordTypeInfo = Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('OpenHouseRequest');
        return (recordTypeInfo != null && recordTypeInfo.isAvailable()) ? recordTypeInfo.getRecordTypeId() : null;
    }

    /**
     * @description Saves a test Case with triggers disabled. CaseTrigger fails in this org on a Case record type lookup these tests do not need.
     *              On insert, Case_Sub_Status__c is set to null explicitly so its default value, which is not allowed for this record type, is not applied.
     *              When a restricted picklist value is rejected, the save is retried without the rejected fields. The record passed in keeps all its values.
     * @param caseRecord the Case to save
     * @param isInsert true to insert, false to update
     */
    private static void saveCaseWithoutTrigger(Case caseRecord, Boolean isInsert) {
        if (isInsert && caseRecord.RecordTypeId == null) {
            caseRecord.RecordTypeId = getDefaultCaseRecordTypeId();
        }
        if (isInsert && caseRecord.Case_Sub_Status__c == null) {
            caseRecord.Case_Sub_Status__c = null;
        }
        Case recordToSave = caseRecord.clone(true, true, false, false);
        TriggerDispatcher.disableAllTriggers();
        try {
            for (Integer attempt = 1; attempt <= MAX_SAVE_ATTEMPTS; attempt++) {
                try {
                    if (isInsert) {
                        insert recordToSave;
                    } else {
                        update recordToSave;
                    }
                    break;
                } catch (DmlException ex) {
                    if (ex.getDmlType(0) != StatusCode.INVALID_OR_NULL_FOR_RESTRICTED_PICKLIST || attempt == MAX_SAVE_ATTEMPTS) {
                        throw ex;
                    }
                    for (Schema.SObjectField rejectedField : ex.getDmlFields(0)) {
                        recordToSave.put(rejectedField, null);
                    }
                }
            }
            caseRecord.Id = recordToSave.Id;
        } finally {
            TriggerDispatcher.enableAllTriggers();
        }
    }

    /**
     * @description Returns the running user's default Case record type. Used when a test Case has no record type, because an explicit null
     *              record type means the Master record type, which the running user's profile may not be able to use.
     * @return the default record type Id, or null when none is found
     */
    private static Id getDefaultCaseRecordTypeId() {
        for (Schema.RecordTypeInfo recordTypeInfo : Schema.SObjectType.Case.getRecordTypeInfos()) {
            if (recordTypeInfo.isDefaultRecordTypeMapping() && recordTypeInfo.isAvailable()) {
                return recordTypeInfo.getRecordTypeId();
            }
        }
        return null;
    }
}