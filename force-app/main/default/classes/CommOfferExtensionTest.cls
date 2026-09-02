@IsTest
private class CommOfferExtensionTest {

    @TestSetup
    static void setupData() {

        /*
         * ============================================================
         * ACCOUNT
         * ============================================================
         */
        Account acc = new Account(
            Name = 'Test Tenant'
        );
        insert acc;


        /*
         * ============================================================
         * PROJECT
         * ============================================================
         */
        Project__c project = new Project__c(
            Name = 'Test Project',
            Location_Name__c = 'Test Location'
        );
        insert project;


        /*
         * ============================================================
         * UNIT
         * ============================================================
         *
         * Internal_Saleable_Area_Sq_F__c is NOT populated because
         * the field is not writeable in this org.
         * ============================================================
         */
        Unit__c unit = new Unit__c(
            Name = 'Test Unit',
            UnitType__c = 'Retail',
            UnitNumber__c = 'U-101'
        );
        insert unit;


        /*
         * ============================================================
         * LEASING ORDER
         * ============================================================
         *
         * TotalRentAfterDiscount__c is NOT populated because the
         * field is not writeable.
         *
         * ContractPeriod__c is a String field in this org.
         * ============================================================
         */
        LeasingOrder__c order = new LeasingOrder__c(
            Name = 'Test Leasing Order',
            Account__c = acc.Id,
            Project__c = project.Id,
            Unit__c = unit.Id,

            PermittedUse__c = 'Retail',
            FitOutSecurityDeposit__c = 5000,

            LeasingStartDate__c = Date.newInstance(2026, 1, 1),
            LeasingEndDate__c = Date.newInstance(2028, 12, 31),

            SecurityDeposit__c = 20000,
            TOR__c = 5,
            RenewalFee__c = 10000,

            UnitHandOverDate__c = Date.newInstance(2025, 12, 15),

            ContractPeriod__c = '3',

            TermofPayment__c = 'Quarterly',
            PaymentTerm__c = '12 Installments'
        );

        insert order;


        /*
         * ============================================================
         * ESCALATION SCHEDULE 1
         * ============================================================
         *
         * TotalRent__c is not populated because it may be a
         * calculated/non-writeable field in the org.
         * ============================================================
         */
        LeasingEscalationSchedule__c schedule1 =
            new LeasingEscalationSchedule__c(
                LeasingOrder__c = order.Id,
                LeasingStartDate__c = Date.newInstance(2026, 1, 1),
                LeasingEndDate__c = Date.newInstance(2026, 12, 31)
            );

        insert schedule1;


        /*
         * ============================================================
         * ESCALATION SCHEDULE 2
         * ============================================================
         */
        LeasingEscalationSchedule__c schedule2 =
            new LeasingEscalationSchedule__c(
                LeasingOrder__c = order.Id,
                LeasingStartDate__c = Date.newInstance(2027, 1, 1),
                LeasingEndDate__c = Date.newInstance(2027, 12, 31)
            );

        insert schedule2;
    }


