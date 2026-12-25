@isTest
private class SalesOfferControllerTest {

    private static final Integer BULK_UNIT_COUNT = 20;
    private static final Integer SINGLE_EMAIL_INVOCATION = 1;
    private static final Integer NO_EMAIL_INVOCATION = 0;
    private static final Integer CUSTOMER_NAME_VARIATION_COUNT = 3;
    private static final String PROJECT_NAME = 'Test Project';
    private static final String BUILDING_NAME = 'Test Building';
    private static final String BUILDING_CODE = 'BL-CAS';
    private static final String UNIT_MODEL = '1BHK';
    private static final String UNIT_MODEL_ALL = 'All';
    private static final String CUSTOMER_TYPE = 'CORPORATE';
    private static final String DIRECT_TYPE = 'Direct';
    private static final String PRICE_TYPE = 'Standard Price';
    private static final String CUSTOMER_FIRST_NAME = 'Test';
    private static final String CUSTOMER_LAST_NAME = 'Customer';
    private static final String CUSTOMER_EMAIL = 'test.customer@example.com';
    private static final String REMARKS = 'Test remarks';

    private static final String UNIT_NAME_PREFIX = 'Test Unit ';
    private static final String UNIT_STATUS_AVAILABLE = 'Available';
    private static final String UNIT_TYPE = 'Townhouse';
    private static final String PROPERTY_USAGE = 'Residential';
    private static final String UNIT_VIEW = 'Beach Side';
    private static final String FLOOR_NUMBER = '01';
    private static final String NUMBER_OF_BEDROOMS = '3';
    private static final Decimal SELLING_PRICE = 700000;

    private static final String PAYMENT_PLAN_NAME = 'Test Payment Plan';
    private static final String PAYMENT_PLAN_DESCRIPTION = 'Test payment plan description';
    private static final String PAYMENT_PLAN_INACTIVE = 'No';
    private static final Decimal PAYMENT_PLAN_PREMIUM = 20;
    private static final Decimal PAYMENT_PLAN_DISCOUNT = 2;
    private static final Decimal MAXIMUM_NUMBER_OF_UNITS = 999;
    private static final Decimal MINIMUM_NUMBER_OF_UNITS = 0;
    private static final Decimal INSTALLMENT_NUMBER = 1;
    private static final Decimal FULL_PERCENTAGE = 100;
    private static final String INSTALLMENT_DESCRIPTION = 'Test installment description';
    private static final String INSTALLMENT_CONDITION_TYPE = 'P012';

    private static final String OFFER_NAME = 'Test Offer';
    private static final Integer OFFER_VALIDITY_DAYS = 2;
    private static final String OFFER_TYPE_REBATE = 'Rebate';
    private static final String OFFER_TYPE_ADDITIONAL_DISCOUNT = 'Additional Discount';
    private static final Decimal OFFER_LOWER_BOUND = 60;
    private static final Decimal OFFER_UPPER_BOUND = 90;
    private static final Decimal OFFER_VALUE = 3;
    private static final String OFFER_ON_PM_FEE = 'PM Fee';
    private static final String OFFER_ON_SELLING_PRICE = 'Selling Price';
    private static final String BUDGET_TASK_SERVICE_CHARGES = 'Service Charges';
    private static final String BUDGET_TASK_DISCOUNT = 'Discount';

    /**
    * @description Creates the common test data used by all test methods.
    */
    @testSetup
    private static void setupTestData() {
        Project__c testProject = new Project__c(Name = PROJECT_NAME);
        insert testProject;

        BuildingSection__c testBuilding = new BuildingSection__c(
            Name = BUILDING_NAME,
            BuildingSectionCode__c = BUILDING_CODE,
            Project__c = testProject.Id
        );
        insert testBuilding;

        insert buildUnits(testProject.Id, testBuilding.Id);
        createActivePaymentPlan(testProject.Id);
        createOfferWithLines(testProject.Id);
    }

