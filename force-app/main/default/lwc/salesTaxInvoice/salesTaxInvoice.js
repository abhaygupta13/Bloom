import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import TaxInvoicePreview from 'c/salesTaxInvoicePreview';
import generateAndAttachPdf from '@salesforce/apex/InstallmentLineController.generateAndAttachPdf';

export default class SalesTaxInvoice extends LightningElement {
    @api recordId;

    @api async invoke() {
        generateAndAttachPdf({ installmentId: this.recordId, identifier: 'salesInvoicePDF' })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: error?.body?.message || 'Unable to attach the tax invoice.',
                    variant: 'error'
                }));
            });

        await TaxInvoicePreview.open({
            size: 'full',
            description: 'Tax Invoice Preview',
            recordId: this.recordId
        });
    }
}