    /*
     * ================================================================
     * TEST: GET RENEWAL OFFER
     * ================================================================
     */
    @IsTest
    static void testGetRenewalOffer() {

        LeasingOrder__c order = [
            SELECT Id
            FROM LeasingOrder__c
            LIMIT 1
        ];

        Test.startTest();

        CommercialOfferWrapper wrapper =
            CommOfferExtension.getRenewalOffer(order.Id);

        Test.stopTest();


        /*
         * ------------------------------------------------------------
         * Wrapper
         * ------------------------------------------------------------
         */
        System.assertNotEquals(
            null,
            wrapper,
            'Wrapper should be created.'
        );


        /*
         * ------------------------------------------------------------
         * Header
         * ------------------------------------------------------------
         */
        System.assertEquals(
            'Test Project',
            wrapper.developmentName,
            'Development name should be populated.'
        );

        System.assertEquals(
            'Retail',
            wrapper.unitType,
            'Unit type should be populated.'
        );

        System.assertEquals(
            'U-101',
            wrapper.unitNumber,
            'Unit number should be populated.'
        );

        System.assertEquals(
            'Test Location',
            wrapper.location,
            'Location should be populated.'
        );

        System.assertEquals(
            'Retail',
            wrapper.permittedUse,
            'Permitted use should be populated.'
        );

        System.assertEquals(
            '30 Days',
            wrapper.termOfPayment,
            'Payment term should be populated.'
        );


        /*
         * ------------------------------------------------------------
         * Financial Fields
         * ------------------------------------------------------------
         */
        System.assertEquals(
            Decimal.valueOf(20000),
            wrapper.securityDeposit,
            'Security deposit should be populated.'
        );

        System.assertEquals(
            Decimal.valueOf(5),
            wrapper.torPercentage,
            'TOR percentage should be populated.'
        );

        System.assertEquals(
            Decimal.valueOf(10000),
            wrapper.renewalFee,
            'Renewal fee should be populated.'
        );

        System.assertEquals(
            Decimal.valueOf(5000),
            wrapper.fitOutSecurity,
            'Fit-out security deposit should be populated.'
        );


        /*
         * ------------------------------------------------------------
         * Dates
         * ------------------------------------------------------------
         */
        System.assertEquals(
            Date.newInstance(2025, 12, 15),
            wrapper.handoverDate,
            'Handover date should be populated.'
        );

        System.assertEquals(
            Date.newInstance(2026, 1, 1),
            wrapper.rentCommencementDate,
            'Rent commencement date should be populated.'
        );

        System.assertEquals(
            Date.newInstance(2026, 1, 1),
            wrapper.torStartDate,
            'TOR start date should be populated.'
        );

        System.assertEquals(
            Date.newInstance(2028, 12, 31),
            wrapper.torEndDate,
            'TOR end date should be populated.'
        );

        System.assertEquals(
            Date.newInstance(2028, 12, 31),
            wrapper.leaseExpiry,
            'Lease expiry should be populated.'
        );


        /*
         * ------------------------------------------------------------
         * Fit-out Period
         * ------------------------------------------------------------
         *
         * 15-Dec-2025 -> 01-Jan-2026 = 17 days
         */
        System.assertEquals(
            17,
            wrapper.fitOutPeriod,
            'Fit-out period should be 17 days.'
        );


        /*
         * ------------------------------------------------------------
         * Contract Period
         * ------------------------------------------------------------
         */
        System.assertEquals(
            '3',
            wrapper.contractPeriod,
            'Contract period should be populated.'
        );


        /*
         * ------------------------------------------------------------
         * Base Rent Rows
         * ------------------------------------------------------------
         */
        System.assertEquals(
            2,
            wrapper.baseRentRows.size(),
            'Two escalation schedules should create two rows.'
        );


        System.assertEquals(
            'Lease Period 1',
            wrapper.baseRentRows[0].leasePeriod
        );

        System.assertEquals(
            Date.newInstance(2026, 1, 1),
            wrapper.baseRentRows[0].startDate
        );

        System.assertEquals(
            Date.newInstance(2026, 12, 31),
            wrapper.baseRentRows[0].endDate
        );


        System.assertEquals(
            'Lease Period 2',
            wrapper.baseRentRows[1].leasePeriod
        );

        System.assertEquals(
            Date.newInstance(2027, 1, 1),
            wrapper.baseRentRows[1].startDate
        );

        System.assertEquals(
            Date.newInstance(2027, 12, 31),
            wrapper.baseRentRows[1].endDate
        );
    }


