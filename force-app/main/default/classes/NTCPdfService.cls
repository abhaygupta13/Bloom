public with sharing class NTCPdfService {
    
    /**
* Generates PDF and attaches it to the Document__c record.
*
* @param leasingOrderId Leasing Order Id
* @param documentName   Document__c.Document_Name__c
* @param pdfPage        Visualforce Page
* @param title          ContentVersion Title
* @param fileName       PDF File Name
*/
    public static void savePDF(
        Id leasingOrderId,
        String documentName,
        PageReference pdfPage,
        String title,
        String fileName
    ) {
        
        Document__c document;
        
        try {
            
            document = [
                SELECT Id,
                Document_Name__c
                FROM Document__c
                WHERE LeasingOrder__c = :leasingOrderId
                AND Document_Name__c = :documentName
                LIMIT 1
            ];
            
        } catch (Exception ex) {
            
            System.debug('Document not found : ' + documentName);
            return;
        }
        
        // Delete existing attachment if present
        
        List<ContentDocumentLink> existingLinks = [
            
            SELECT Id,
            ContentDocumentId
            
            FROM ContentDocumentLink
            
            WHERE LinkedEntityId = :document.Id
        ];
        
        if (!existingLinks.isEmpty()) {
            
            Set<Id> documentIds = new Set<Id>();
            
            for (ContentDocumentLink link : existingLinks) {
                documentIds.add(link.ContentDocumentId);
            }
            
            delete existingLinks;
            
            delete [
                SELECT Id
                FROM ContentDocument
                WHERE Id IN :documentIds
            ];
        }
        
        Blob pdfBlob;
        
        if (Test.isRunningTest()) {
            
            pdfBlob = Blob.valueOf(title);
            
        } else {
            
            pdfBlob = pdfPage.getContentAsPDF();
            
        }
        
        ContentVersion cv = new ContentVersion();
        
        cv.Title = title;
        
        cv.PathOnClient = fileName;
        
        cv.VersionData = pdfBlob;
        
        insert cv;
        
        cv = [
            
            SELECT ContentDocumentId
            
            FROM ContentVersion
            
            WHERE Id = :cv.Id
            
        ];
        
        ContentDocumentLink cdl = new ContentDocumentLink();
        
        cdl.LinkedEntityId = document.Id;
        
        cdl.ContentDocumentId = cv.ContentDocumentId;
        
        cdl.ShareType = 'V';
        
        cdl.Visibility = 'AllUsers';
        
        insert cdl;
    }
    
}