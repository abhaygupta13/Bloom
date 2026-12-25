import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import StatementOfAccountPreview from 'c/statementOfAccountPreview';
import generateAndAttachPdf from '@salesforce/apex/SalesOrderController.generateSOAAndAttachPdf';

export default class StatementOfAccount extends LightningElement {
    _recordId;
    _modalOpened = false;

    identifier = 'generateStatement';

    @api
    get recordId() {
        return this._recordId;
    }

    set recordId(value) {
        if (value && value !== this._recordId) {
            this._recordId = value;
            this.tryOpenPreview();
        }
    }

    connectedCallback() {
        this.tryOpenPreview();
    }

    tryOpenPreview() {

        if (!this._recordId || this._modalOpened) {
            return;
        }

        this._modalOpened = true;

        // Generate and attach the PDF
        this.attachGeneratedFile();

        // Open the full-size preview
        this.openPreview();
    }

    async openPreview() {
        try {
            await StatementOfAccountPreview.open({
                size: 'full',
                description: 'Statement of Account Preview',
                recordId: this._recordId
            });
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error?.body?.message || error?.message || 'Unable to open Statement of Account preview.',
                    variant: 'error'
                })
            );
        } finally {
            this.dispatchEvent(
                new CloseActionScreenEvent()
            );
        }
    }

    attachGeneratedFile() {
        generateAndAttachPdf({
            salesOrderId: this._recordId,
            identifier: this.identifier
        })
            .catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error?.body?.message ||
                            'Unable to attach the statement.',
                        variant: 'error'
                    })
                );
            });
    }
}