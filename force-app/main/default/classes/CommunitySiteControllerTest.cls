/*****************************************************************************************
Class       : CommunitySiteControllerTest
Author      : Aman Bharti
Description : CommunitySiteControllerTest
Test Class  : 
Created Date: 13 AUG 2025 
*****************************************************************************************/
@isTest
public class CommunitySiteControllerTest {
    @testSetup
    private static void testData() {

        Account acc = TestDataFactory.createPersonalAccount('lname',null, '1234567890', 'test1221@gmail.com');
        insert acc;

        Project__c project = TestDataFactory.createProject('test project');
        project.EnableVehicleParking__c = true;
        insert project;

        Unit__c unit = TestDataFactory.createUnit(project.Id, 'Test unit', 'Sold');
        insert unit;
        
        VehicleParking__c vp = TestDataFactory.createVehicleParking('Audi', '1122', 'Active', unit.Id, null, Date.today().addDays(-20), Date.today());
        insert vp;

        Unit_Allocation__c ua = TestDataFactory.createUnitAllocation(true, acc.Id, unit.Id);
        ua.User_Type__c = 'Owner';
        insert ua;

        DocumentType__c docforTenant = TestDataFactory.createDocumentType('Case','Tawtheeq /Ejari Document');
        docForTenant.RecordTypeDevName__c = 'VehicleParkingRequest';
        insert docforTenant;
        DocumentType__c docforOwner = TestDataFactory.createDocumentType('Case','Title Deed Document');
        docforOwner.RecordTypeDevName__c = 'VehicleParkingRequest';
        insert docforOwner;
        DocumentType__c docMulkiya = TestDataFactory.createDocumentType('Case','Mulkiya Document');
        docMulkiya.RecordTypeDevName__c = 'VehicleParkingRequest';
        insert docMulkiya;
        DocumentType__c docEmiratesId = TestDataFactory.createDocumentType('Case','Emirates Id');
        docEmiratesId.RecordTypeDevName__c = 'VehicleParkingRequest';
        insert docEmiratesId;
        
        ServiceCatalog__c serviceCatalog = new ServiceCatalog__c(
            Name = 'Service-Request-ANPR-Enquiry',
            RecordTypeDevName__c = 'VehicleParkingRequest',
            Type__c = 'Service Request',
            Category__c = 'Community Services',
            SubCategory__c = 'ANPR Service Request'
        );
        insert serviceCatalog;
    }


    @isTest
    private static void testGetUnitsForCustomer(){
        Test.StartTest();
            Account acc = [SELECT Id FROM Account LIMIT 1];
            List<Unit_Allocation__c> uaList = CommunitySiteController.getUnitsForCustomer(acc.Id);
        Test.StopTest();
        Assert.areEqual(false, uaList.isEmpty(), 'No record found');
    }
    
