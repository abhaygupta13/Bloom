/**
* @File Name : LLPDCRemittanceController.cls
* @Description : Controller for capturing and managing Landlord PDCs / Cheques for 3rd Party deals
* @Author : Bloom Properties
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Oct 5, 2026 | Rushikesh  | Initial Version for 3rd Party Landlord PDC Remittance
**/
public with sharing class LLPDCRemittanceController {

    public class InitDataWrapper {
        @AuraEnabled public Id orderId { get; set; }
        @AuraEnabled public String orderName { get; set; }
        @AuraEnabled public Boolean isThirdParty { get; set; }
        @AuraEnabled public String collectionMethod { get; set; }
        @AuraEnabled public Boolean isTaggingEnabled { get; set; }
        @AuraEnabled public String currencyCode { get; set; }
        @AuraEnabled public List<PaymentPlanSchedule__c> paymentSchedules { get; set; }
        @AuraEnabled public List<LLPDCRemittance__c> remittances { get; set; }
    }

    /**
     * @Description Fetches initial data for LL PDC Remittance manager LWC
     * Reuses existing LeasingOrderService and LeasingPaymentScheduleService singleton methods
     */
    @AuraEnabled
    public static InitDataWrapper getInitData(Id leasingOrderId) {
        try {
            if (leasingOrderId == null) {
                throw new AuraHandledException('Leasing Order Id is required.');
            }

            LeasingOrderService loService = LeasingOrderService.getInstance();
            LeasingOrder__c order = loService.getLeasingOrderById(leasingOrderId);
            if (order == null) {
                throw new AuraHandledException('Leasing Order record not found.');
            }

            InitDataWrapper wrapper = new InitDataWrapper();
            wrapper.orderId = order.Id;
            wrapper.orderName = order.Name;
            wrapper.isThirdParty = order.Unit__r != null && order.Unit__r.IsThirdParty__c == true;
            wrapper.collectionMethod = order.CollectionMethod__c;
            wrapper.isTaggingEnabled = wrapper.isThirdParty && order.CollectionMethod__c == 'Submitted to Landlord';
            wrapper.currencyCode = String.isNotBlank(order.CurrencyIsoCode) ? order.CurrencyIsoCode : 'AED';

            // Reusing existing LeasingPaymentScheduleService singleton method
            LeasingPaymentScheduleService ppsService = LeasingPaymentScheduleService.getInstance();
            wrapper.paymentSchedules = ppsService.getPaymentSchedulesByLeasingOrderId(leasingOrderId);

            // Fetch existing remittances
            wrapper.remittances = [
                SELECT Id, Name, ChequeNumber__c, ChequeDate__c, BankName__c, Amount__c, Status__c, Remarks__c,
                       PaymentPlanSchedule__c, PaymentPlanSchedule__r.Name, PaymentPlanSchedule__r.DueDate__c, PaymentPlanSchedule__r.Amount__c
                FROM LLPDCRemittance__c
                WHERE LeasingOrder__c = :leasingOrderId
                ORDER BY ChequeDate__c ASC, CreatedDate ASC
            ];

            return wrapper;
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    /**
     * @Description Saves or updates an LL PDC Remittance record
     */
    @AuraEnabled
    public static LLPDCRemittance__c saveRemittance(LLPDCRemittance__c remittance) {
        try {
            if (remittance == null) {
                throw new AuraHandledException('Remittance record is required.');
            }
            if (remittance.LeasingOrder__c == null) {
                throw new AuraHandledException('Leasing Order reference is required.');
            }
            if (String.isBlank(remittance.ChequeNumber__c)) {
                throw new AuraHandledException('Cheque Number is required.');
            }
            if (remittance.ChequeDate__c == null) {
                throw new AuraHandledException('Cheque Date is required.');
            }
            if (remittance.Amount__c == null || remittance.Amount__c <= 0) {
                throw new AuraHandledException('A valid Cheque Amount is required.');
            }

            // Business rule: Tagging to Payment Plan Schedule is only allowed for 3rd Party & Submitted to Landlord
            if (remittance.PaymentPlanSchedule__c != null) {
                LeasingOrderService loService = LeasingOrderService.getInstance();
                LeasingOrder__c order = loService.getLeasingOrderById(remittance.LeasingOrder__c);
                Boolean isEligible = (order.Unit__r != null && order.Unit__r.IsThirdParty__c == true && order.CollectionMethod__c == 'Submitted to Landlord');
                if (!isEligible) {
                    throw new AuraHandledException('Tagging Payment Plan Schedule is only allowed for 3rd Party units with Collection Method \'Submitted to Landlord\'.');
                }
            }

            if (String.isBlank(remittance.Status__c)) {
                remittance.Status__c = 'Cheque collected by Bloom';
            }

            upsert remittance;
            return remittance;
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    /**
     * @Description Saves or updates a batch of LL PDC Remittance records from the grid
     */
    @AuraEnabled
    public static List<LLPDCRemittance__c> saveRemittancesBatch(List<LLPDCRemittance__c> remittances, Id leasingOrderId) {
        try {
            if (leasingOrderId == null) {
                throw new AuraHandledException('Leasing Order Id is required.');
            }
            if (remittances == null || remittances.isEmpty()) {
                throw new AuraHandledException('No remittance records provided to save.');
            }

            LeasingOrderService loService = LeasingOrderService.getInstance();
            LeasingOrder__c order = loService.getLeasingOrderById(leasingOrderId);
            Boolean isEligible = (order != null && order.Unit__r != null && order.Unit__r.IsThirdParty__c == true && order.CollectionMethod__c == 'Submitted to Landlord');
            if (!isEligible) {
                throw new AuraHandledException('LL PDC Remittance is only allowed for 3rd Party units with Collection Method \'Submitted to Landlord\'.');
            }

            List<LLPDCRemittance__c> toUpsert = new List<LLPDCRemittance__c>();
            for (LLPDCRemittance__c rem : remittances) {
                if (String.isBlank(rem.ChequeNumber__c)) {
                    throw new AuraHandledException('Cheque Number is required.');
                }
                if (rem.ChequeDate__c == null) {
                    throw new AuraHandledException('Cheque Date is required for Cheque #: ' + rem.ChequeNumber__c);
                }
                if (rem.Amount__c == null || rem.Amount__c <= 0) {
                    throw new AuraHandledException('A valid Cheque Amount is required for Cheque #: ' + rem.ChequeNumber__c);
                }

                rem.LeasingOrder__c = leasingOrderId;
                if (String.isBlank(rem.Status__c)) {
                    rem.Status__c = 'Cheque collected by Bloom';
                }
                toUpsert.add(rem);
            }

            upsert toUpsert;
            return toUpsert;
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    /**
     * @Description Deletes an LL PDC Remittance record
     */
    @AuraEnabled
    public static void deleteRemittance(Id remittanceId) {
        try {
            if (remittanceId == null) {
                throw new AuraHandledException('Remittance Id is required.');
            }
            LLPDCRemittance__c toDelete = new LLPDCRemittance__c(Id = remittanceId);
            delete toDelete;
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }
    /**
     * @Description Fetches Landlord details for DocuSign modal
     */
    @AuraEnabled
    public static Map<String, String> getLandlordDetails(Id leasingOrderId) {
        try {
            if (leasingOrderId == null) {
                throw new AuraHandledException('Leasing Order Id is required.');
            }
            LeasingOrderService loService = LeasingOrderService.getInstance();
            LeasingOrder__c lo = loService.getLeasingOrderById(leasingOrderId);
            Map<String, String> result = new Map<String, String>();
            result.put('landlordName', lo?.Unit__r?.LandlordName__c != null ? lo.Unit__r.LandlordName__c : '');
            result.put('landlordEmail', '');

            if (lo != null && lo.Unit__r != null && String.isNotBlank(lo.Unit__r.LandlordSAPBPNumber__c)) {
                List<Account> accounts = [
                    SELECT Id, Name, PersonEmail, (SELECT Id, Email FROM Contacts WHERE Email != null LIMIT 1)
                    FROM Account
                    WHERE SAP_BP_No__c = :lo.Unit__r.LandlordSAPBPNumber__c
                    LIMIT 1
                ];
                if (!accounts.isEmpty()) {
                    String email = accounts[0].PersonEmail;
                    if (String.isBlank(email) && !accounts[0].Contacts.isEmpty()) {
                        email = accounts[0].Contacts[0].Email;
                    }
                    if (String.isNotBlank(email)) {
                        result.put('landlordEmail', email);
                    }
                }
            }
            return result;
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    /**
     * @Description Generates PDF and sends DocuSign envelope to Landlord for Cheque Handover Acknowledgement
     */
    @AuraEnabled
    public static String sendHandoverAckDocuSign(Id leasingOrderId, String recipientEmail, String recipientName) {
        try {
            if (leasingOrderId == null) {
                throw new AuraHandledException('Leasing Order Id is required.');
            }
            if (String.isBlank(recipientEmail)) {
                throw new AuraHandledException('Landlord email is required for DocuSign.');
            }

            LeasingOrderService loService = LeasingOrderService.getInstance();
            LeasingOrder__c lo = loService.getLeasingOrderById(leasingOrderId);
            if (lo == null) {
                throw new AuraHandledException('Leasing Order not found.');
            }

            String signerName = String.isNotBlank(recipientName) ? recipientName : 
                (String.isNotBlank(lo.Unit__r?.LandlordName__c) ? lo.Unit__r.LandlordName__c : 'Landlord');

            PageReference pdfPage = Page.LLChequeHandoverAck;
            pdfPage.getParameters().put('id', leasingOrderId);
            Blob pdfBlob;
            if (!Test.isRunningTest()) {
                pdfBlob = pdfPage.getContentAsPDF();
            } else {
                pdfBlob = Blob.valueOf('Test Cheque Handover Acknowledgement PDF');
            }

            ContentVersion cv = new ContentVersion();
            cv.Title = 'Rental Cheque Handover Acknowledgement - ' + lo.Name;
            cv.PathOnClient = 'Rental_Cheque_Handover_Acknowledgement_' + lo.Name + '.pdf';
            cv.VersionData = pdfBlob;
            cv.IsMajorVersion = true;
            insert cv;

            Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;

            ContentDocumentLink cdlOrder = new ContentDocumentLink(
                ContentDocumentId = conDocId,
                LinkedEntityId = leasingOrderId,
                ShareType = 'V',
                Visibility = 'AllUsers'
            );
            insert cdlOrder;

            // Update status of all remittances for this Leasing Order to 'Submitted to Landlord'
            List<LLPDCRemittance__c> remittances = [
                SELECT Id, Status__c FROM LLPDCRemittance__c WHERE LeasingOrder__c = :leasingOrderId
            ];
            for (LLPDCRemittance__c rem : remittances) {
                rem.Status__c = 'Submitted to Landlord';
            }
            if (!remittances.isEmpty()) {
                update remittances;
            }

            // Call async future method to perform DocuSign callout without uncommitted work conflict
            sendEnvelopeAsync(leasingOrderId, cv.Id, recipientEmail, recipientName);
            return 'SUCCESS';
        } catch (Exception ex) {
            throw new AuraHandledException(ex.getMessage());
        }
    }

    /**
     * @Description Sends DocuSign envelope asynchronously in callout context
     * Includes both the Acknowledgement letter and the uploaded scanned cheque copy (page 2)
     */
    @future(callout=true)
    public static void sendEnvelopeAsync(Id leasingOrderId, Id contentVersionId, String recipientEmail, String recipientName) {
        try {
            LeasingOrderService loService = LeasingOrderService.getInstance();
            LeasingOrder__c lo = loService.getLeasingOrderById(leasingOrderId);
            if (lo == null) {
                return;
            }

            String signerName = String.isNotBlank(recipientName) ? recipientName : 
                (String.isNotBlank(lo.Unit__r?.LandlordName__c) ? lo.Unit__r.LandlordName__c : 'Landlord');

            ContentVersion queriedCv = [
                SELECT Id, Title, FileType, FileExtension, ContentDocumentId 
                FROM ContentVersion 
                WHERE Id = :contentVersionId 
                LIMIT 1
            ];

            dfsle.Envelope myEnvelope = dfsle.EnvelopeService.getEmptyEnvelope(
                new dfsle.Entity(leasingOrderId)
            );

            dfsle.Document ackDocument = dfsle.Document.fromFile(queriedCv);
            List<dfsle.Document> envelopeDocs = new List<dfsle.Document>{ ackDocument };

            // Look for uploaded scanned cheque copy in Document__c or ContentDocumentLink
            Id scannedConDocId = null;
            List<Document__c> scanDocs = [
                SELECT Id, ContentDocumentId__c 
                FROM Document__c 
                WHERE LeasingOrder__c = :leasingOrderId 
                AND (Document_Name__c = 'Cheque Handed Over to Landlord' OR Document_Name__c = 'PDCs' OR DocumentType__r.Name IN ('DT00779', 'DT00606'))
                AND ContentDocumentId__c != null 
                AND ContentDocumentId__c != :queriedCv.ContentDocumentId
                ORDER BY LastModifiedDate DESC
            ];
            for (Document__c d : scanDocs) {
                if (d.ContentDocumentId__c != null) {
                    scannedConDocId = d.ContentDocumentId__c;
                    break;
                }
            }

            if (scannedConDocId == null) {
                List<ContentDocumentLink> links = [
                    SELECT ContentDocumentId 
                    FROM ContentDocumentLink 
                    WHERE LinkedEntityId = :leasingOrderId 
                    AND ContentDocumentId != :queriedCv.ContentDocumentId
                    AND (ContentDocument.Title LIKE '%PDC%' OR ContentDocument.Title LIKE '%Cheque%' OR ContentDocument.Title LIKE '%Check%')
                    ORDER BY SystemModstamp DESC 
                    LIMIT 1
                ];
                if (!links.isEmpty()) {
                    scannedConDocId = links[0].ContentDocumentId;
                }
            }

            if (scannedConDocId != null) {
                List<ContentVersion> scannedCvs = [
                    SELECT Id, Title, FileType, FileExtension, ContentDocumentId 
                    FROM ContentVersion 
                    WHERE ContentDocumentId = :scannedConDocId AND IsLatest = true 
                    LIMIT 1
                ];
                if (!scannedCvs.isEmpty()) {
                    envelopeDocs.add(dfsle.Document.fromFile(scannedCvs[0]));
                }
            }

            myEnvelope = myEnvelope.withDocuments(envelopeDocs);

            String emailSubject = 'Rental Cheque Handover Acknowledgement for Your Signature | ' + 
                (lo.Project__r != null ? lo.Project__r.Name : '') + ' - ' + 
                (lo.Unit__r != null ? lo.Unit__r.UnitNumber__c : '');
            myEnvelope = myEnvelope.withEmail(emailSubject, 'Dear ' + signerName + ',\n\nPlease find attached the Rental Cheque Handover Acknowledgement letter and the scanned cheque copy for your review and digital signature.\n\nRegards,\nBloom Leasing Department');

            dfsle.Tab landlordSignTab = new dfsle.SignHereTab()
                .withScale(0.8)
                .withRequired(true)
                .withAnchor(new dfsle.Tab.Anchor('Signature:', false, false, 'right', true, true, 'pixels', 20, -5));

            dfsle.Tab landlordDateTab = new dfsle.DateSignedTab()
                .withAnchor(new dfsle.Tab.Anchor('Date:', false, false, 'right', true, true, 'pixels', 20, 0));

            dfsle.Recipient landlordRecipient = dfsle.Recipient.fromSource(
                signerName,
                recipientEmail,
                null,
                'Landlord',
                null
            ).withTabs(new List<dfsle.Tab>{ landlordSignTab, landlordDateTab }).withRoutingOrder(1);

            myEnvelope = myEnvelope.withRecipients(new List<dfsle.Recipient>{ landlordRecipient });

            if (Test.isRunningTest()) {
                return;
            }

            myEnvelope = dfsle.EnvelopeService.sendEnvelope(myEnvelope, true);
        } catch (Exception ex) {
            ErrorLogHandler.logError('LLPDCRemittanceController', 'sendEnvelopeAsync', ex, '');
            System.debug('Error in sendEnvelopeAsync: ' + ex.getMessage());
        }
    }

    /**
     * @Description Handles DocuSign envelope completion to attach signed Cheque Handover Ack PDF
     */
    public static void handleDocuSignCompleted(List<dfsle__EnvelopeStatus__c> newRecords, Map<Id, dfsle__EnvelopeStatus__c> oldRecords) {
        if (newRecords == null || newRecords.isEmpty()) {
            return;
        }
        Set<Id> loIds = new Set<Id>();
        for (dfsle__EnvelopeStatus__c env : newRecords) {
            dfsle__EnvelopeStatus__c oldEnv = oldRecords != null ? oldRecords.get(env.Id) : null;
            if (env.dfsle__Status__c == 'Completed' && (oldEnv == null || oldEnv.dfsle__Status__c != 'Completed')) {
                if (String.isNotBlank(env.dfsle__SourceId__c)) {
                    try {
                        Id sourceId = (Id) env.dfsle__SourceId__c;
                        if (sourceId.getSObjectType() == LeasingOrder__c.sObjectType) {
                            loIds.add(sourceId);
                        }
                    } catch (Exception ex) {
                        // Ignore non-Id source strings safely
                    }
                }
            }
        }
        if (!loIds.isEmpty() && !System.isFuture() && !System.isBatch()) {
            syncSignedAckDocumentsAsync(loIds);
        } else if (!loIds.isEmpty()) {
            syncSignedAckDocuments(loIds);
        }
    }

    @future
    public static void syncSignedAckDocumentsAsync(Set<Id> loIds) {
        syncSignedAckDocuments(loIds);
    }

    public static void syncSignedAckDocuments(Set<Id> loIds) {
        try {
            List<DocumentType__c> signedDocTypes = [
                SELECT Id FROM DocumentType__c 
                WHERE ObjectType__c = 'LeasingOrder__c' AND (Name = 'DT00781' OR Type__c = 'Cheque Handed Over to Landlord - Signed')
                LIMIT 1
            ];
            Id signedDocTypeId = !signedDocTypes.isEmpty() ? signedDocTypes[0].Id : null;

            for (Id loId : loIds) {
                // Update status of all remittances for this Leasing Order to 'Acknowledged by Landlord'
                List<LLPDCRemittance__c> remittances = [
                    SELECT Id, Status__c FROM LLPDCRemittance__c WHERE LeasingOrder__c = :loId
                ];
                for (LLPDCRemittance__c rem : remittances) {
                    rem.Status__c = 'Acknowledged by Landlord';
                }
                if (!remittances.isEmpty()) {
                    update remittances;
                }

                List<ContentDocumentLink> links = [
                    SELECT ContentDocumentId, ContentDocument.Title 
                    FROM ContentDocumentLink 
                    WHERE LinkedEntityId = :loId 
                    AND ContentDocument.Title LIKE '%Rental Cheque Handover Acknowledgement%'
                    ORDER BY SystemModstamp DESC 
                    LIMIT 1
                ];
                if (links.isEmpty()) {
                    continue;
                }
                Id signedConDocId = links[0].ContentDocumentId;

                List<Document__c> existingSignedDocs = [
                    SELECT Id, ContentDocumentId__c 
                    FROM Document__c 
                    WHERE LeasingOrder__c = :loId AND Document_Name__c = 'Cheque Handed Over to Landlord - Signed'
                    LIMIT 1
                ];

                Document__c signedDoc;
                if (!existingSignedDocs.isEmpty()) {
                    signedDoc = existingSignedDocs[0];
                    signedDoc.ContentDocumentId__c = signedConDocId;
                    update signedDoc;
                } else {
                    LeasingOrder__c lo = [SELECT Id, Account__c FROM LeasingOrder__c WHERE Id = :loId LIMIT 1];
                    signedDoc = new Document__c(
                        LeasingOrder__c = loId,
                        Account__c = lo.Account__c,
                        DocumentType__c = signedDocTypeId,
                        Document_Name__c = 'Cheque Handed Over to Landlord - Signed',
                        ContentDocumentId__c = signedConDocId
                    );
                    insert signedDoc;
                }

                List<ContentDocumentLink> docLinks = [
                    SELECT Id FROM ContentDocumentLink 
                    WHERE ContentDocumentId = :signedConDocId AND LinkedEntityId = :signedDoc.Id 
                    LIMIT 1
                ];
                if (docLinks.isEmpty()) {
                    insert new ContentDocumentLink(
                        ContentDocumentId = signedConDocId,
                        LinkedEntityId = signedDoc.Id,
                        ShareType = 'V',
                        Visibility = 'AllUsers'
                    );
                }
            }
        } catch (Exception ex) {
            ErrorLogHandler.logError('LLPDCRemittanceController', 'syncSignedAckDocuments', ex, '');
        }
    }
}