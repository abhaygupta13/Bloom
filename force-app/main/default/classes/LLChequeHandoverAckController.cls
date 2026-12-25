/**
* @File Name : LLChequeHandoverAckController.cls
* @Description : Controller for Rental Cheque Handover Acknowledgement PDF
* @Author : Bloom Properties
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | Oct 7, 2026 |   | Initial Version for Rental Cheque Handover Acknowledgement PDF
**/
public without sharing class LLChequeHandoverAckController {

    public class ChequeWrapper {
        public Integer srNo { get; set; }
        public String chequeNumber { get; set; }
        public String bankName { get; set; }
        public String chequeDateFormatted { get; set; }
        public String amountFormatted { get; set; }
        public Decimal amount { get; set; }
    }

    public LeasingOrder__c order { get; set; }
    public List<LLPDCRemittance__c> chequeList { get; set; }
    public List<ChequeWrapper> chequeWrapperList { get; set; }
    public String todayDateFormatted { get; set; }
    public String propertyName { get; set; }
    public String unitNumber { get; set; }
    public String tenantName { get; set; }
    public String emirates { get; set; }
    public String landlordName { get; set; }
    public String submittedBy { get; set; }
    public Decimal totalChequeAmount { get; set; }

    public LLChequeHandoverAckController(ApexPages.StandardController stdController) {
        Id orderId = stdController != null ? stdController.getId() : null;
        if (orderId == null && ApexPages.currentPage() != null && ApexPages.currentPage().getParameters().containsKey('id')) {
            orderId = (Id) ApexPages.currentPage().getParameters().get('id');
        }
        initData(orderId);
    }

    public LLChequeHandoverAckController() {
        Id orderId = (ApexPages.currentPage() != null && ApexPages.currentPage().getParameters().containsKey('id'))
            ? (Id) ApexPages.currentPage().getParameters().get('id') : null;
        initData(orderId);
    }

    private void initData(Id orderId) {
        todayDateFormatted = DateTime.now().format('dd/MM/yyyy');
        submittedBy = UserInfo.getName();
        chequeList = new List<LLPDCRemittance__c>();
        chequeWrapperList = new List<ChequeWrapper>();
        totalChequeAmount = 0;

        if (orderId != null) {
            LeasingOrderService loService = LeasingOrderService.getInstance();
            this.order = loService.getLeasingOrderById(orderId);
            if (this.order != null) {
                this.propertyName = this.order.Project__r != null ? this.order.Project__r.Name : this.order.PropertyName__c;
                this.unitNumber = this.order.Unit__r != null ? 
                    (String.isNotBlank(this.order.Unit__r.LeasingUnitNumber__c) ? this.order.Unit__r.LeasingUnitNumber__c : this.order.Unit__r.UnitNumber__c) : '';
                this.tenantName = this.order.Account__r != null ? this.order.Account__r.Name : '';
                this.emirates = (this.order.Unit__r != null && this.order.Unit__r.Project__r != null && String.isNotBlank(this.order.Unit__r.Project__r.City__c)) 
                    ? this.order.Unit__r.Project__r.City__c : 'Abu Dhabi';
                this.landlordName = this.order.Unit__r != null && String.isNotBlank(this.order.Unit__r.LandlordName__c) 
                    ? this.order.Unit__r.LandlordName__c : 'Landlord';

                this.chequeList = [
                    SELECT Id, Name, ChequeNumber__c, ChequeDate__c, BankName__c, Amount__c, Status__c, Remarks__c
                    FROM LLPDCRemittance__c
                    WHERE LeasingOrder__c = :orderId
                    ORDER BY ChequeDate__c ASC, CreatedDate ASC
                ];

                Integer index = 1;
                for (LLPDCRemittance__c c : this.chequeList) {
                    if (c.Amount__c != null) {
                        totalChequeAmount += c.Amount__c;
                    }
                    ChequeWrapper cw = new ChequeWrapper();
                    cw.srNo = index++;
                    cw.chequeNumber = String.isNotBlank(c.ChequeNumber__c) ? c.ChequeNumber__c : '-';
                    cw.bankName = String.isNotBlank(c.BankName__c) ? c.BankName__c : '-';
                    cw.chequeDateFormatted = c.ChequeDate__c != null ? 
                        DateTime.newInstance(c.ChequeDate__c.year(), c.ChequeDate__c.month(), c.ChequeDate__c.day()).format('dd/MM/yyyy') : '-';
                    cw.amount = c.Amount__c != null ? c.Amount__c : 0;
                    cw.amountFormatted = cw.amount.setScale(2).format();
                    this.chequeWrapperList.add(cw);
                }
            }
        }
    }
}