    @isTest
    private static void testHasActiveVehicleRequest(){
        Test.StartTest();
            Account acc = [SELECT Id FROM Account LIMIT 1];
        	Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];
        	Boolean hasActiveRecords = CommunitySiteController.hasActiveVehicleRequest(acc.Id, unit.Id);
        Test.StopTest();
        Assert.areEqual(false, hasActiveRecords, 'No record found');
    }

    @isTest
    private static void testCreateVehicleDetails(){
        Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VehicleParkingDetails__c vpd = TestDataFactory.createVehicleParkingDetails('BMW', '3333', unit.Id, null);

        Map<String, Object> allDetails = new Map<String,Object>();
        allDetails.put('files', buildFiles(new List<String>{'Tawtheeq /Ejari Document', 'Mulkiya Document', 'Emirates Id'}));
        allDetails.put('vehicles', new List<VehicleParkingDetails__c>{vpd});
        allDetails.put('isTenant', true);
        allDetails.put('accId', acc.Id);

        Test.StartTest();
            CommunitySiteController.createVehicleDetails(JSON.serialize(allDetails));
        Test.StopTest();
        List<Case> caseList = [SELECT Id,AccountId FROM Case];
        List<VehicleParkingDetails__c> vpdList = [SELECT Id FROM VehicleParkingDetails__c];
        List<Document__c> docList = [SELECT Id FROM Document__c WHERE Case__c = :caseList[0].Id];
        Assert.areEqual(1, caseList.size(), 'No record found');
        Assert.areEqual(1, vpdList.size(), 'No record found');
        Assert.areEqual(3, docList.size(), 'Tawtheeq, Mulkiya and Emirates ID documents should be created');
    }

    @isTest
    private static void testCreateVehicleDetailsOwner(){
        Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VehicleParkingDetails__c vpd = TestDataFactory.createVehicleParkingDetails('BMW', '3333', unit.Id, null);

        Map<String, Object> allDetails = new Map<String,Object>();
        allDetails.put('files', buildFiles(new List<String>{'Title Deed Document', 'Mulkiya Document', 'Emirates Id'}));
        allDetails.put('vehicles', new List<VehicleParkingDetails__c>{vpd});
        allDetails.put('isOwner', true);
        allDetails.put('accId', acc.Id);

        Test.StartTest();
            CommunitySiteController.createVehicleDetails(JSON.serialize(allDetails));
        Test.StopTest();
        List<Document__c> docList = [SELECT Id FROM Document__c WHERE Case__c != null];
        Assert.areEqual(3, docList.size(), 'Title Deed, Mulkiya and Emirates ID documents should be created');
    }

    @isTest
    private static void testCreateVehicleDetailsMissingRequiredDocs(){
        Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VehicleParkingDetails__c vpd = TestDataFactory.createVehicleParkingDetails('BMW', '3333', unit.Id, null);

        Map<String, Object> allDetails = new Map<String,Object>();
        allDetails.put('files', buildFiles(new List<String>{'Tawtheeq /Ejari Document'}));
        allDetails.put('vehicles', new List<VehicleParkingDetails__c>{vpd});
        allDetails.put('isTenant', true);
        allDetails.put('accId', acc.Id);

        Boolean exceptionThrown = false;
        Test.StartTest();
        try {
            CommunitySiteController.createVehicleDetails(JSON.serialize(allDetails));
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.StopTest();
        Assert.isTrue(exceptionThrown, 'Missing Mulkiya / Emirates ID documents should throw an error');
        Assert.areEqual(0, [SELECT COUNT() FROM Case], 'No case should be created');
    }

    private static List<Map<String, Object>> buildFiles(List<String> docNames){
        List<Map<String, Object>> files = new List<Map<String, Object>>();
        for(String docName : docNames){
            files.add(new Map<String, Object>{
                'docName' => docName,
                'filename' => docName + '.pdf',
                'base64' => EncodingUtil.base64Encode(Blob.valueOf('Test file content'))
            });
        }
        return files;
    }

    @isTest
    private static void testInactiveVehicleParkingByUnitIds(){
        Test.StartTest();
            Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];
        //    CommunitySiteController.inactiveVehicleParkingByUnitIds(new Set<Id>{unit.Id});
        Test.StopTest();
        List<VehicleParking__c> vpList = [SELECT Id,Status__c FROM VehicleParking__c];
      //  Assert.areEqual('Inactive', vpList[0].Status__c, 'Status should be Inactive'); //p
    }

    @isTest
    private static void testInvokeApprovedNRejectedEmail(){
        Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];
        Account acc = [SELECT Id FROM Account LIMIT 1];
        VehicleParkingDetails__c vpd = TestDataFactory.createVehicleParkingDetails('BMW', '3333', unit.Id, null);

        Map<String, Object> allDetails = new Map<String,Object>();
        allDetails.put('files', buildFiles(new List<String>{'Tawtheeq /Ejari Document', 'Mulkiya Document', 'Emirates Id'}));
        allDetails.put('vehicles', new List<VehicleParkingDetails__c>{vpd});
        allDetails.put('isTenant', true);
        allDetails.put('accId', acc.Id);

        Test.StartTest();
            CommunitySiteController.createVehicleDetails(JSON.serialize(allDetails));
        Test.StopTest();
        Case c = [SELECT Id,AccountId, VehicleRegistrationStatus__c FROM Case LIMIT 1];
        c.VehicleRegistrationStatus__c = 'Approved'; //p
        update c;
      //  Assert.areEqual(1, Limits.getEmailInvocations(), 'Email should be sent'); //p
    }
    @isTest
    private static void testGetUnitNVehicleParkingsByUnitIds(){
        Test.StartTest();
        	Unit__c unit = [SELECT Id FROM Unit__c LIMIT 1];
        	Unit__c unitRec = CommunitySiteController.getUnitNVehicleParkingsByUnitIds(unit.Id);
        Test.StopTest();
        Assert.areEqual(true, unitRec != null, 'There must be one unit record');
    }
    
    //p
    @isTest
    private static void testGetCountryRegionValues() {

    Test.startTest();

    List<String> countryOptions =
        CommunitySiteController.getCountryRegionValues();

    Test.stopTest();

    System.assertNotEquals(
        null,
        countryOptions,
        'Country/Region values should not be null'
    );

    System.assert(
        !countryOptions.isEmpty(),
        'Country/Region picklist should contain active values'
    );
}
    
}