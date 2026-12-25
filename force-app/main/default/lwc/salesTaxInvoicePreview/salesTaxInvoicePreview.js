import { api } from 'lwc';
import LightningModal from 'lightning/modal';
import { loadStyle } from 'lightning/platformResourceLoader';
import TAX_INVOICE_MODAL_FIX from '@salesforce/resourceUrl/taxInvoiceModal';

export default class SalesTaxInvoicePreview extends LightningModal {
    @api recordId;

    connectedCallback() {
        loadStyle(this, TAX_INVOICE_MODAL_FIX)
            .catch(err => console.error('taxInvoiceModal failed to load', err));
    }

    get previewUrl() {
        return `/apex/SalesInvoicePDF?id=${this.recordId}&docName=SalesInvoice#zoom=81&navpanes=0&toolbar=1`;
    }

    handleClose() {
        this.close();
    }
}