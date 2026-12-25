import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import ReceiptStatementPreview from 'c/receiptStatementPreview';
import generateAndAttachPdf from '@salesforce/apex/SalesOrderController.generateAndAttachPdf';

export default class ReceiptStatementComponent extends LightningElement {
    @api recordId;
    identifier = 'SalesReceiptPDFPage';

    @api async invoke() {
        this.attachGeneratedFile();

        await ReceiptStatementPreview.open({
            size: 'full',
            description: 'Receipt Statement Preview',
            recordId: this.recordId
        });
    }

    attachGeneratedFile() {
        generateAndAttachPdf({ salesOrderId: this.recordId, identifier: this.identifier })
            .then(() => {
            })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: error?.body?.message || 'Unable to attach the receipt statement.',
                    variant: 'error'
                }));
            });
    }
}