    /**
    * @description Verifies projects and buildings are returned for a valid project in the running user context.
    */
    @isTest
    private static void getProjectsAndBuildingsTest() {
        Project__c testProject = getTestProject();
        User runningUser = new User(Id = UserInfo.getUserId());
        List<Project__c> projects;
        List<BuildingSection__c> buildings;

        Test.startTest();
        System.runAs(runningUser) {
            projects = SalesOfferController.getProjects();
            buildings = SalesOfferController.getBuildingsByProjectId(testProject.Id);
        }
        Test.stopTest();

        Assert.isNotNull(projects, 'Projects list should not be null.');
        Assert.isNotNull(buildings, 'Buildings list should not be null.');
    }

    /**
    * @description Verifies unit models are returned both with and without a building filter.
    */
    @isTest
    private static void getUnitModelsTest() {
        Project__c testProject = getTestProject();
        BuildingSection__c testBuilding = getTestBuilding();
        List<String> unitModelsByProject;
        List<String> unitModelsByBuilding;

        Test.startTest();
        unitModelsByProject = SalesOfferController.getUnitModelsByProjectIdAndBuildingId(testProject.Id, null);
        unitModelsByBuilding = SalesOfferController.getUnitModelsByProjectIdAndBuildingId(testProject.Id, testBuilding.Id);
        Test.stopTest();

        Assert.isNotNull(unitModelsByProject, 'Unit models by project should not be null.');
        Assert.isNotNull(unitModelsByBuilding, 'Unit models by project and building should not be null.');
    }

    /**
    * @description Verifies units are returned for both the All filter and a specific unit model.
    */
    @isTest
    private static void getUnitsTest() {
        Project__c testProject = getTestProject();
        BuildingSection__c testBuilding = getTestBuilding();
        List<Unit__c> allUnits;
        List<Unit__c> unitsByModel;

        Test.startTest();
        allUnits = SalesOfferController.getUnits(testProject.Id, testBuilding.Id, UNIT_MODEL_ALL, DIRECT_TYPE);
        unitsByModel = SalesOfferController.getUnits(testProject.Id, testBuilding.Id, UNIT_MODEL, DIRECT_TYPE);
        Test.stopTest();

        Assert.isNotNull(allUnits, 'Units for the All filter should not be null.');
        Assert.isNotNull(unitsByModel, 'Units for a specific unit model should not be null.');
    }

    /**
    * @description Verifies payment plans and offers are returned for a valid project and customer type.
    */
    @isTest
    private static void getPaymentPlansAndOfferTypesTest() {
        Project__c testProject = getTestProject();
        List<PaymentPlan__c> paymentPlans;
        List<OffersPromotions__c> offers;

        Test.startTest();
        paymentPlans = SalesOfferController.getPaymentPlans(testProject.Id, CUSTOMER_TYPE);
        offers = SalesOfferController.getOfferTypes(testProject.Id, CUSTOMER_TYPE, DIRECT_TYPE);
        Test.stopTest();

        Assert.isNotNull(paymentPlans, 'Payment plans list should not be null.');
        Assert.isNotNull(offers, 'Offers list should not be null.');
    }

    /**
    * @description Verifies the selection methods return no records when no project is supplied.
    */
    @isTest
    private static void getSelectionDataWithInvalidProjectTest() {
        List<Unit__c> units;
        List<PaymentPlan__c> paymentPlans;
        List<OffersPromotions__c> offers;

        Test.startTest();
        units = SalesOfferController.getUnits(null, null, UNIT_MODEL_ALL, DIRECT_TYPE);
        paymentPlans = SalesOfferController.getPaymentPlans(null, CUSTOMER_TYPE);
        offers = SalesOfferController.getOfferTypes(null, CUSTOMER_TYPE, DIRECT_TYPE);
        Test.stopTest();

        Assert.isTrue(units.isEmpty(), 'No units should be returned without a project.');
        Assert.isTrue(paymentPlans.isEmpty(), 'No payment plans should be returned without a project.');
        Assert.isTrue(offers.isEmpty(), 'No offers should be returned without a project.');
    }

