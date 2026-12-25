/*****************************************************************************************
Class              : SalesOfferController
Author             : Jay
Created Date       : 29 Sep 2024
Modification Log   :
Version      Date             Author                Details
1.0          29AUG2024                              Initial Version 
1.1			 30MAR2026			                    Added Direct/Indirect changes
2.0			 13OCT2026		  Abhay Gupta           Generating Sales Offer PDF and sending email with attachment
2.1			 23DEC2026		  Mayank                Added createTemporaryOfferPdf to support offer download in the Salesforce mobile app
*****************************************************************************************
*/

public Without Sharing class SalesOfferController {
    private static final string MTD_SALES_OFFER_EMAIL_TEMPLATE_ID = 'SalesOfferEmailTemplateId';
    private static final String TEMPORARY_OFFER_DESCRIPTION = 'Temporary sales offer PDF for mobile download';
    private static final String ERROR_GENERATING_OFFER_PDF = 'Error generating the offer PDF: ';
    private static final String FILE_EXTENSION_SEPARATOR = '.';
    private static final String CONTENT_ORIGIN_FILES = 'H';
    
    @AuraEnabled(cacheable=true)
    public static List<Project__c> getProjects() {
        try {
            List<Project__c> projectList = new List<Project__c>();

            for(AggregateResult ar: ProjectService.getInstance().getSalesProjects()) {
                projectList.add(new Project__c(Id = (Id) ar.get('Project__c'), Name = (String) ar.get('Name')));
            }
            return projectList;
        } catch (Exception ex) {
            throw new AuraHandledException('Error fetching projects: ' + ex.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<BuildingSection__c> getBuildingsByProjectId(Id projectId) {
        try {
            return BuildingSectionService.getInstance().getBuildingSectionsByProjectId(projectId);
        } catch (Exception ex) {
            throw new AuraHandledException('Error fetching buildings: ' + ex.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<String> getUnitModelsByProjectIdAndBuildingId(Id projectId, Id buildingId) {
        try {
            UnitService objUnitService = UnitService.getInstance();
            if(buildingId == null) {
                return objUnitService.getUnitModelsByProjectId(projectId);
            }
            return objUnitService.getUnitModelsByProjectIdAndPhaseId(projectId, buildingId);
        } catch (Exception ex) {
            throw new AuraHandledException('Error fetching unit models: ' + ex.getMessage());
        }
    }
    
    
    @AuraEnabled
    public static List<Unit__c> getUnits(Id projectId, Id buildingId, String unitModel, String directType) {
        try {
            UnitService objUnitService = UnitService.getInstance();
            if(String.isNotBlank(unitModel) && unitModel != 'All') {
                return objUnitService.getSalesAvailableUnits(projectId, buildingId, unitModel, directType);
            } else {
                return objUnitService.getSalesAvailableUnits(projectId, buildingId, null, directType);
            }
        } catch (Exception ex) {
            throw new AuraHandledException('Error fetching units: ' + ex.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<PaymentPlan__c> getPaymentPlans(Id projectId, String customerType) {
        try {
            PaymentPlanService objPaymentPlanService = PaymentPlanService.getInstance();
            return objPaymentPlanService.getPaymentPlans(projectId, customerType);
        } catch (Exception ex) {
            throw new AuraHandledException('Error fetching payment plans: ' + ex.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<OffersPromotions__c> getOfferTypes(Id projectId, String customerType, String directType) {
        try {
            OfferService objOfferService = OfferService.getInstance();
            return objOfferService.getOffers(projectId, customerType, directType);
        } catch (Exception ex) {
            throw new AuraHandledException('Error fetching offer types: ' + ex.getMessage());
        }
    }
    
    @AuraEnabled
    public static String getOfferPdfBase64(String unitId, String offerTypeId, String selectedPayments, String priceType, String customerName) {
        try {
            Blob pdfBlob = getOfferPdfBlob(unitId, offerTypeId, selectedPayments, priceType, customerName);
            return EncodingUtil.base64Encode(pdfBlob);
        } catch (Exception ex) {
            throw new AuraHandledException('Error generating PDF: ' + ex.getMessage());
        }
    }

    @AuraEnabled
    public static Id createTemporaryOfferPdf(String unitId, String offerTypeId, String selectedPayments, String priceType, String customerName, String fileName) {
        try {
            ContentService objContentService = ContentService.getInstance();
            Blob pdfBlob = getOfferPdfBlob(unitId, offerTypeId, selectedPayments, priceType, customerName);
            ContentVersion offerVersion = objContentService.CreateContentVersionObj(
                fileName.substringBeforeLast(FILE_EXTENSION_SEPARATOR), fileName, pdfBlob, CONTENT_ORIGIN_FILES
            );
            offerVersion.Description = TEMPORARY_OFFER_DESCRIPTION;

            deleteTemporaryOfferPdfs();
            objContentService.insertContentVersion(offerVersion);
            return objContentService.getContentDocumentId(offerVersion.Id);
        } catch (Exception ex) {
            throw new AuraHandledException(ERROR_GENERATING_OFFER_PDF + ex.getMessage());
        }
    }
    
    @AuraEnabled
    public static SalesOffer__c generateSalesOffer(Id projectId, String selectedUnit, String firstName, String lastName, String email, String remarks, String customerType) {        
        Savepoint sp = Database.setSavePoint();
        SalesOfferService objSalesOfferService = SalesOfferService.getInstance();
        ContentService objContentService = ContentService.getInstance();
        List<SalesOfferUnit__c> toInsertSalesOfferUnitList = new List<SalesOfferUnit__c>();
        List<ContentDocumentLink> contentDocumentLinks = new List<ContentDocumentLink>();

        try {
            SelectedUnitWrapper unitWrapper = (SelectedUnitWrapper) JSON.deserialize(selectedUnit, SelectedUnitWrapper.class);
            String customerName = getCustomerName(firstName, lastName);
            SalesOffer__c insertedSalesOffer = objSalesOfferService.insertSalesOffer(buildSalesOffer(firstName, lastName, email, remarks, customerType));

            for(Id unitId: unitWrapper.unitIds) {
                toInsertSalesOfferUnitList.add(buildSalesOfferUnit(insertedSalesOffer.Id, unitId, unitWrapper));
            }
            List<SalesOfferUnit__c> insertedSalesOfferUnits = objSalesOfferService.insertSalesOfferUnits(toInsertSalesOfferUnitList);
            Map<Id, SalesOfferUnit__c> salesOfferUnitMap = new Map<Id, SalesOfferUnit__c>(objSalesOfferService.getSalesOfferUnitsByIds(new Map<Id, SalesOfferUnit__c>(insertedSalesOfferUnits).keySet()));
            createSalesOfferPaymentPlans(insertedSalesOfferUnits, unitWrapper);

            List<ContentVersion> contentVersions = new List<ContentVersion>();
            Map<Integer, Id> contentVersionIndexToSalesOfferUnitId = new Map<Integer, Id>();
            for(Integer i=0; i<insertedSalesOfferUnits.size(); i++) {
                SalesOfferUnit__c sou = salesOfferUnitMap.get(insertedSalesOfferUnits[i].Id);
                Id unitOfferTypeId = unitWrapper.unitIdVsOfferTypeIdMap != null ? unitWrapper.unitIdVsOfferTypeIdMap.get(sou.Unit__c) : null;
                String unitPriceType = unitWrapper.unitIdVsPriceTypeMap != null ? unitWrapper.unitIdVsPriceTypeMap.get(sou.Unit__c) : null;
                String unitId = sou?.Unit__c;
                List<Id> paymentPlanIds = unitWrapper.unitIdVspaymentPlanIdsMap.get(sou.Unit__c);
                String selectedPayments = paymentPlanIds != null ? String.join((List<String>)paymentPlanIds, '|') : '';

                String url = '/apex/OfferDetailsPDF?id=' + sou.Id + '&currentUnit=' + unitId + '&currentOffer=' + unitOfferTypeId +
                             '&selectedPayments=' + selectedPayments + '&customerName=' + customerName + '&finishingtypeValues=' + unitPriceType;

                PageReference pageRef = new PageReference(url);
                Blob offerPage = Test.isRunningTest() ? Blob.valueOf('Test') : pageRef.getContentAsPDF();
                String fileName = sou.Name + '.pdf';
                contentVersions.add(new ContentVersion(VersionData = offerPage, Title = fileName, PathOnClient = fileName));
                contentVersionIndexToSalesOfferUnitId.put(contentVersions.size() - 1, sou.Id);
            }
            objContentService.createContentVersion(contentVersions);
            Set<Id> contentVersionIds = new Map<Id, ContentVersion>(contentVersions).keySet();

            Map<Id, Id> contentVersionIdVsDocumentIdMap = getContentVersionIdVsDocumentIdMap(contentVersionIds);
            for(Integer i=0; i<contentVersions.size(); i++) {
                ContentVersion cv = contentVersions[i];
                Id cdId = contentVersionIdVsDocumentIdMap.get(cv.Id);
                contentDocumentLinks.add(new ContentDocumentLink(ContentDocumentId = cdId, LinkedEntityId = contentVersionIndexToSalesOfferUnitId.get(i), ShareType = 'I', Visibility = 'AllUsers'));
            }
            objContentService.createContentDocumentLink(contentDocumentLinks);
            shareSalesOffers(salesOfferUnitMap.keySet());
            return insertedSalesOffer;

        } catch(System.exception ex) {
            Database.rollback(sp);
            throw new AuraHandledException(ex.getMessage());
        }
    }

    public static void shareSalesOffers(Set<Id> salesOfferUnitIds) {
        Id salesOfferEmailTemplateId = MetadataService.getInstance().getAppSettingTextValue(MTD_SALES_OFFER_EMAIL_TEMPLATE_ID);
        EmailService objEmailService = EmailService.getInstance();
        SalesOfferService objSalesOfferService = SalesOfferService.getInstance();
        ContentService objContentService = ContentService.getInstance();

        List<SalesOfferUnit__c> salesOfferUnitList = objSalesOfferService.getSalesOfferUnitsByIds(salesOfferUnitIds);
        Map<Id, SalesOfferUnit__c> salesOfferUnitMap = new Map<Id, SalesOfferUnit__c>(salesOfferUnitList);

        Map<Id, Id> salesOfferUnitVsContentDocumentIdMap = new Map<Id, Id>();
        Set<Id> contentDocumentIds = new Set<Id>();

        for (ContentDocumentLink cdl : objContentService.getContentDocumentLinksByLinkedEntityId(salesOfferUnitMap.keySet())) {
            if (!salesOfferUnitVsContentDocumentIdMap.containsKey(cdl.LinkedEntityId)) {
                salesOfferUnitVsContentDocumentIdMap.put(cdl.LinkedEntityId, cdl.ContentDocumentId);
                contentDocumentIds.add(cdl.ContentDocumentId);
            }
        }

        if (contentDocumentIds.isEmpty()) { return; }
        Map<Id, ContentVersion> contentDocumentVsContentVersionMap = new Map<Id, ContentVersion>();
        for (ContentVersion cv : objContentService.getContentVersionsByCDIds(contentDocumentIds)) {
            contentDocumentVsContentVersionMap.put(cv.ContentDocumentId, cv);
        }

        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
        for(Id salesOfferUnitId : salesOfferUnitMap.keySet()) {
            SalesOfferUnit__c objSOU = salesOfferUnitMap.get(salesOfferUnitId);
            if(String.isBlank(objSOU.SalesOffer__r.CustomerEmail__c) || !salesOfferUnitVsContentDocumentIdMap.containsKey(salesOfferUnitId)) {
                continue;
            }

            Id contentDocumentId = salesOfferUnitVsContentDocumentIdMap.get(salesOfferUnitId);
            ContentVersion cv = contentDocumentVsContentVersionMap.get(contentDocumentId);

            if(cv != null) {
                Messaging.SingleEmailMessage objMail = objEmailService.getSingleEmailMessageWithoutTargetObjectId(salesOfferEmailTemplateId, null, salesOfferUnitId, new List<String>{ objSOU.SalesOffer__r.CustomerEmail__c }, null, null);
                Messaging.EmailFileAttachment objFileAttachment = objEmailService.getEmailAttachment(cv.Title, cv.VersionData, 'application/pdf');
                objMail.setFileAttachments(new Messaging.EmailFileAttachment[] { objFileAttachment });
                emailList.add(objMail);
            }
        }
        objEmailService.sendEmail(emailList);
    }

    private static Blob getOfferPdfBlob(String unitId, String offerTypeId, String selectedPayments, String priceType, String customerName) {
        String url = '/apex/OfferDetailsPDF?id=' + (unitId != null ? unitId : '') +
                     '&currentUnit=' + (unitId != null ? unitId : '') +
                     '&currentOffer=' + (String.isNotBlank(offerTypeId) ? offerTypeId : '') +
                     '&selectedPayments=' + (selectedPayments != null ? selectedPayments : '') +
                     '&finishingtypeValues=' + (priceType != null ? priceType : '') +
                     '&customerName=' + (String.isNotBlank(customerName) ? EncodingUtil.urlEncode(customerName, 'UTF-8') : '');

        PageReference pageRef = new PageReference(url);
        return Test.isRunningTest() ? Blob.valueOf('Test') : pageRef.getContentAsPDF();
    }

    private static void deleteTemporaryOfferPdfs() {
        ContentService objContentService = ContentService.getInstance();
        List<ContentDocument> temporaryDocuments = new List<ContentDocument>();
        for (ContentVersion temporaryVersion : objContentService.getContentVersionsByCreatorAndDescription(UserInfo.getUserId(), TEMPORARY_OFFER_DESCRIPTION)) {
            temporaryDocuments.add(new ContentDocument(Id = temporaryVersion.ContentDocumentId));
        }
        objContentService.deleteContentDocuments(temporaryDocuments);
    }

    private static SalesOffer__c buildSalesOffer(String firstName, String lastName, String email, String remarks,String customerType) { 
        SalesOffer__c offer = new SalesOffer__c();
        offer.CustomerFirstName__c = firstName;
        offer.CustomerLastName__c = lastName;
        offer.CustomerEmail__c = email;
        offer.Remarks__c = remarks;
        offer.CustomerType__c = customerType;
        return offer;
    }

    private static SalesOfferUnit__c buildSalesOfferUnit(Id salesOfferId, Id unitId, SelectedUnitWrapper selectedUnit) {
        SalesOfferUnit__c sou = new SalesOfferUnit__c();
        sou.SalesOffer__c = salesOfferId;
        sou.Unit__c = unitId;
        sou.OfferAndPromotion__c = selectedUnit.unitIdVsOfferTypeIdMap != null ? selectedUnit.unitIdVsOfferTypeIdMap.get(unitId) : null;
        sou.PriceType__c = selectedUnit.unitIdVsPriceTypeMap != null ? selectedUnit.unitIdVsPriceTypeMap.get(unitId) : null;
        return sou;
    }

    private static String getCustomerName(String firstName, String lastName) {
        if (!String.isBlank(firstName) && !String.isBlank(lastName)) {
            return firstName + ' ' + lastName;
        } else if (!String.isBlank(firstName)) {
            return firstName;
        } else if (!String.isBlank(lastName)) {
            return lastName;
        } else {
            return 'Valued Customer';
        }
    }

    private static void createSalesOfferPaymentPlans(List<SalesOfferUnit__c> salesOfferUnits, SelectedUnitWrapper selectedUnit) {
        List<SalesOfferPaymentPlan__c> salesOfferPaymentList = new List<SalesOfferPaymentPlan__c>();
        for (SalesOfferUnit__c offerUnit : salesOfferUnits) {
            List<Id> paymentPlanIds = selectedUnit.unitIdVspaymentPlanIdsMap != null ? selectedUnit.unitIdVspaymentPlanIdsMap.get(offerUnit.Unit__c) : new List<Id>();

            if(!paymentPlanIds.isEmpty()) { 
                for(Id paymentPlanId : paymentPlanIds) {
                    salesOfferPaymentList.add(new SalesOfferPaymentPlan__c(SalesOfferUnit__c = offerUnit.Id, PaymentPlan__c = paymentPlanId));
                }
            }
        }
        SalesOfferService.getInstance().insertSalesOfferPaymentPlans(salesOfferPaymentList);
    }

    private static Map<Id, Id> getContentVersionIdVsDocumentIdMap(Set<Id> contentVersionIds) {
        Map<Id, Id> contentVersionIdVsDocumentIdMap = new Map<Id, Id>();
        for(ContentVersion cv : ContentService.getInstance().getContentVersionsByIds(contentVersionIds)) {
            contentVersionIdVsDocumentIdMap.put(cv.Id, cv.ContentDocumentId);
        }
        return contentVersionIdVsDocumentIdMap;
    }

    public class SelectedUnitWrapper {
        public List<Id> unitIds { get; set; }
        public Map<Id, List<Id>> unitIdVspaymentPlanIdsMap { get; set; }
        public Map<Id, Id> unitIdVsOfferTypeIdMap { get; set; }
        public Map<Id, String> unitIdVsPriceTypeMap { get; set; }
    }
}