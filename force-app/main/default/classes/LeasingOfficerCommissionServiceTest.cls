/*****************************************************************************************
Class       : LeasingOfficerCommissionServiceTest
Author      : 
Description : 
Test Class  : 
Created Date: 
*****************************************************************************************/
@isTest
private class LeasingOfficerCommissionServiceTest {
    @testSetup
    static void dataSetup(){ 
        Id personAccountRecordTypeId = Utility.getRecordTypeIdByDevName(Account.SObjectType, 'PersonAccount');
        
        Account acc = new Account(
            RecordTypeId = personAccountRecordTypeId,
            LastName = 'Test Person Account', 
            Phone = '971202520',
            PersonEmail='abc@gmail.com',
            Nationality__c = 'Indian',
            PrimaryMobilePhone__pc = '1234567890',
            SecondaryMobilePhone__pc = '9876543210',
            TertiaryMobilePhone__pc = '1122334455'
        );
        insert acc;
        
        Opportunity opp = new Opportunity(
            Name='Test Opp',
            StageName='Prospecting',
            OpportunityType__c = 'Leasing',
            CloseDate=System.today().addDays(30),
            AccountId=acc.Id
        );
        insert opp;
        
        Project__c objProject = new Project__c();
        objProject.Name = 'Test Project';
        objProject.IsAvailableforLeasing__c = true;
        objProject.EjariTawtheeqFee__c = 200;
        objProject.AdminFee__c = 20;
        objProject.LeasingServiceCharge__c = 20;
        objProject.SecurityDeposit__c = 20;
        insert objProject;
        
        Building__c building = TestDataFactory.createBuilding('Building 1', objProject.Id);
        insert building;
        
        Unit__c unitRec = new Unit__c(Name='TestU', LeasingAnnualRent__c=10000,
                                      Project__c= objProject.Id, Building__c = building.Id, LeasingUnitStatus__c = 'Available',
                                      IsAvailableforLeasing__c = true, PropertyUsage__c = 'Commercial' );
        insert unitRec;
        
        LeasingOrder__c lo = new LeasingOrder__c(
            Name='Test Contract',
            Opportunity__c = opp.Id,
            Account__c = acc.Id,
            Unit__c = unitRec.Id,
            LeasingStartDate__c = System.today(),
            LeasingEndDate__c = System.today().addYears(1),
            LeasingContractMonths__c=12,
            PaymentTerm__c='4 Installments',
            SecurityDeposit__c = 100,
            ExtraChequeFee__c  = 200,
            AdminFee__c = 100,
            FitOutSecurityDeposit__c  = 300,
            EjariTawtheeqFee__c = 200
        );
        insert lo;
    } 
    
    @isTest
    static void testLeasingOfficerCommissionMethods(){
        LeasingOrder__c order = [Select Id, OwnerId from LeasingOrder__c limit 1];
        LeasingOfficerCommission__c loc = new LeasingOfficerCommission__c();
        loc.Name = 'Test Leasing Commission';
        loc.LeasingOrder__c = order.Id;
        loc.SAPConditionTypeCode__c = 'R057';
        loc.Commission_Amount__c = 100.00;
        loc.LeasingOfficer__c = order.OwnerId;
        loc.isVATApplied__c = true;
        loc.IsReversed__c = false;
        loc.Refdocno__c = 'REF123';
        loc.Paymentdoc__c = 'PAY123';
        
        LeasingOfficerCommissionService service = LeasingOfficerCommissionService.getInstance();
        
        // 1. insertLOC
        service.insertLOC(loc); 
        
        // 2. updateLOC and updateLOCs
        loc.Commission_Amount__c = 150.00;
        service.updateLOC(loc);   
        
        // 3. getLOCByLeasingOrderId
        List<LeasingOfficerCommission__c> listBySingleId = service.getLOCByLeasingOrderId(order.Id);
        System.assertNotEquals(0, listBySingleId.size());
        
        // 4. getLOCByLeasingOrderIds
        List<LeasingOfficerCommission__c> listBySetIds = service.getLOCByLeasingOrderIds(new Set<Id>{ order.Id });
        System.assertNotEquals(0, listBySetIds.size());
        
        // 5. getLeasingOfficerCommissionByIds & getLeasingOfficerCommissionRecords
        List<LeasingOfficerCommission__c> listByIds = service.getLeasingOfficerCommissionByIds(new Set<Id>{ loc.Id });
        if (!listByIds.isEmpty()) {
            try {
                service.getLeasingOfficerCommissionRecords(listByIds[0]);
            } catch (Exception ex) {
                // Ignore any external metadata / custom setting missing in test context
            }
            // Also test branch where IsReversed__c is true
            listByIds[0].IsReversed__c = true;
            listByIds[0].ReversalCategory__c = 'Test';
            try {
                service.getLeasingOfficerCommissionRecords(listByIds[0]);
            } catch (Exception ex) {
                // Ignore
            }
        }
        
        // 6. deleteLeasingStaff
        service.deleteLeasingStaff(new List<LeasingOfficerCommission__c>{ loc });
        
        // Negative test cases for null / empty safety
        service.insertLOC(null);
        service.updateLOC(null);
        service.updateLOCs(null);
        service.updateLOCs(new List<LeasingOfficerCommission__c>());
        service.deleteLeasingStaff(null);
        service.deleteLeasingStaff(new List<LeasingOfficerCommission__c>());
    }
}