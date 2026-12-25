import { api } from 'lwc';
import LightningModal from 'lightning/modal';
import { loadStyle } from 'lightning/platformResourceLoader';
import SOA_MODAL_FIX from '@salesforce/resourceUrl/soaModal';

export default class ReceiptStatementPreview extends LightningModal {
    @api recordId;

    get previewUrl() {
        return `/apex/SalesReceiptPDFPage?id=${this.recordId}#zoom=81&navpanes=0&toolbar=1`;
    }

    connectedCallback() {
        loadStyle(this, SOA_MODAL_FIX).catch(err => console.error('soaModalFix failed', err));
    }

    handleClose() {
        this.close();
    }
}