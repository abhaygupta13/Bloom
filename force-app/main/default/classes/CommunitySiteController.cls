/*****************************************************************************************
Class       : CommunitySiteController
Author      : Aman Bharti
Description : Vehicle Parking Controller
Test Class  : CommunitySiteControllerTest
Created Date: 16 July 2025 
*****************************************************************************************/

public without sharing class CommunitySiteController {
    
    
    
    
    @AuraEnabled(cacheable=true)
    public static List<Unit_Allocation__c> getUnitsForCustomer(Id customerId){
        Set<String> userTypeSet = new Set<String>{'Owner','Tenant'};
            UnitAllocationService service = new UnitAllocationService();
        return service.fetchUnitAllocationByAccIds(userTypeSet, new Set<Id>{customerId}, true, true);
    }
    
    @AuraEnabled(cacheable=false)
    public static Boolean hasActiveVehicleRequest(Id accountId, Id unitId){
        
        CaseService caseServiceObj = CaseService.getInstance();
        List<Case> activeVehicleReqList =  caseServiceObj.getActiveVehicleParkingRequest(accountId, unitId, 'In Progress');
        return activeVehicleReqList.size() > 0 ? true : false;
    }
    
    
    //Create Case and related Vehicle Parking Details record
    @AuraEnabled
    public static void createVehicleDetails(String allDetails) {
        CaseService caseServiceObj = CaseService.getInstance();
        ContentService objContentService = ContentService.getInstance();
        VehicleParkingService objVehicleParkingService = VehicleParkingService.getInstance();
        ANPRHandler objANPRHandler = ANPRHandler.getInstance();
        Map<String, Object> data = (Map<String, Object>) JSON.deserializeUntyped(allDetails);
        List<VehicleParkingDetails__c> vehicles = (List<VehicleParkingDetails__c>) JSON.deserialize(JSON.serialize(data.get('vehicles')),List<VehicleParkingDetails__c>.class);        
        //insert case record
        Case newCase = objANPRHandler.createVehicleParkingCaseObj(data);
        Case c = caseServiceObj.insertCase(newCase);
        
        //Attach document to case record based on the tenant or owner
        String docName = objANPRHandler.fetchDocumentName(data);
        List<Document__c> docs = objANPRHandler.createDocuments(c, docName);
        Map<String, Object> file = (Map<String, Object>)data.get('files');
        if (!docs.isEmpty()) {
            
            ContentVersion cv = objContentService.CreateContentVersionObj((String)file.get('filename'), (String)file.get('filename'), EncodingUtil.base64Decode((String)file.get('base64')),'C');
            cv.FirstPublishLocationId = docs[0].Id;
            objContentService.createContentVersion(new List<ContentVersion>{cv});
        }
        
        //update case id with newely created case
        for(VehicleParkingDetails__c vehicleDetail : vehicles ){
            vehicleDetail.Case__c = c.Id;
        }
        
        //insert vehicle Parking details with case id
        objVehicleParkingService.createVehicleParkingDetailRecord(vehicles);
    }
    
    @AuraEnabled(cacheable=true)
    public static Unit__c getUnitNVehicleParkingsByUnitIds(Id unitId){
        UnitService objUnitService = new UnitService();
        return objUnitService.getUnitNVehicleParkingsByUnitIds(unitId);
    }
    
    @AuraEnabled(cacheable=true)
    public static List<String> getCountryRegionValues() {
        List<String> countryOptions = Utility.getActivePicklistValues( VehicleParkingDetails__c.SObjectType, 'CountryRegion__c' );  //call Utility class inside => 
        return countryOptions;
    }
}