    /**
    * @description Verifies a sales offer is generated in bulk for 20 units with payment plans,
    * PDF documents and a single email invocation.
    */
    /*@isTest
    private static void generateSalesOfferBulkTest() {
        Project__c testProject = getTestProject();
        SalesOfferController.SelectedUnitWrapper selectedUnit = buildSelectedUnitWrapper(getTestUnits(), getTestPaymentPlan().Id, getTestOffer().Id);
        SalesOffer__c insertedSalesOffer;
        Integer emailInvocationCount;

        Test.startTest();
        insertedSalesOffer = SalesOfferController.generateSalesOffer(testProject.Id, selectedUnit, CUSTOMER_FIRST_NAME, CUSTOMER_LAST_NAME, CUSTOMER_EMAIL, REMARKS, CUSTOMER_TYPE);
        emailInvocationCount = Limits.getEmailInvocations();
        Test.stopTest();

        Map<Id, SalesOfferUnit__c> salesOfferUnitMap = new Map<Id, SalesOfferUnit__c>([SELECT Id FROM SalesOfferUnit__c WHERE SalesOffer__c = :insertedSalesOffer.Id]);
        List<SalesOfferPaymentPlan__c> salesOfferPaymentPlans = [SELECT Id FROM SalesOfferPaymentPlan__c WHERE SalesOfferUnit__c IN :salesOfferUnitMap.keySet()];
        List<ContentDocumentLink> documentLinks = [SELECT Id FROM ContentDocumentLink WHERE LinkedEntityId IN :salesOfferUnitMap.keySet()];

        Assert.isNotNull(insertedSalesOffer.Id, 'Sales offer should be inserted.');
        Assert.areEqual(BULK_UNIT_COUNT, salesOfferUnitMap.size(), 'One sales offer unit should be created per selected unit.');
        Assert.areEqual(BULK_UNIT_COUNT, salesOfferPaymentPlans.size(), 'One sales offer payment plan should be created per selected unit.');
        Assert.areEqual(BULK_UNIT_COUNT, documentLinks.size(), 'One PDF document should be linked per sales offer unit.');
        Assert.areEqual(SINGLE_EMAIL_INVOCATION, emailInvocationCount, 'All offer emails should be sent in a single invocation.');
    }*/

    /**
    * @description Verifies sales offers are generated without customer email and with partial
    * or missing customer names.
    */
    @isTest
    private static void generateSalesOfferWithoutCustomerDetailsTest() {
        Project__c testProject = getTestProject();
        List<Unit__c> testUnits = getTestUnits();
        SalesOfferController.SelectedUnitWrapper selectedUnit = buildSelectedUnitWrapper(new List<Unit__c>{ testUnits[0] }, getTestPaymentPlan().Id, getTestOffer().Id);

        Test.startTest();
        SalesOfferController.generateSalesOffer(testProject.Id, JSON.serialize(selectedUnit), CUSTOMER_FIRST_NAME, null, null, REMARKS, CUSTOMER_TYPE);
        SalesOfferController.generateSalesOffer(testProject.Id, JSON.serialize(selectedUnit), null, CUSTOMER_LAST_NAME, null, REMARKS, CUSTOMER_TYPE);
        SalesOfferController.generateSalesOffer(testProject.Id, JSON.serialize(selectedUnit), null, null, null, REMARKS, CUSTOMER_TYPE);
        Test.stopTest();

        List<SalesOffer__c> salesOffers = [SELECT Id FROM SalesOffer__c WHERE CustomerEmail__c = null];
        Assert.areEqual(CUSTOMER_NAME_VARIATION_COUNT, salesOffers.size(), 'A sales offer should be created for each customer name variation.');
    }

    /**
    * @description Verifies an exception is thrown and all changes are rolled back when no unit details are passed.
    */
    @isTest
    private static void generateSalesOfferWithInvalidDataTest() {
        Project__c testProject = getTestProject();
        Boolean isError = false;

        Test.startTest();
        try {
            SalesOfferController.generateSalesOffer(testProject.Id, null, CUSTOMER_FIRST_NAME, CUSTOMER_LAST_NAME, CUSTOMER_EMAIL, REMARKS, CUSTOMER_TYPE);
        } catch (AuraHandledException ex) {
            isError = true;
        }
        Test.stopTest();

        List<SalesOffer__c> salesOffers = [SELECT Id FROM SalesOffer__c];
        Assert.isTrue(isError, 'An AuraHandledException should be thrown for missing unit details.');
        Assert.isTrue(salesOffers.isEmpty(), 'The inserted sales offer should be rolled back.');
    }

