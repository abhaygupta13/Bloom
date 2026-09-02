public class GenerateNewOfferController {

    private static final String OFFER_LETTER = 'Leasing Offer';
    private static final String HYPHEN = ' - ';
    private static final String COMMERCIAL_TYPE = 'Commercial';
    private static final String RESIDENTIAL_TYPE = 'Residential';

    @AuraEnabled
    public static Id generatePDF(Id leasingOrderId) {

        if (leasingOrderId == null) {
            throw new AuraHandledException(
                'Leasing Order Id is required.'
            );
        }

        System.debug(
            'generatePDF Leasing Order Id :- ' + leasingOrderId
        );

        /*
         * Get Leasing Order
         */
        Set<Id> leasingOrderIds = new Set<Id>{
            leasingOrderId
        };

        LeasingOrderService leasingService =
            LeasingOrderService.getInstance();

        Map<Id, LeasingOrder__c> leasingOrderMap =
            new Map<Id, LeasingOrder__c>(
                leasingService.getLeasingOrdersByIds(
                    leasingOrderIds
                )
            );

        LeasingOrder__c leasingOrder =
            leasingOrderMap.get(leasingOrderId);


        if (leasingOrder == null) {
            throw new AuraHandledException(
                'Leasing Order not found.'
            );
        }


        /*
         * Get Document__c
         *
         * This is the Document record where
         * the generated PDF will be attached.
         */
        Document__c leasingOfferDocument = [
            SELECT Id,
                   Document_Name__c,
                   LeasingOrder__c
            FROM Document__c
            WHERE LeasingOrder__c = :leasingOrderId
            AND Document_Name__c = 'Leasing Offer'
            LIMIT 1
        ];


        /*
         * New Visualforce Page
         *
         * generateNewOffer.vfp
         */
        PageReference pdfPage =
            Page.generateNewOffer;


        /*
         * Pass Leasing Order Id to VF page
         *
         * VF page can access:
         *
         * ?id=<Leasing Order Id>
         */
        pdfPage.getParameters().put(
            'id',
            String.valueOf(leasingOrderId)
        );


        System.debug(
            'generateNewOffer VF URL :- ' +
            pdfPage.getUrl()
        );


        /*
         * Generate PDF
         */
        Blob pdfBlob;

        if (!Test.isRunningTest()) {

            pdfBlob =
                pdfPage.getContent();

        } else {

            pdfBlob =
                Blob.valueOf('test');
        }


        /*
         * Create ContentVersion
         */
        ContentVersion file =
            new ContentVersion();

        /*
         * File title
         */
        String accountName =
            leasingOrder.Opportunity__r != null &&
            leasingOrder.Opportunity__r.Account != null
                ? leasingOrder.Opportunity__r.Account.Name
                : 'Leasing Offer';

        file.Title =
            accountName +
            HYPHEN +
            OFFER_LETTER;

        /*
         * File name
         */
        file.PathOnClient =
            accountName +
            '_LeasingOffer.pdf';

        /*
         * PDF data
         */
        file.VersionData =
            pdfBlob;

        /*
         * Attach file directly to Document__c
         */
        file.FirstPublishLocationId =
            leasingOfferDocument.Id;


        insert file;


        System.debug(
            'Generated ContentVersion Id :- ' +
            file.Id
        );


        return leasingOrderId;
    }
}