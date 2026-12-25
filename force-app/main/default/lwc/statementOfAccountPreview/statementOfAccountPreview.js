import { api } from 'lwc';
import LightningModal from 'lightning/modal';
import { loadStyle } from 'lightning/platformResourceLoader';
import SOA_MODAL_FIX from '@salesforce/resourceUrl/soaModal';

export default class StatementOfAccountPreview extends LightningModal {
    @api recordId;

    connectedCallback() {
    loadStyle(this, SOA_MODAL_FIX)
        .then(() => console.log('soaModalFix loaded'))
        .catch(err => console.error('soaModalFix failed', err));
}

    get previewUrl() {
        return `/apex/SalesSOAPDF?id=${this.recordId}&docName=StatementOfAccount#zoom=81&navpanes=0&toolbar=1`;
    }

    handleClose() {
        this.close();
    }
}