    /**
    * @description Verifies no email is sent when the sales offer units have no documents to share.
    */
    @isTest
    private static void shareSalesOffersWithoutDocumentsTest() {
        Unit__c testUnit = getTestUnits()[0];
        SalesOffer__c salesOffer = new SalesOffer__c(
            CustomerFirstName__c = CUSTOMER_FIRST_NAME,
            CustomerLastName__c = CUSTOMER_LAST_NAME,
            CustomerEmail__c = CUSTOMER_EMAIL,
            Remarks__c = REMARKS,
            CustomerType__c = CUSTOMER_TYPE
        );
        insert salesOffer;
        SalesOfferUnit__c salesOfferUnit = new SalesOfferUnit__c(
            SalesOffer__c = salesOffer.Id,
            Unit__c = testUnit.Id,
            PriceType__c = PRICE_TYPE
        );
        insert salesOfferUnit;
        Integer emailInvocationCount;

        Test.startTest();
        SalesOfferController.shareSalesOffers(new Set<Id>{ salesOfferUnit.Id });
        emailInvocationCount = Limits.getEmailInvocations();
        SalesOfferController.getOfferPdfBase64(testUnit.Id, null, '', 'Standard Price', 'First Last');
        Test.stopTest();

        Assert.areEqual(NO_EMAIL_INVOCATION, emailInvocationCount, 'No email should be sent when there are no documents.');
    }

    /**
    * @description Builds available units in bulk for the test project and building.
    * @param projectId the Id of the parent project
    * @param buildingId the Id of the parent building section
    * @return the unit records to insert
    */
    private static List<Unit__c> buildUnits(Id projectId, Id buildingId) {
        List<Unit__c> unitList = new List<Unit__c>();
        for (Integer index = 0; index < BULK_UNIT_COUNT; index++) {
            unitList.add(new Unit__c(
                Name = UNIT_NAME_PREFIX + index,
                Status__c = UNIT_STATUS_AVAILABLE,
                UnitType__c = UNIT_TYPE,
                BuildingSectionName__c = buildingId,
                Project__c = projectId,
                PropertyUsage__c = PROPERTY_USAGE,
                UnitView__c = UNIT_VIEW,
                FloorNumber__c = FLOOR_NUMBER,
                NumberOfBedrooms__c = NUMBER_OF_BEDROOMS,
                UnitModel__c = UNIT_MODEL,
                SellingPrice__c = SELLING_PRICE
            ));
        }
        return unitList;
    }

    /**
    * @description Creates a payment plan with a 100% installment and then activates it.
    * @param projectId the Id of the parent project
    */
    private static void createActivePaymentPlan(Id projectId) {
        PaymentPlan__c paymentPlan = new PaymentPlan__c(
            Name = PAYMENT_PLAN_NAME,
            Description__c = PAYMENT_PLAN_DESCRIPTION,
            IsActive__c = PAYMENT_PLAN_INACTIVE,
            StandardFlag__c = Constants.YES,
            Premium__c = PAYMENT_PLAN_PREMIUM,
            CustomerSubType__c = CUSTOMER_TYPE,
            Project__c = projectId,
            PaymentPlanDiscount__c = PAYMENT_PLAN_DISCOUNT,
            Maximum_No_Of_Units__c = MAXIMUM_NUMBER_OF_UNITS,
            Minimum_No_Of_Units__c = MINIMUM_NUMBER_OF_UNITS
        );
        insert paymentPlan;

        insert new PaymentInstallments__c(
            InstallmentNumber__c = INSTALLMENT_NUMBER,
            InstallmentPercentage__c = FULL_PERCENTAGE,
            BrokerPayoutPercentage__c = FULL_PERCENTAGE,
            PaymentPlan__c = paymentPlan.Id,
            Description__c = INSTALLMENT_DESCRIPTION,
            Condition_Type__c = INSTALLMENT_CONDITION_TYPE
        );

        paymentPlan.IsActive__c = Constants.YES;
        update paymentPlan;
    }