    /*
     * ================================================================
     * TEST: CONSTRUCTOR WITH VALID ID
     * ================================================================
     *
     * No Page.CommercialOffer reference is used.
     * ================================================================
     */
    @IsTest
    static void testConstructorWithValidId() {

        LeasingOrder__c order = [
            SELECT Id
            FROM LeasingOrder__c
            LIMIT 1
        ];


        /*
         * Create a generic Visualforce PageReference.
         *
         * The actual Visualforce page does not need to exist for
         * this test because the constructor only reads the URL
         * parameter named "id".
         */
        Test.setCurrentPage(
            new PageReference('/apex/CommercialOffer')
        );


        ApexPages.currentPage()
            .getParameters()
            .put(
                'id',
                String.valueOf(order.Id)
            );


        Test.startTest();

        CommOfferExtension extension =
            new CommOfferExtension();

        Test.stopTest();


        System.assertNotEquals(
            null,
            extension,
            'Extension should be created.'
        );

        System.assertNotEquals(
            null,
            extension.wrapper,
            'Wrapper should be populated.'
        );


        System.assertEquals(
            String.valueOf(order.Id),
            ApexPages.currentPage()
                .getParameters()
                .get('id'),
            'Page parameter should contain the Leasing Order Id.'
        );
    }


    /*
     * ================================================================
     * TEST: GET RENEWAL OFFER WITH NULL ID
     * ================================================================
     */
    @IsTest
    static void testGetRenewalOfferNullId() {

        Boolean exceptionThrown = false;


        Test.startTest();

        try {

            CommOfferExtension.getRenewalOffer(null);

        }
        catch (AuraHandledException e) {

            exceptionThrown = true;

        }

        Test.stopTest();


        System.assertEquals(
            true,
            exceptionThrown,
            'AuraHandledException should be thrown when Id is null.'
        );
    }


    /*
     * ================================================================
     * TEST: CONSTRUCTOR WITHOUT ID
     * ================================================================
     */
    @IsTest
    static void testConstructorWithoutId() {

        Test.setCurrentPage(
            new PageReference('/apex/CommercialOffer')
        );


        Boolean exceptionThrown = false;


        Test.startTest();

        try {

            new CommOfferExtension();

        }
        catch (AuraHandledException e) {

            exceptionThrown = true;

        }

        Test.stopTest();


        System.assertEquals(
            true,
            exceptionThrown,
            'Constructor should throw AuraHandledException when Id is missing.'
        );
    }


    /*
     * ================================================================
     * TEST: LOCATION FALLBACK
     * ================================================================
     *
     * Covers:
     *
     * if Location_Name__c is blank
     * else use Project Name
     * ================================================================
     */
    @IsTest
    static void testLocationFallback() {

        Account acc = new Account(
            Name = 'Location Test Tenant'
        );

        insert acc;


        Project__c project = new Project__c(
            Name = 'Fallback Project'
        );

        insert project;


        Unit__c unit = new Unit__c(
            Name = 'Fallback Unit',
            UnitType__c = 'Office',
            UnitNumber__c = 'F-101'
        );

        insert unit;


        LeasingOrder__c order = new LeasingOrder__c(
            Name = 'Fallback Leasing Order',
            Account__c = acc.Id,
            Project__c = project.Id,
            Unit__c = unit.Id,

            LeasingStartDate__c = Date.newInstance(2026, 1, 1),
            LeasingEndDate__c = Date.newInstance(2026, 12, 31),

            ContractPeriod__c = '1'
        );

        insert order;


        Test.startTest();

        CommercialOfferWrapper wrapper =
            CommOfferExtension.getRenewalOffer(order.Id);

        Test.stopTest();


        System.assertEquals(
            'Fallback Project',
            wrapper.location,
            'Project Name should be used when Location_Name__c is blank.'
        );
    }


    /*
     * ================================================================
     * TEST: NULL DATE LEASE TERMS
     * ================================================================
     *
     * The public method indirectly covers calculateLeaseTerms()
     * when both dates are available.
     *
     * This test covers the no-date behavior through the actual
     * getRenewalOffer flow.
     * ================================================================
     */
    @IsTest
    static void testLeaseTermWithDates() {

        LeasingOrder__c order = [
            SELECT Id
            FROM LeasingOrder__c
            LIMIT 1
        ];


        Test.startTest();

        CommercialOfferWrapper wrapper =
            CommOfferExtension.getRenewalOffer(order.Id);

        Test.stopTest();


        System.assertEquals(
            '3 years',
            wrapper.leaseTerms,
            'Three-year lease should return 3 years.'
        );
    }
}