import { LightningElement, api, wire } from 'lwc';
import generateProformaInvoicePdf from '@salesforce/apex/LeasingProformaInvoicePDFHandler.generateAndAttachPdf';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';

export default class GenerateProformaInvoice extends LightningElement {
    @api recordId;
    isLoading = false;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            this.recordId = currentPageReference.state?.recordId || this.recordId;
        }
    }

    connectedCallback() {
        this.handleGeneratePDF();
    }

    handleGeneratePDF() {
        this.isLoading = true;
        generateProformaInvoicePdf({ recordId: this.recordId })
            .then((fileId) => {
                this.isLoading = false;
                this.showToast('Success', 'Proforma Invoice generated & attached successfully!', 'success');
                setTimeout(() => this.closeQuickAction(), 100);
                return refreshApex(this.recordId);
            })
            .catch((error) => {
                console.error('Error generating Proforma Invoice:', error);
                this.isLoading = false;
                const msg = error?.body?.message || error?.message || 'Error generating Proforma Invoice.';
                this.showToast('Error', msg, 'error');
                setTimeout(() => this.closeQuickAction(), 2000);
            });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }

    closeQuickAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}