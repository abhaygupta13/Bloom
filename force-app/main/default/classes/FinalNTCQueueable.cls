public with sharing class FinalNTCQueueable implements Queueable, Database.AllowsCallouts {
    
    private Set<Id> leasingOrderIds;
    
    public FinalNTCQueueable(Set<Id> leasingOrderIds) {
        this.leasingOrderIds = leasingOrderIds;
    }
    
    public void execute(QueueableContext qc) {
        
        if (leasingOrderIds == null || leasingOrderIds.isEmpty()) {
            return;
        }
        
        for (Id leasingOrderId : leasingOrderIds) {
            
            PageReference pdfPage = Page.FinalNTCPDF;
            
            pdfPage.getParameters().put('id', leasingOrderId);
            pdfPage.getParameters().put('type', 'FINAL');
            
            NTCPdfService.savePDF(
                leasingOrderId,
                'Final NTC',
                pdfPage,
                'Final NTC',
                'Final NTC.pdf'
            );
        }
    }
}