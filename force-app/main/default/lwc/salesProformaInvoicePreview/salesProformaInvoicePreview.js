import { api } from 'lwc';
import LightningModal from 'lightning/modal';
import { loadStyle } from 'lightning/platformResourceLoader';
import PROFORMA_INVOICE_MODAL_FIX from '@salesforce/resourceUrl/taxInvoiceModal';

export default class SalesProformaInvoicePreview extends LightningModal {
    @api recordId;

    connectedCallback() {
        loadStyle(this, PROFORMA_INVOICE_MODAL_FIX)
            .catch(err => console.error('Proforma invoice modal styles failed to load', err));
    }

    get previewUrl() {
        return `/apex/SalesProformaInvoicePDF?id=${this.recordId}&docName=ProformaInvoice#zoom=81&navpanes=0&toolbar=1`;
    }

    handleClose() {
        this.close();
    }
}