import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import ProformaInvoicePreview from 'c/salesProformaInvoicePreview';
import generateAndAttachPdf from '@salesforce/apex/InstallmentLineController.generateAndAttachPdf';

export default class SalesProformaInvoice extends LightningElement {
    @api recordId;

    @api async invoke() {
        generateAndAttachPdf({ installmentId: this.recordId, identifier: 'salesProformaPDF' })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: error?.body?.message || error?.message || 'Unable to attach the proforma invoice.',
                    variant: 'error'
                }));
            });

        await ProformaInvoicePreview.open({
            size: 'full',
            description: 'Proforma Invoice Preview',
            recordId: this.recordId
        });
    }
}