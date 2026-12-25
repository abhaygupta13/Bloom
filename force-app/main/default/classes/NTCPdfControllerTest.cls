@isTest
public class NTCPdfControllerTest {
    
    private static Id personRecordTypeId;

    @testSetup
    static void setupTestData() {
        
         personRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'PersonAccount' LIMIT 1].Id;
          
        Account acc = new Account(LastName = 'Test Person', RecordTypeId = personRecordTypeId, PersonEmail = 'test@test.com', PersonMobilePhone = '00971111111111');

        

        Contact con = new Contact(
            LastName = 'Test Contact',
            AccountId = acc.Id,
            Phone = '123456789',
            MobilePhone__c = '987654321',
            Email = 'test@example.com',
            Designation__c = 'Manager',
            PrimaryContact__c = true
        );
        insert con;

        Project__c project = new Project__c(
            Name = 'Test Project'
        );
        insert project;

        Unit__c unit = new Unit__c(
            Name = 'Test Unit',
            UnitNumber__c = 'U101',
            UnitType__c = 'Office',
            External_Saleable_Area__c = 200
        );
        insert unit;

        LeasingOrder__c leasingOrder = new LeasingOrder__c(
            Account__c = acc.Id,
            Project__c = project.Id,
            Unit__c = unit.Id,
            LeasingStartDate__c = Date.newInstance(2024, 1, 1),
            LeasingEndDate__c = Date.newInstance(2025, 12, 31),
            CurrentCondition__c = 'Shell and Core',
            Category__c = 'Apparel & Accessories',
            SubCategory__c = 'Women’s Wear',
            PermittedUse__c = 'Office',
            FitOutdays__c = 30,
            UnitHandOverDate__c = Date.newInstance(2024, 1, 1)
        );
        insert leasingOrder;

        LeasingOrdersOtherCharges__c charge =
            new LeasingOrdersOtherCharges__c(
                LeasingOrder__c = leasingOrder.Id,
                Type__c = 'Fitout Deposit',
                ChargeAmount__c = 5000
            );
        insert charge;
    }

    @isTest
    static void testPreliminaryPdf() {

        LeasingOrder__c lo = [
            SELECT Id
            FROM LeasingOrder__c
            LIMIT 1
        ];

        Test.setCurrentPage(Page.PreliminaryNTCPDF);
        ApexPages.currentPage().getParameters().put('id', lo.Id);
        ApexPages.currentPage().getParameters().put('type', 'PRE');

        Test.startTest();
        NTCPdfController controller = new NTCPdfController();
        Test.stopTest();

        controller.getLeaseAgreementSymbol();
        controller.getPendingSignatureSymbol();
        controller.getPrimaryContactName();
        controller.getPrimaryPhone();
        controller.getPrimaryMobile();
        controller.getPrimaryEmail();
        controller.getPrimaryDesignation();
        controller.getAddress();
        controller.getUnitCondition();
        controller.getLateOpeningFee();
        controller.getLevel();
    }

    @isTest
    static void testFinalPdf() {

        LeasingOrder__c lo = [
            SELECT Id
            FROM LeasingOrder__c
            LIMIT 1
        ];

        Test.setCurrentPage(Page.FinalNTCPDF);
        ApexPages.currentPage().getParameters().put('id', lo.Id);
        ApexPages.currentPage().getParameters().put('type', 'FINAL');

        NTCPdfController controller = new NTCPdfController();

        controller.getLeaseAgreementSymbol();
        controller.getPendingSignatureSymbol();
    }

    @isTest
    static void testWithoutPrimaryContactAndFitoutDeposit() {

        Account acc = new Account(
            Name = 'Account Without Contact'
        );
        insert acc;

        LeasingOrder__c existingLO = [
            SELECT Project__c, Unit__c
            FROM LeasingOrder__c
            LIMIT 1
        ];

        LeasingOrder__c lo = new LeasingOrder__c(
            Account__c = acc.Id,
            Project__c = existingLO.Project__c,
            Unit__c = existingLO.Unit__c,
            LeasingStartDate__c = Date.newInstance(2025, 1, 1),
            LeasingEndDate__c = Date.newInstance(2025, 12, 31),
            CurrentCondition__c = null
        );
        insert lo;

        Test.setCurrentPage(Page.PreliminaryNTCPDF);
        ApexPages.currentPage().getParameters().put('id', lo.Id);
        ApexPages.currentPage().getParameters().put('type', 'PRE');

        NTCPdfController controller = new NTCPdfController();

        controller.getPrimaryContactName();
        controller.getPrimaryPhone();
        controller.getPrimaryMobile();
        controller.getPrimaryEmail();
        controller.getPrimaryDesignation();
        controller.getAddress();
        controller.getUnitCondition();
    }

    @isTest
    static void testCalculateLeaseTerm() {

        NTCPdfController.calculateLeaseTerm(
            Date.newInstance(2024, 1, 1),
            Date.newInstance(2025, 12, 31)
        );

        NTCPdfController.calculateLeaseTerm(
            Date.newInstance(2024, 1, 1),
            Date.newInstance(2025, 2, 28)
        );

        NTCPdfController.calculateLeaseTerm(
            Date.newInstance(2024, 1, 1),
            Date.newInstance(2024, 1, 31)
        );

        NTCPdfController.calculateLeaseTerm(
            Date.newInstance(2024, 1, 1),
            Date.newInstance(2024, 1, 1)
        );

        NTCPdfController.calculateLeaseTerm(null, Date.today());

        NTCPdfController.calculateLeaseTerm(Date.today(), null);
    }
}