/* Static resource: taxInvoiceModal (Cache Control: Public, Type: text/css)
   Mirrors the Statement of Account modal fix, scoped to the Tax Invoice iframe. */

/* Outer modal wrapper: remove padding that may be capping the height */
.slds-modal:has(iframe[title="Tax Invoice"]) {
    padding: 0 !important;
}

/* Container: block layout */
.slds-modal__container:has(iframe[title="Tax Invoice"]) {
    display: block !important;
    position: relative !important;
    width: 96vw !important;
    max-width: 96vw !important;
    height: 92vh !important;
    max-height: 92vh !important;
    margin: 2vh auto !important;
}

/* Body: header and footer are about 175px together */
.slds-modal__container:has(iframe[title="Tax Invoice"]) .slds-modal__content {
    overflow: hidden !important;
    padding: 0 !important;
    max-height: none !important;
    height: calc(92vh - 175px) !important;
}

.slds-modal__container:has(iframe[title="Tax Invoice"]) .preview-container {
    height: calc(92vh - 175px) !important;
    overflow: hidden !important;
}

iframe[title="Tax Invoice"] {
    display: block;
    width: 100% !important;
    height: calc(92vh - 175px) !important;
    border: 0;
}

/* X button: pin it back to the top-right */
.slds-modal__container:has(iframe[title="Tax Invoice"]) .slds-modal__close {
    position: absolute !important;
    top: 0.5rem !important;
    right: 0 !important;
    left: auto !important;
}