    /**
    * @description Creates an active offer with a rebate line and an additional discount line.
    * @param projectId the Id of the parent project
    */
    private static void createOfferWithLines(Id projectId) {
        OffersPromotions__c offerRecord = new OffersPromotions__c(
            Name = OFFER_NAME,
            OfferName__c = OFFER_NAME,
            Project__c = projectId,
            StartDate__c = System.today(),
            EndDate__c = System.today().addDays(OFFER_VALIDITY_DAYS),
            BrokerPortalFlag__c = false,
            Customer_Sub_Type__c = CUSTOMER_TYPE,
            Direct_Indirect__c = DIRECT_TYPE
        );
        insert offerRecord;

        insert new List<OfferLines__c>{
            new OfferLines__c(
                OfferName__c = offerRecord.Id,
                OfferType__c = OFFER_TYPE_REBATE,
                LowerBound__c = OFFER_LOWER_BOUND,
                UpperBound__c = OFFER_UPPER_BOUND,
                OfferValue__c = OFFER_VALUE,
                OfferOn__c = OFFER_ON_PM_FEE,
                BudgetTaskName__c = BUDGET_TASK_SERVICE_CHARGES
            ),
            new OfferLines__c(
                OfferName__c = offerRecord.Id,
                OfferType__c = OFFER_TYPE_ADDITIONAL_DISCOUNT,
                OfferValue__c = OFFER_VALUE,
                OfferOn__c = OFFER_ON_SELLING_PRICE,
                BudgetTaskName__c = BUDGET_TASK_DISCOUNT,
                DiscountType__c = OFFER_TYPE_ADDITIONAL_DISCOUNT
            )
        };
    }

    /**
    * @description Builds the selected unit wrapper with a payment plan, offer and price type per unit.
    * @param units the units selected for the offer
    * @param paymentPlanId the payment plan to apply to each unit
    * @param offerId the offer to apply to each unit
    * @return the populated selected unit wrapper
    */
    private static SalesOfferController.SelectedUnitWrapper buildSelectedUnitWrapper(List<Unit__c> units, Id paymentPlanId, Id offerId) {
        SalesOfferController.SelectedUnitWrapper selectedUnit = new SalesOfferController.SelectedUnitWrapper();
        selectedUnit.unitIds = new List<Id>();
        selectedUnit.unitIdVspaymentPlanIdsMap = new Map<Id, List<Id>>();
        selectedUnit.unitIdVsOfferTypeIdMap = new Map<Id, Id>();
        selectedUnit.unitIdVsPriceTypeMap = new Map<Id, String>();
        for (Unit__c unitRecord : units) {
            selectedUnit.unitIds.add(unitRecord.Id);
            selectedUnit.unitIdVspaymentPlanIdsMap.put(unitRecord.Id, new List<Id>{ paymentPlanId });
            selectedUnit.unitIdVsOfferTypeIdMap.put(unitRecord.Id, offerId);
            selectedUnit.unitIdVsPriceTypeMap.put(unitRecord.Id, PRICE_TYPE);
        }
        return selectedUnit;
    }

    /**
    * @description Returns the project created in test setup.
    * @return the test project record
    */
    private static Project__c getTestProject() {
        return [SELECT Id FROM Project__c WHERE Name = :PROJECT_NAME LIMIT 1];
    }

    /**
    * @description Returns the building section created in test setup.
    * @return the test building section record
    */
    private static BuildingSection__c getTestBuilding() {
        return [SELECT Id FROM BuildingSection__c WHERE Name = :BUILDING_NAME LIMIT 1];
    }

    /**
    * @description Returns the units created in test setup.
    * @return the test unit records
    */
    private static List<Unit__c> getTestUnits() {
        return [SELECT Id FROM Unit__c WHERE UnitModel__c = :UNIT_MODEL];
    }

    /**
    * @description Returns the payment plan created in test setup.
    * @return the test payment plan record
    */
    private static PaymentPlan__c getTestPaymentPlan() {
        return [SELECT Id FROM PaymentPlan__c WHERE CustomerSubType__c = :CUSTOMER_TYPE LIMIT 1];
    }

    /**
    * @description Returns the offer created in test setup.
    * @return the test offer record
    */
    private static OffersPromotions__c getTestOffer() {
        return [SELECT Id FROM OffersPromotions__c WHERE Customer_Sub_Type__c = :CUSTOMER_TYPE LIMIT 1];
    }
}