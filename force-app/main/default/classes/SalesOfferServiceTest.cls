@IsTest
private class SalesOfferServiceTest {

    @TestSetup
    static void setupTestData() {
        // Add any mandatory parent records here if required by your org.
    }

    private static SalesOffer__c createSalesOffer() {
        SalesOffer__c objSalesOffer = new SalesOffer__c(
            CustomerFirstName__c = 'Test',
            CustomerLastName__c = 'Customer',
            CustomerEmail__c = 'test@example.com'
        );

        // Populate Name if SalesOffer__c uses a Text name field.
        if (SalesOffer__c.Name.getDescribe().isCreateable()) {
            objSalesOffer.CustomerFirstName__c = 'Test Sales Offer';
        }

        return objSalesOffer;
    }

    @IsTest
    static void testGetInstance() {
        Test.startTest();
        SalesOfferService service1 = SalesOfferService.getInstance();
        SalesOfferService service2 = SalesOfferService.getInstance();
        Test.stopTest();

        System.assertNotEquals(null, service1);
        System.assertEquals(service1, service2);
    }

    @IsTest
    static void testInsertSalesOffer() {
        SalesOfferService service = SalesOfferService.getInstance();
        SalesOffer__c objSalesOffer = createSalesOffer();

        Test.startTest();
        SalesOffer__c insertedOffer = service.insertSalesOffer(objSalesOffer);
        Test.stopTest();

        System.assertNotEquals(null, insertedOffer.Id);
    }

    @IsTest
    static void testInsertSalesOfferNull() {
        SalesOfferService service = SalesOfferService.getInstance();

        Test.startTest();
        SalesOffer__c insertedOffer = service.insertSalesOffer(null);
        Test.stopTest();

        System.assertEquals(null, insertedOffer);
    }

    @IsTest
    static void testInsertSalesOffers() {
        SalesOfferService service = SalesOfferService.getInstance();
        List<SalesOffer__c> salesOffers = new List<SalesOffer__c>{
            createSalesOffer(),
            createSalesOffer()
        };

        salesOffers[1].CustomerEmail__c = 'test2@example.com';

        Test.startTest();
        List<SalesOffer__c> insertedOffers = service.insertSalesOffers(salesOffers);
        Test.stopTest();

        System.assertEquals(2, insertedOffers.size());
        System.assertNotEquals(null, insertedOffers[0].Id);
        System.assertNotEquals(null, insertedOffers[1].Id);
    }

    @IsTest
    static void testInsertSalesOffersEmptyAndNull() {
        SalesOfferService service = SalesOfferService.getInstance();

        Test.startTest();
        List<SalesOffer__c> emptyOffers = service.insertSalesOffers(
            new List<SalesOffer__c>()
        );
        List<SalesOffer__c> nullOffers = service.insertSalesOffers(null);
        Test.stopTest();

        System.assertEquals(0, emptyOffers.size());
        System.assertEquals(null, nullOffers);
    }

    @IsTest
    static void testGetSalesOfferByIdAndIds() {
        SalesOfferService service = SalesOfferService.getInstance();
        SalesOffer__c objSalesOffer = service.insertSalesOffer(createSalesOffer());

        Test.startTest();
        SalesOffer__c fetchedOffer = service.getSalesOfferById(objSalesOffer.Id);
        List<SalesOffer__c> fetchedOffers = service.getSalesOffersByIds(
            new Set<Id>{ objSalesOffer.Id }
        );
        Test.stopTest();

        System.assertEquals(objSalesOffer.Id, fetchedOffer.Id);
        System.assertEquals('Test', fetchedOffer.CustomerFirstName__c);
        System.assertEquals(1, fetchedOffers.size());
        System.assertEquals(objSalesOffer.Id, fetchedOffers[0].Id);
    }

    @IsTest
    static void testInsertSalesOfferPaymentPlans() {
        SalesOfferService service = SalesOfferService.getInstance();

        SalesOfferPaymentPlan__c paymentPlan = new SalesOfferPaymentPlan__c();
        // Populate required fields and lookup fields for your org.

        Test.startTest();
        List<SalesOfferPaymentPlan__c> insertedPlans =
            service.insertSalesOfferPaymentPlans(
                new List<SalesOfferPaymentPlan__c>{ paymentPlan }
            );
        Test.stopTest();

        System.assertEquals(1, insertedPlans.size());
        System.assertNotEquals(null, insertedPlans[0].Id);
    }

    @IsTest
    static void testInsertSalesOfferPaymentPlansEmptyAndNull() {
        SalesOfferService service = SalesOfferService.getInstance();

        Test.startTest();
        List<SalesOfferPaymentPlan__c> emptyPlans =
            service.insertSalesOfferPaymentPlans(
                new List<SalesOfferPaymentPlan__c>()
            );
        List<SalesOfferPaymentPlan__c> nullPlans =
            service.insertSalesOfferPaymentPlans(null);
        Test.stopTest();

        System.assertEquals(0, emptyPlans.size());
        System.assertEquals(null, nullPlans);
    }

    @IsTest
    static void testInsertSalesOfferUnits() {
        SalesOfferService service = SalesOfferService.getInstance();

        SalesOfferUnit__c salesOfferUnit = new SalesOfferUnit__c();
        // Populate required fields and lookup fields for your org.

        Test.startTest();
        List<SalesOfferUnit__c> insertedUnits =
            service.insertSalesOfferUnits(
                new List<SalesOfferUnit__c>{ salesOfferUnit }
            );
        Test.stopTest();

        System.assertEquals(1, insertedUnits.size());
        System.assertNotEquals(null, insertedUnits[0].Id);
    }

    @IsTest
    static void testInsertSalesOfferUnitsEmptyAndNull() {
        SalesOfferService service = SalesOfferService.getInstance();

        Test.startTest();
        List<SalesOfferUnit__c> emptyUnits =
            service.insertSalesOfferUnits(new List<SalesOfferUnit__c>());
        List<SalesOfferUnit__c> nullUnits =
            service.insertSalesOfferUnits(null);
        Test.stopTest();

        System.assertEquals(0, emptyUnits.size());
        System.assertEquals(null, nullUnits);
    }
}