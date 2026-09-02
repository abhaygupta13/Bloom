public with sharing class PreliminaryNTCQueueable implements Queueable, Database.AllowsCallouts {
    
    private Set<Id> leasingOrderIds;
    
    public PreliminaryNTCQueueable(Set<Id> leasingOrderIds) {
        this.leasingOrderIds = leasingOrderIds;
    }
    
    public void execute(QueueableContext qc) {
        
        if (leasingOrderIds == null || leasingOrderIds.isEmpty()) {
            return;
        }
        
        for (Id leasingOrderId : leasingOrderIds) {
            
            PageReference pdfPage = Page.PreliminaryNTCPDF;
            
            pdfPage.getParameters().put('id', leasingOrderId);
            pdfPage.getParameters().put('type', 'PRE');
            
            NTCPdfService.savePDF(
                leasingOrderId,
                'Preliminary NTC',
                pdfPage,
                'Preliminary NTC',
                'Preliminary NTC.pdf'
            );
        }
    }
}